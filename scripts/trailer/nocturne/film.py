import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import sys
from tempfile import TemporaryDirectory

from mix import master


HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
FPS = 60
FRAMES = {"table": 780, "heist": 1260, "clutch": 1425, "title": 135}
INTRO = 9 * FPS
PARTS = ["score", *FRAMES]


def ffmpeg(*args) -> None:
	subprocess.run(["ffmpeg", "-nostdin", "-loglevel", "error", "-y", *args], check=True)


def check(path: Path, frames: int) -> None:
	probe = subprocess.check_output(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries",
		"stream=width,height,r_frame_rate,nb_frames", "-of", "json", path])
	video, = json.loads(probe)["streams"]
	if (video["width"], video["height"], video["r_frame_rate"], int(video["nb_frames"])) != (1920, 1080, f"{FPS}/1", frames):
		raise ValueError(f"{path} expected {frames} frames at 1080p{FPS}, got {video}")


def shoot(godot: Path, directory: Path, take: str, dialogue: bool) -> None:
	frames = FRAMES[take]
	spoken = dialogue and take == "table"
	name = "table-spoken" if spoken else take
	with TemporaryDirectory(dir=directory) as spool:
		raw = Path(spool) / "camera.avi"
		log = directory / f"{name}.log"
		driver = ["--display-driver", "x11"] if sys.platform == "linux" and os.getenv("DISPLAY") else []
		with log.open("w") as stream:
			subprocess.run([godot, "--path", ROOT, *driver, "--dev", "--disable-vsync", "--resolution", "1920x1080",
				"--fixed-fps", str(FPS), "--write-movie", raw, "--script", "res://scripts/trailer/nocturne/capture.gd",
				"--", take, *(["--dialogue"] if spoken else [])], stdout=stream, stderr=subprocess.STDOUT, check=True, timeout=1200)
		report = log.read_text()
		slate = re.search(r"^FILM_IN (\d+)", report, re.MULTILINE)
		if not slate or "ERROR:" in report:
			raise RuntimeError(f"Bad take, see {log}")
		start = int(slate[1])
		audio = ["-an"]
		if take in ("heist", "clutch"):
			audio = ["-af", f"aresample=48000,atrim=start_sample={start * 800}:end_sample={(start + frames) * 800},asetpts=PTS-STARTPTS",
				"-c:a", "aac", "-b:a", "320k", "-ac", "2"]
		clip = Path(spool) / f"{name}.mp4"
		ffmpeg("-i", raw, "-vf", f"trim=start_frame={start}:end_frame={start + frames},setpts=PTS-STARTPTS,scale=out_range=tv",
			"-c:v", "libx264", "-preset", "veryfast", "-crf", "13", "-pix_fmt", "yuv420p", *audio, clip)
		check(clip, frames)
		clip.replace(directory / clip.name)


def assemble(directory: Path, output: Path, dialogue: bool) -> None:
	inputs = []
	for take, frames in FRAMES.items():
		clip = directory / ("table-spoken.mp4" if dialogue and take == "table" else f"{take}.mp4")
		check(clip, frames)
		inputs.extend(["-i", clip])
	mix = master(directory, dialogue)
	edit = (
		"[0:v]split=2[a][b];"
		f"[a]trim=end_frame={INTRO},setpts=PTS-STARTPTS[intro];"
		f"[b]trim=start_frame={INTRO},setpts=PTS-STARTPTS[coda];"
		"[intro][1:v][2:v][coda][3:v]concat=n=5:v=1:a=0[cut]"
	)
	output.parent.mkdir(parents=True, exist_ok=True)
	with TemporaryDirectory(dir=output.parent) as spool:
		preview = Path(spool) / "premiere.mp4"
		ffmpeg(*inputs, "-i", mix,
			"-filter_complex", edit, "-map", "[cut]", "-map", "4:a",
			"-c:v", "libx264", "-preset", "medium", "-crf", "15", "-pix_fmt", "yuv420p", "-r", str(FPS),
			"-c:a", "aac", "-b:a", "320k", "-metadata", "title=Gömställe | The Plan",
			"-metadata:s:a:0", "language=eng" if dialogue else "language=zxx", "-movflags", "+faststart", preview)
		check(preview, FPS * 60)
		preview.replace(output)


def main() -> None:
	parser = argparse.ArgumentParser(description="Rebuild The Plan from the current Gömställe project, then cut and mix it.")
	parser.add_argument("--godot", type=Path, default=os.getenv("GODOT_BIN", ROOT / "third_party/godotsteam/godotsteam"))
	parser.add_argument("--work-dir", type=Path, default=ROOT / "build/nocturne-visual")
	parser.add_argument("--dialogue", action="store_true", help="Render the English performance, keeping the wordless cut intact.")
	parser.add_argument("--output", type=Path)
	parser.add_argument("--render", nargs="*", choices=PARTS, default=PARTS,
		help="Only rebuild these parts, reusing the rest. With no names, just edit and mix.")
	parser.add_argument("--no-edit", action="store_true", help="Render selected parts without assembling the film.")
	args = parser.parse_args()
	directory = args.work_dir.resolve()
	directory.mkdir(parents=True, exist_ok=True)
	if directory.is_relative_to(ROOT / "build"):
		(directory / ".gdignore").touch()
	godot = args.godot.resolve()
	if set(FRAMES).intersection(args.render):
		os.environ["LD_LIBRARY_PATH"] = os.pathsep.join(filter(None, [str(godot.parent), os.getenv("LD_LIBRARY_PATH")]))
		subprocess.run([godot, "--headless", "--path", ROOT, "--import"], check=True, stdout=subprocess.DEVNULL)
	for part in args.render:
		print(f"Rendering {part}", flush=True)
		if part in FRAMES:
			shoot(godot, directory, part, args.dialogue)
		else:
			subprocess.run([sys.executable, HERE / f"{part}.py", "--output", directory / f"{part}.wav"], check=True)
	if not args.no_edit:
		edition = "Dialogue" if args.dialogue else "Visual-Cut"
		output = (args.output or ROOT / f"build/Gomstalle-The-Plan-{edition}.mp4").resolve()
		assemble(directory, output, args.dialogue)
		print(output)


if __name__ == "__main__":
	main()
