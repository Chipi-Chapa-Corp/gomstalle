from pathlib import Path
import subprocess

import numpy as np
import pyloudnorm
from scipy import ndimage, signal
import soundfile

from ensemble import RATE, SECONDS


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


def bed(directory: Path) -> np.ndarray:
	effects = np.zeros((SAMPLES, 2))
	for take, start, duration in (("heist", 9, 21), ("clutch", 30, 23.75)):
		audio = decoded(directory / f"{take}.mp4", duration)
		loudness = METER.integrated_loudness(audio)
		if not np.isfinite(loudness):
			raise ValueError(f"{take} has no game sound")
		print(f"{take} game audio {loudness:.1f} LUFS")
		insert(effects, start, audio, min(10, -23.5 - loudness))
	foley(effects, 0, "castle_air.ogg", -31, length=9)
	foley(effects, 1.8, "step_cloth_2.wav", -27)
	foley(effects, 2.92, "click_2.wav", -17, .76)
	foley(effects, 2.92, "impact.wav", -25, 1.3)
	foley(effects, 3.58, "step_armor_0.wav", -25, .86)
	foley(effects, 8.67, "swing_1.wav", -19, .8)
	foley(effects, 41.07, "breath_2.ogg", -22, .82)
	foley(effects, 47.31, "step_armor_2.wav", -21, .95)
	foley(effects, 53.75, "castle_air.ogg", -31, length=4)
	foley(effects, 56.11, "step_armor_1.wav", -24, .81)
	return effects


def envelope(track: np.ndarray, hold_ms: int, blur_ms: int) -> np.ndarray:
	peaks = np.max(np.abs(track.reshape(SECONDS * 1000, -1)), axis=1)
	peaks = ndimage.maximum_filter1d(peaks, hold_ms)
	curve = ndimage.gaussian_filter1d(peaks, blur_ms)
	return np.interp(np.arange(SAMPLES) / (RATE / 1000), np.arange(len(curve)), curve)[:, None]


def master(directory: Path) -> None:
	stems = []
	for name in ("voice", "score"):
		stem, rate = soundfile.read(directory / f"{name}.wav", always_2d=True)
		if rate != RATE or stem.shape != (SAMPLES, 2):
			raise ValueError(f"Bad {name} stem: {stem.shape} at {rate} Hz")
		stems.append(stem)
	voice, music = stems
	duck = np.clip(envelope(voice, 390, 95) / .16, 0, 1)
	mix = voice * gain(2.4) + music * gain(-3.1 - 6.4 * duck) + bed(directory) * gain(-3.4 * duck)
	mix *= gain(-15 - METER.integrated_loudness(mix))
	mix /= np.maximum(1, envelope(mix, 22, 3) / gain(-1.7))
	peak = np.max(np.abs(signal.resample_poly(mix, 4, 1, axis=0)))
	mix *= min(1, gain(-1.4) / peak)
	soundfile.write(directory / "mix.wav", mix, RATE, subtype="PCM_24")
	print(f"Master {METER.integrated_loudness(mix):.1f} LUFS")
