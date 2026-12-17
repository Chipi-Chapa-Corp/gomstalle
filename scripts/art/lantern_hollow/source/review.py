import argparse
import hashlib
import json
import os
import secrets
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image


ROOT = Path(__file__).resolve().parent
BASELINE = ROOT / "after_rain.blend"
HOME = Path(os.environ.get("HOLLOW_HOME", Path.home() / ".codex/art/lantern-hollow"))
TARGET = HOME / "target.png"
BASELINE_HASH = "63db39de781025f6db44f7c917f23761061304725a3a4a1058b74ebd644a0f01"
TARGET_HASH = "6d778a9612493eea14edcce9384f73b2b781389154b076f223cde4d3f4c1dc32"
VIEWS = ("wide", "gnome", "shore", "contact", "neutral", "clay", "planes", "right-planes")
CROPS = {
	"lantern-bank": (485, 609, 1030, 942),
	"right-bank": (1392, 575, 1920, 1010),
	"flower": (0, 586, 455, 1060),
	"ferns": (623, 431, 1285, 800),
	"litter": (198, 727, 970, 1080),
	"water": (867, 778, 1612, 1080),
}
REVIEW = {
	"lantern-bank": "Compare the planes and edge wear to the cave stone. Inspect clay and planes.",
	"right-bank": "Check fractures through the turn of the face in right-planes and shore.",
	"moss": "Trace broken, tapering growth from damp ledges to earth on both banks.",
	"flower": "Trace the stem, basal leaves and backlit petals. Look for intersections.",
	"ferns": "Inspect crowns, varied growth, spacing and light response at gnome height.",
	"litter": "Check blade support, fork scale, acorn and soil contact from the side.",
	"water": "Trace the reflections to plausible sources in wide, gnome and shore. Inspect wet edges.",
	"whole": "Compare depth, silhouette, hierarchy, material identity and light across views. Ignore the deferred background.",
}


def digest(path):
	with path.open("rb") as stream:
		return hashlib.file_digest(stream, "sha256").hexdigest()


def workspace():
	root = HOME / "reviews"
	root.mkdir(parents=True, exist_ok=True)
	return Path(tempfile.mkdtemp(dir=root))


def images(folder, draft):
	views = folder / "views"
	views.mkdir()
	for name in VIEWS:
		path = folder / f"{name}.png"
		with Image.open(path) as image:
			width = {"wide": 1920, "neutral": 1920, "clay": 1920, "gnome": 1536}.get(name, 1280)
			width //= 2 if draft else 1
			if image.size != (width, width * 9 // 16):
				raise ValueError(f"Wrong dimensions for {name}")
			image.info.clear()
			image.save(views / path.name)
		path.unlink()
	shutil.copyfile(TARGET, views / "target.png")
	with Image.open(views / "target.png") as target, Image.open(views / "wide.png") as wide:
		target.crop((966, 78, 1660, 620)).save(views / "cave-stone.png")
		for region, box in CROPS.items():
			for image, prefix in ((target, "target-"), (wide, "")):
				scale = (image.width / 1920, image.height / 1080) * 2
				crop = tuple(round(pixel * ratio) for pixel, ratio in zip(box, scale, strict=True))
				image.crop(crop).save(views / f"{prefix}{region}.png")


def inventory(folder):
	names = [*VIEWS, "target", "cave-stone", *CROPS, *("target-" + region for region in CROPS)]
	return {f"{name}.png": digest(folder / "views" / f"{name}.png") for name in names}


def prepare(scene, mode):
	if digest(BASELINE) != BASELINE_HASH or digest(TARGET) != TARGET_HASH:
		raise ValueError("Restore the pinned After Rain baseline and approved target")
	fingerprint = digest(scene)
	rig = digest(ROOT / "hollow_scene.py")
	folder = workspace()
	print(f"Evidence in {folder}", flush=True)
	command = ["blender", "-b", "--factory-startup", "--disable-autoexec", "--python-exit-code", "1",
		"--python", ROOT / "hollow_scene.py", "--", BASELINE, scene, folder, mode]
	if os.environ.get("HOLLOW_LOCK") and not os.environ.get("EMPACTO_HEAVY_HELD"):
		command.insert(0, os.environ["HOLLOW_LOCK"])
	subprocess.run(command, check=True)
	if digest(scene) != fingerprint or digest(ROOT / "hollow_scene.py") != rig:
		raise ValueError("Scene or capture script changed during capture")
	audit = json.loads((folder / "audit.json").read_text())
	for blocker in audit["blockers"]:
		print(f"BLOCKED  {blocker}")
	print("Changed stone depth samples per bank", audit["changed_depth_samples"])
	print("Inspect these contacts first", audit["leaves"][:3])
	if mode == "inspect" or (mode == "capture" and audit["blockers"]):
		return 1 if audit["blockers"] else 0
	images(folder, mode == "draft")
	manifest = {"mode": mode, "scene": fingerprint, "audit": digest(folder / "audit.json"),
		"images": inventory(folder), "rig": rig}
	(folder / "manifest.json").write_text(json.dumps(manifest, indent=2))
	verdict = {"packet": digest(folder / "manifest.json"), "reviewer": "",
		"regions": {region: {"check": prompt, "result": "pending", "evidence": ""} for region, prompt in REVIEW.items()}}
	(folder / "verdict.json").write_text(json.dumps(verdict, indent=2))
	print("Draft only" if mode == "draft" else "Awaiting independent review", folder)
	return 0


def packet(folder):
	manifest = json.loads((folder / "manifest.json").read_text())
	if digest(folder / "audit.json") != manifest["audit"] or digest(ROOT / "hollow_scene.py") != manifest["rig"]:
		raise ValueError("Changed audit or capture script")
	if inventory(folder) != manifest["images"] or manifest["images"]["target.png"] != TARGET_HASH:
		raise ValueError("Changed or missing review images")
	return manifest


def verify(scene, folder):
	manifest = packet(folder)
	if manifest["mode"] != "capture" or json.loads((folder / "audit.json").read_text())["blockers"]:
		raise ValueError("Draft or unresolved technical defects")
	if digest(scene) != manifest["scene"]:
		raise ValueError("Scene changed after capture")
	verdict = json.loads((folder / "verdict.json").read_text())
	if verdict["packet"] != digest(folder / "manifest.json") or not verdict["reviewer"].strip():
		raise ValueError("Missing or stale independent review")
	regions = verdict["regions"]
	if regions.keys() != REVIEW.keys():
		raise ValueError("Review does not cover the required regions")
	for region, finding in regions.items():
		if finding["result"] != "pass" or finding["check"] != REVIEW[region]:
			raise ValueError(f"Unresolved visual review for {region}")
		view, _, observation = finding["evidence"].strip().partition(" ")
		if view not in {f"{name}.png" for name in (*VIEWS, *CROPS)} or not observation.strip():
			raise ValueError(f"Missing visible evidence for {region}")
	print("Technical checks and recorded visual review complete for", manifest["scene"])


def pair(first, second):
	packets = [packet(first), packet(second)]
	if packets[0]["mode"] != packets[1]["mode"] or packets[0]["scene"] == packets[1]["scene"]:
		raise ValueError("Compare distinct scenes at the same capture quality")
	folder = workspace()
	order = [first, second]
	secrets.SystemRandom().shuffle(order)
	key = {}
	for label, source in zip(("A", "B"), order, strict=True):
		key[label] = str(source)
		(folder / label).mkdir()
		for name in packets[0]["images"]:
			shutil.copyfile(source / "views" / name, folder / label / name)
	(folder / "key.json").write_text(json.dumps(key, indent=2))
	print("Give the reviewer only A and B inside", folder)


def main():
	parser = argparse.ArgumentParser(description="Review a saved Lantern Hollow floor in Blender")
	actions = parser.add_subparsers(dest="action", required=True)
	for action in ("inspect", "draft", "capture", "verify"):
		command = actions.add_parser(action)
		command.add_argument("scene", type=Path)
		if action == "verify":
			command.add_argument("folder", type=Path)
	compare = actions.add_parser("pair")
	compare.add_argument("first", type=Path)
	compare.add_argument("second", type=Path)
	args = parser.parse_args()
	if args.action == "pair":
		pair(args.first, args.second)
	elif args.action == "verify":
		verify(args.scene, args.folder)
	else:
		return prepare(args.scene.resolve(), args.action)


if __name__ == "__main__":
	try:
		sys.exit(main())
	except (KeyError, OSError, ValueError, subprocess.CalledProcessError) as error:
		sys.exit(f"BLOCKED  {error}")
