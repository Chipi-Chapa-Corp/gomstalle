import hashlib
import json
import os
import re
import time
from collections import Counter, defaultdict
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
from fractions import Fraction
from fnmatch import fnmatchcase
from functools import cache
from pathlib import Path
from tempfile import NamedTemporaryFile
from urllib.parse import quote
from urllib.request import urlopen

import numpy as np
import soundfile
from scipy import signal


RATE = 48000
SECONDS = 60
VSCO = "sgossner/VSCO-2-CE"
REVISION = "440300901dfe9275fd84e0b7763af1f8443ae62e"
LIBRARY = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "gomstalle" / REVISION


def fetch(url: str, target: Path, blob: str = "") -> None:
	if target.exists():
		return
	target.parent.mkdir(parents=True, exist_ok=True)
	for attempt in range(4):
		try:
			with urlopen(url, timeout=30) as response:
				data = response.read()
			if blob and hashlib.sha1(f"blob {len(data)}\0".encode() + data).hexdigest() != blob:
				raise OSError(f"Unexpected sample contents for {url}")
			with NamedTemporaryFile(dir=target.parent, delete=False) as download:
				download.write(data)
			Path(download.name).replace(target)
			return
		except OSError:
			if attempt == 3:
				raise
			time.sleep(2 ** attempt)


@cache
def library() -> dict[str, str]:
	index = LIBRARY / "tree.json"
	fetch(f"https://api.github.com/repos/{VSCO}/git/trees/{REVISION}?recursive=1", index)
	return {entry["path"]: entry["sha"] for entry in json.loads(index.read_bytes())["tree"]
			if entry["path"].endswith(".wav")}


def download(path: str) -> None:
	fetch(f"https://raw.githubusercontent.com/{VSCO}/{REVISION}/{quote(path)}", LIBRARY / path, library()[path])


@cache
def midi(note: str) -> int:
	return (int(note[-1]) + 1) * 12 + "C D EF G A B".index(note[0]) + note.count("#") - note.count("b")


@dataclass(frozen=True)
class Player:
	pattern: str
	seat: float
	advance: float = 0.0
	octave: int = 1

	@cache
	def samples(self) -> dict[float, list[str]]:
		choices: dict[float, list[str]] = {}
		for path in sorted(library()):
			if fnmatchcase(path, self.pattern):
				if "Timpani" in path:
					frequency = (90, 122, 142, 167)[int(path.split("Timpani")[-1][0]) - 1]
					key = 69 + 12 * np.log2(frequency / 440)
				elif path.startswith("Percussion/"):
					key = 0
				else:
					key = midi(re.search(r"_([A-G]#?\d)_", path)[1]) + self.octave * 12
				choices.setdefault(key, []).append(path)
		if not choices:
			raise FileNotFoundError(self.pattern)
		return choices


PLAYERS = {
	"felt": Player("Keys/Upright Nr1/*_pp_*.wav", -0.10, octave=0),
	"piano": Player("Keys/Upright Nr1/*_mf_*.wav", -0.10, octave=0),
	"forte": Player("Keys/Upright Nr1/*_f_*.wav", -0.10, octave=0),
	"harp": Player("Strings/Harp/*_mf.wav", 0.41, octave=0),
	"bass": Player("Strings/Solo Contrabass/SusNV/*_v3_*.wav", 0.17, 0.095),
	"cello": Player("Strings/Cello Section/susvib/*_v1_1.wav", 0.32, 0.088),
	"celli": Player("Strings/Cello Section/susvib/*_v3_1.wav", 0.33, 0.076),
	"viola": Player("Strings/Viola Section/susvib/*_v1_1.wav", 0.08, 0.090),
	"violas": Player("Strings/Viola Section/susvib/*_v2_1.wav", 0.08, 0.075),
	"fiddle": Player("Strings/Solo Violin/Arco Vib/*_p.wav", -0.24, 0.078, 0),
	"violins": Player("Strings/Violin Section/susVib/*_v2.wav", -0.42, 0.082),
	"silk": Player("Strings/Violin Section/susVib/*_v1.wav", -0.41, 0.095),
	"shiver": Player("Strings/Violin Section/Trem/*_v1.wav", -0.48, 0.065),
	"tremolo": Player("Strings/Cello Section/trem/*_v2_1.wav", 0.40, 0.063),
	"plunk": Player("Strings/Solo Contrabass/Pizz/*_v1_*.wav", 0.16),
	"pizz": Player("Strings/Cello Section/pizzT/*_v1_*.wav", 0.37),
	"pinch": Player("Strings/Viola Section/pizz/*_v1_*.wav", 0.06),
	"tiptoe": Player("Strings/Violin Section/Pizz/*_v1_*.wav", -0.48),
	"spiccato": Player("Strings/Cello Section/spic/*_v2_*.wav", 0.32),
	"saltato": Player("Strings/Viola Section/spic/*_v2_*.wav", -0.09),
	"ricochet": Player("Strings/Violin Section/Spic/*_v2_*.wav", -0.47),
	"bassoon": Player("Woodwinds/Bassoon/sus/*_v1_1.wav", 0.24, 0.062),
	"patter": Player("Woodwinds/Bassoon/stac/*_v2_*.wav", 0.24),
	"clarinet": Player("Woodwinds/Clarinet/susLong/*_v1_*.wav", -0.06, 0.070),
	"tongue": Player("Woodwinds/Clarinet/stac/*_v2_*.wav", -0.06),
	"flute": Player("Woodwinds/Flute/susvib/*_v1_1.wav", -0.29, 0.065),
	"oboe": Player("Woodwinds/Oboe/Vib/*_v1_Main.wav", 0.13, 0.066),
	"horn": Player("Brass/F Horn/sus/*_v2_1.wav", -0.21, 0.090),
	"horns": Player("Brass/F Horn/sus/*_v3_1.wav", -0.25, 0.081),
	"call": Player("Brass/F Horn/stac/*_v3_*.wav", -0.24),
	"trombone": Player("Brass/Tenor Trombone/sus/*_v3_1.wav", 0.23, 0.078),
	"snarl": Player("Brass/Tenor Trombone/stac/*_v3_*.wav", 0.23),
	"tuba": Player("Brass/Tuba/sus/*_v3_*.wav", 0.08, 0.095),
	"timpani": Player("Percussion/Timpani/Timpani[1-4]_Hit_v3_*.wav", -0.15),
	"drum": Player("Percussion/BDrumNewhit_v6_*.wav", 0.03),
	"snare": Player("Percussion/Snare2-HitSN_v5_*.wav", 0.31),
	"brush": Player("Percussion/Snare2-HitNS_v3_*.wav", 0.31),
	"clash": Player("Percussion/cymbal-crash1_mf_*.wav", -0.33),
	"splash": Player("Percussion/susCymb1-hit_mp_*.wav", 0.36),
}


@dataclass(frozen=True)
class Note:
	at: float
	hold: float
	release: float
	level: float
	swell: float
	reverse: bool


def recording(path: str, semitones: float, player: Player, seconds: float) -> np.ndarray:
	speed = 2 ** (semitones / 12)
	with soundfile.SoundFile(LIBRARY / path) as source:
		rate = source.samplerate
		sound = source.read(round(rate * (seconds * speed + 1.15)), dtype="float32")
	if np.sum(sound[:, 0] * sound[:, 1]) < 0:
		sound[:, 1] *= -1
	sound = 0.46 * sound + 0.54 * sound.mean(axis=1, keepdims=True)
	band = signal.butter(2, (29, 14500), "bandpass", fs=rate, output="sos")
	sound = signal.sosfilt(band, sound, axis=0).astype(np.float32)
	block = rate // 200
	power = np.mean(sound[:len(sound) // block * block].reshape(-1, block * 2) ** 2, axis=1)
	onset = np.argmax(power > power.max() * 0.045)
	start = max(0, onset - (6 if player.advance else 3)) * block
	sound = sound[start:start + round(rate * seconds * speed)]
	ratio = Fraction(RATE / (rate * speed)).limit_denominator(1400)
	sound = signal.resample_poly(sound, ratio.numerator, ratio.denominator, axis=0)
	energy = np.sqrt(np.convolve(power, np.ones(22) / 22, "valid").max())
	sound *= np.sqrt([1 - player.seat, 1 + player.seat]) / energy
	return sound


def place(bus: np.ndarray, sample: np.ndarray, at: float) -> None:
	offset = round(at * RATE)
	first, last = max(-offset, 0), min(len(sample), len(bus) - offset)
	bus[offset + first:offset + last] += sample[first:last]


def shape(source: np.ndarray, note: Note, player: Player) -> np.ndarray:
	sound = source[:round((note.hold + note.release) * RATE)].copy()
	attack = min(round(RATE * (0.7 * player.advance or 0.001)), len(sound) // 2)
	tail = min(round(RATE * note.release), len(sound) // 2)
	sound[:attack] *= np.sin(np.linspace(0, np.pi / 2, attack))[:, None] ** 2
	sound[-tail:] *= np.cos(np.linspace(0, np.pi / 2, tail))[:, None] ** 2
	if note.reverse:
		sound = sound[::-1]
	if player.advance or note.swell:
		progress = np.linspace(0, 1, len(sound))
		curve = (1 - note.swell) + note.swell * progress ** 1.5
		if player.advance:
			curve *= np.interp(progress, (0, 0.17, 0.63, 1), (0.62, 0.94, 1, 0.87))
		sound *= curve[:, None]
	return sound * note.level


def hall(mix: np.ndarray) -> np.ndarray:
	random = np.random.default_rng(945)
	seconds = np.arange(4 * RATE) / RATE
	impulse = np.zeros((len(seconds), 2))
	for low, high, decay, gain in [(155, 950, 2.45, 0.104), (880, 6600, 1.58, 0.24)]:
		air = random.standard_normal(impulse.shape)
		band = signal.butter(2, (low, high), "bandpass", fs=RATE, output="sos")
		air = signal.sosfilt(band, air, axis=0)
		air *= (np.clip((seconds - 0.024) * 32, 0, 1) * np.exp(-6.91 * seconds / decay))[:, None]
		impulse += gain * air / np.linalg.norm(air, axis=0)
	for delay, left, right in [(0.017, 0.13, -0.02), (0.029, 0.02, 0.14), (0.039, -0.09, 0.07), (0.057, 0.06, -0.08)]:
		impulse[round(RATE * delay)] += left, right
	feed = 0.67 * mix + 0.33 * mix[:, ::-1]
	return signal.oaconvolve(feed, impulse.astype(np.float32), axes=0)[:len(mix)]


def master_passage(dry: np.ndarray, last: bool) -> np.ndarray:
	mix = dry + hall(dry)
	for crossover, band, gain in ((155, "lowpass", 0.52), (2250, "highpass", 0.46)):
		shelf = signal.butter(2, crossover, band, fs=RATE, output="sos")
		mix += gain * signal.sosfiltfilt(shelf, mix, axis=0)
	fade = round(RATE * (0.63 if last else 0.012))
	mix[:144] *= np.linspace(0, 1, 144)[:, None]
	mix[-fade:] *= np.cos(np.linspace(0, np.pi / 2, fade))[:, None] ** 2
	return mix


class Orchestra:
	def __init__(self) -> None:
		self.random = np.random.default_rng(1657)
		self.takes: Counter[tuple[str, float]] = Counter()
		self.parts: defaultdict[tuple[str, str, float], list[Note]] = defaultdict(list)
		self.audio = np.zeros((SECONDS * RATE, 2), dtype=np.float32)

	def play(self, voice: str, key: str | int, at: float, duration: float, level: float,
			swell: float = 0, *, reverse: bool = False) -> None:
		player = PLAYERS[voice]
		pitch = midi(key) if isinstance(key, str) else key
		sources = player.samples()
		root = min(sources, key=lambda value: abs(value - pitch))
		paths = sources[root]
		path = paths[self.takes[voice, root] % len(paths)]
		self.takes[voice, root] += 1
		lead = player.advance
		release = 0.16 if lead else min(0.52, duration * 0.73)
		if reverse:
			at -= duration
			duration -= release
		else:
			at += self.random.uniform(-0.010, 0.010) - (lead or 0.009)
		note = Note(at, duration + lead, release, level * self.random.uniform(0.93, 1.06), swell, reverse)
		self.parts[voice, path, pitch - root].append(note)

	def impact(self, at: float, root: str, level: float) -> None:
		pitch = midi(root)
		self.play("drum", 0, at, 1.15, level)
		self.play("timpani", pitch + 12, at + 0.006, 1.08, level * 0.84)
		seconds = np.arange(round(1.62 * RATE)) / RATE
		base = 440 * 2 ** ((pitch - 69) / 12)
		phase = 2 * np.pi * (base * seconds + 2.25 * (1 - np.exp(-22 * seconds)))
		body = np.sin(phase) + 0.26 * np.sin(2 * phase) + 0.10 * np.sin(3 * phase)
		body *= (1 - np.exp(-260 * seconds)) * np.exp(-4.4 * seconds)
		place(self.audio, (body * level * 1.58)[:, None], at)

	def render(self, output: Path, passages: tuple[tuple[float, float], ...]) -> None:
		paths = sorted({path for _, path, _ in self.parts})
		print(f"Scoring {sum(self.takes.values())} notes from {len(paths)} VSCO CE recordings", flush=True)
		with ThreadPoolExecutor(6) as pool:
			list(pool.map(download, paths))
		for (voice, path, shift), notes in self.parts.items():
			player = PLAYERS[voice]
			length = max(note.hold + note.release for note in notes)
			source = recording(path, shift, player, length)
			for note in notes:
				place(self.audio, shape(source, note, player), note.at)
		master = np.zeros_like(self.audio)
		for start, stop in passages:
			portion = slice(round(start * RATE), round(stop * RATE))
			master[portion] = master_passage(self.audio[portion], stop == SECONDS)
		master = np.tanh(master / (8.5 * master.std()))
		master *= 0.83 / np.max(np.abs(master))
		output.parent.mkdir(parents=True, exist_ok=True)
		soundfile.write(output, master, RATE, subtype="PCM_24")
