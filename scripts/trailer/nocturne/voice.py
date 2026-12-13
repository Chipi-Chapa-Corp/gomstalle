import argparse
from dataclasses import dataclass
from pathlib import Path

import numpy as np
import pyloudnorm
import soundfile as sf
from scipy import signal

from cast import SCRIPT, SELECTED
from ensemble import RATE, SECONDS


@dataclass(frozen=True)
class Cue:
	start: float
	end: float
	gain: float = 0
	radio: bool = False


TIMING = (
	Cue(1, 3.3), Cue(3.75, 6.2), Cue(6.9, 8.25),
	Cue(9.1, 11.55), Cue(12.1, 14.2, 1.0, True), Cue(14.6, 16.85),
	Cue(17.4, 19.6), Cue(24.6, 26.7, 1.0, True),
	Cue(30.6, 33.4, -2.0, True), Cue(33.65, 34.6, -2.0),
	Cue(35.2, 36.4, -2.0, True), Cue(35.91, 37.2, -1.0, True),
	Cue(36.98, 38, -1.0, True), Cue(37.56, 38.9, -1.0, True),
	Cue(39.05, 41.3, -5.0), Cue(47.95, 48.65, -1.0),
	Cue(51.9, 52.95, -2.0, True), Cue(52.38, 53.55, -1.0, True),
	Cue(53.85, 56.1), Cue(56.45, 57.45, -1.0),
)
PAN = {"mage": -.08, "knight": 0.0, "rogue": -.38, "bear": .35}


def mix(samples: np.ndarray, cue: Cue, role: str) -> np.ndarray:
	active = np.flatnonzero(abs(samples) > abs(samples).max() * .012)
	samples = samples[max(0, active[0] - 1920):active[-1] + 2880]
	passband = (190, 6800) if cue.radio else (68, 14500)
	audio = signal.sosfilt(signal.butter(3, passband, btype="bandpass", fs=RATE, output="sos"), samples)
	loudness = pyloudnorm.Meter(RATE, block_size=.2).integrated_loudness(audio)
	audio *= 10 ** ((-20 + cue.gain - loudness) / 20)
	audio = .74 * np.tanh(audio / .74)
	audio[:240] *= np.linspace(0, 1, 240)
	audio[-1200:] *= np.linspace(1, 0, 1200)
	pan = PAN[role] * (1 if cue.radio else .4)
	stereo = audio[:, None] * np.sqrt([1 - pan, 1 + pan])
	if not cue.radio:
		for channel, delay in enumerate((1128, 1632)):
			stereo[delay:, channel] += .065 * audio[:-delay]
	return stereo


def timestamp(seconds: float) -> str:
	whole, millis = divmod(round(seconds * 1000), 1000)
	return f"00:00:{whole:02},{millis:03}"


def subtitles() -> str:
	groups: list[list[int]] = []
	for i, cue in enumerate(TIMING):
		if groups and len(groups[-1]) == 1 and cue.start < TIMING[groups[-1][0]].end:
			groups[-1].append(i)
		else:
			groups.append([i])
	blocks = []
	for index, group in enumerate(groups, 1):
		start = TIMING[group[0]].start
		end = min(TIMING[group[-1]].end, TIMING[groups[index][0]].start if index < len(groups) else SECONDS)
		prefix = "– " if len(group) > 1 else ""
		lines = "\n".join(prefix + SCRIPT[i][2] for i in group)
		blocks.append(f"{index}\n{timestamp(start)} --> {timestamp(end)}\n{lines}\n")
	return "\n".join(blocks)


def main():
	parser = argparse.ArgumentParser(description="Mix the selected VoxCPM2 performances and write English captions")
	parser.add_argument("--takes", type=Path, default=Path(__file__).parent / "takes")
	parser.add_argument("--output", type=Path, required=True)
	args = parser.parse_args()
	stem = np.zeros((RATE * SECONDS, 2))
	for i, (cue, take, (role, _, words)) in enumerate(zip(TIMING, SELECTED, SCRIPT, strict=True)):
		audio, rate = sf.read(args.takes / f"{i:02}-{take}.flac")
		if rate != RATE or audio.ndim != 1:
			raise ValueError(f"{words} needs a {RATE} Hz mono recording")
		clip = mix(audio, cue, role)
		start = round(cue.start * RATE)
		end = start + len(clip)
		if end > round(cue.end * RATE):
			raise ValueError(f"{words} runs to {end / RATE:.3f}s, past {cue.end}s")
		stem[start:end] += clip
		print(f"{cue.start:05.2f}–{end / RATE:05.2f}  {words}")
	args.output.parent.mkdir(parents=True, exist_ok=True)
	stem *= min(1, .79 / np.max(np.abs(stem)))
	sf.write(args.output, stem, RATE, subtype="PCM_24")
	args.output.with_suffix(".srt").write_text(subtitles(), encoding="utf-8")


if __name__ == "__main__":
	main()
