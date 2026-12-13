from pathlib import Path
import subprocess

import numpy as np
import pyloudnorm
from scipy import ndimage, signal
import soundfile

from ensemble import RATE, SECONDS, hall


FOLEY = Path(__file__).resolve().parents[3] / "assets/sounds/castle"
METER = pyloudnorm.Meter(RATE)
SAMPLES = RATE * SECONDS


def gain(db):
	return 10 ** (db / 20)


def decoded(clip: Path, duration: float) -> np.ndarray:
	data = subprocess.check_output(["ffmpeg", "-v", "error", "-i", clip, "-vn", "-ac", "2",
		"-ar", str(RATE), "-f", "f32le", "-"])
	count = round(duration * RATE)
	samples = np.frombuffer(data, dtype="<f4").reshape(-1, 2)
	if len(samples) < count - RATE // 60:
		raise ValueError(f"{clip} only contains {len(samples) / RATE:.3f}s of game sound")
	return np.pad(samples[:count], ((0, max(0, count - len(samples))), (0, 0)))


def insert(track: np.ndarray, start: float, clip: np.ndarray, level: float, fade: float = .04) -> None:
	offset = round(start * RATE)
	n = min(round(fade * RATE), len(clip) // 2)
	clip[:n] *= np.linspace(0, 1, n)[:, None]
	clip[-n:] *= np.linspace(1, 0, n)[:, None]
	track[offset:offset + len(clip)] += clip * gain(level)


def foley(track: np.ndarray, at: float, name: str, db: float, speed: float = 1, length: float = 1.5) -> None:
	audio, rate = soundfile.read(FOLEY / name, always_2d=True)
	clip = signal.resample(audio, round(len(audio) * RATE / rate / speed))[:round(length * RATE)]
	insert(track, at, clip, db - 20 * np.log10(np.max(np.abs(clip))), .04 if length > 2 else .004)


def shot(take: str, dialogue: bool) -> str:
	return f"{take}-spoken" if dialogue and take in ("table", "heist") else take


def bed(directory: Path, dialogue: bool) -> np.ndarray:
	effects = np.zeros((SAMPLES, 2))
	for take, start, duration in (("heist", 9, 21), ("clutch", 30, 23.75)):
		audio = decoded(directory / f"{shot(take, dialogue)}.mp4", duration)
		loudness = METER.integrated_loudness(audio)
		if not np.isfinite(loudness):
			raise ValueError(f"{take} has no game sound")
		print(f"{take} game audio {loudness:.1f} LUFS")
		insert(effects, start, audio, min(10, -23.5 - loudness))
	foley(effects, 0, "castle_air.ogg", -31, length=9)
	foley(effects, 1.8, "step_cloth_2.wav", -24)
	foley(effects, 2.92, "click_2.wav", -17, .76)
	foley(effects, 2.92, "impact.wav", -25, 1.3)
	foley(effects, 3.58, "step_armor_0.wav", -23, .86)
	foley(effects, 4.65, "step_armor_2.wav", -27, .73)
	foley(effects, 6.48, "step_cloth_1.wav", -27, 1.15)
	foley(effects, 8.67, "swing_1.wav", -19, .8)
	foley(effects, 28.67, "castle_air.ogg", -32, .88, 6.25)
	foley(effects, 29.53, "heartbeat.ogg", -23, .93)
	foley(effects, 38.48, "castle_air.ogg", -33, .71, 3.38)
	foley(effects, 41.07, "breath_2.ogg", -22, .82)
	foley(effects, 47.31, "step_armor_2.wav", -21, .95)
	foley(effects, 53.75, "castle_air.ogg", -31, length=4)
	for at, pitch in ((54.08, .83), (54.32, 1.09), (54.55, 1.31)):
		foley(effects, at, "click_2.wav", -17, pitch)
		foley(effects, at + .095, "click_1.wav", -29, pitch)
	foley(effects, 55.33, "step_cloth_2.wav", -25, .84)
	foley(effects, 56.64, "step_armor_1.wav", -23, .81)
	return effects


def envelope(track: np.ndarray, hold_ms: int, blur_ms: int) -> np.ndarray:
	peaks = np.max(np.abs(track.reshape(SECONDS * 1000, -1)), axis=1)
	peaks = ndimage.maximum_filter1d(peaks, hold_ms)
	curve = ndimage.gaussian_filter1d(peaks, blur_ms)
	return np.interp(np.arange(SAMPLES) / (RATE / 1000), np.arange(len(curve)), curve)[:, None]


def performances(music: np.ndarray, effects: np.ndarray) -> np.ndarray:
	room = np.zeros_like(music)
	chat = np.zeros_like(music)
	cues = (
		(room, "plan", 0.69, -.13, -19),
		(room, "busy", 3.66, .12, -19),
		(room, "no", 7.77, .31, -20),
		(room, "panic", 8.94, .08, -17),
		(chat, "still-there", 30.77, -.24, -22),
		(chat, "stay", 33.10, -.24, -22),
		(chat, "move", 34.68, .32, -19),
		(chat, "hide", 37.77, -.42, -20),
		(room, "quiet", 39.16, 0, -23),
	)
	meter = pyloudnorm.Meter(RATE, block_size=.2)
	for track, name, start, pan, level in cues:
		line, rate = soundfile.read(Path(__file__).parent / "takes" / f"{name}.flac")
		if rate != RATE or line.ndim != 1:
			raise ValueError(f"{name} must be {RATE} Hz mono")
		band = (225, 6400) if track is chat else (70, 14500)
		line = signal.sosfilt(signal.butter(2, band, "bandpass", fs=RATE, output="sos"), line)
		stereo = line[:, None] * np.sqrt([1 - pan, 1 + pan])
		insert(track, start, stereo, level - meter.integrated_loudness(line), .004)
	voices = room + 0.42 * hall(room) + chat
	duck = np.clip(envelope(room + chat, 370, 88) / .084, 0, 1)
	return voices + music * gain(-5.4 * duck) + effects * gain(-2.2 * duck)


def master(directory: Path, dialogue: bool = False) -> Path:
	music, rate = soundfile.read(directory / "score.wav", always_2d=True)
	if rate != RATE or music.shape != (SAMPLES, 2):
		raise ValueError(f"Bad score: {music.shape} at {rate} Hz")
	music *= gain(-3.1)
	effects = bed(directory, dialogue)
	mix = performances(music, effects) if dialogue else music + effects
	mix *= gain(-15 - METER.integrated_loudness(mix))
	mix /= np.maximum(1, envelope(mix, 22, 3) / gain(-1.7))
	peak = np.max(np.abs(signal.resample_poly(mix, 4, 1, axis=0)))
	mix *= min(1, gain(-1.4) / peak)
	output = directory / ("mix-spoken.wav" if dialogue else "mix.wav")
	soundfile.write(output, mix, RATE, subtype="PCM_24")
	print(f"Master {METER.integrated_loudness(mix):.1f} LUFS")
	return output
