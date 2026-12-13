from functools import cache
from pathlib import Path
import re

import numpy as np
from scipy import signal
from scipy.io import wavfile

from generate import RATE, edges, write


INSTRUMENTS = {
    "piano": ("Keys/Upright Nr1/*_pp_*.wav", 0, -0.10),
    "harp": ("Strings/Harp/*_mf.wav", 0, 0.39),
    "bass": ("Strings/Solo Contrabass/Pizz/*_v1_*.wav", 12, 0.12),
    "pluck": ("Strings/Cello Section/pizzT/*_v1_*.wav", 12, 0.27),
    "cello": ("Strings/Cello Section/susvib/*_v1_1.wav", 12, 0.22),
    "viola": ("Strings/Viola Section/susvib/*_v1_1.wav", 12, -0.18),
    "violin": ("Strings/Solo Violin/Arco Vib/*_p.wav", 0, -0.31),
    "tremolo": ("Strings/Violin Section/Trem/*_v1.wav", 12, -0.37),
    "spiccato": ("Strings/Cello Section/spic/*_v2_*.wav", 12, 0.28),
    "ricochet": ("Strings/Viola Section/spic/*_v1_*.wav", 12, -0.34),
    "clarinet": ("Woodwinds/Clarinet/susLong/*_v1_*.wav", 12, 0.07),
    "flute": ("Woodwinds/Flute/expvib/*_v1_1.wav", 12, 0.21),
    "horn": ("Brass/F Horn/sus/*_v1_1.wav", 12, -0.23),
    "timpani": ("Percussion/Timpani/Timpani[1-4]_Hit_v1_*.wav", 0, -0.13),
}
SHORT = {"bass", "pluck", "spiccato", "ricochet", "timpani"}
RESONANT = {"piano", "harp"}


def pitch(note):
    semitone = "C D EF G A B".index(note[0]) + note.count("#") - note.count("b")
    return 12 * (int(note[-1]) + 1) + semitone


class Orchestra:
    def __init__(self, directory: Path):
        self.samples = {}
        for voice, (pattern, offset, _) in INSTRUMENTS.items():
            samples = {}
            for path in sorted(directory.glob(pattern)):
                if voice == "timpani":
                    frequency = (90, 121, 142, 165)[int(path.name[7]) - 1]
                    root = 69 + 12 * np.log2(frequency / 440)
                else:
                    root = pitch(re.search(r"_([A-G]#?\d)_", path.name)[1]) + offset
                samples.setdefault(root, []).append(path)
            if not samples:
                raise FileNotFoundError(directory / pattern)
            self.samples[voice] = samples

    @cache
    def note(self, voice, key, take):
        samples = self.samples[voice]
        root = min(samples, key=lambda value: abs(value - key))
        paths = samples[root]
        rate, recording = wavfile.read(paths[take % len(paths)])
        assert rate == RATE
        ratio = 2 ** ((key - root) / 12)
        sound = recording[:int(6 * rate * ratio)].astype(np.float32)
        if ratio != 1:
            sound = signal.resample_poly(sound, 1000, round(1000 * ratio), axis=0)
        cutoff = max(42, 0.48 * 440 * 2 ** ((key - 69) / 12))
        equalizer = signal.butter(2, (cutoff, 10800), "bandpass", fs=rate, output="sos")
        sound = signal.sosfilt(equalizer, sound, axis=0).astype(np.float32)
        window = RATE // 100
        level = np.sqrt(np.mean(sound[:len(sound) // window * window].reshape(-1, 2 * window) ** 2, axis=1))
        onset = np.argmax(level > level.max() * 0.12)
        start = max(0, onset - (2 if voice in SHORT | RESONANT else 7))
        sound = sound[start * window:] / np.convolve(level, np.ones(12) / 12, "valid").max()
        pan = INSTRUMENTS[voice][2]
        sound = 0.55 * sound + 0.45 * sound.mean(axis=1, keepdims=True)
        sound *= np.sqrt([1 - pan, 1 + pan])
        return sound


class Performance:
    def __init__(self, orchestra, duration):
        self.orchestra = orchestra
        self.audio = np.zeros((round(RATE * duration), 2), dtype=np.float32)
        self.random = np.random.default_rng(14203)
        self.takes = {}

    def play(self, voice, note, at, duration, level):
        key = pitch(note)
        take = self.takes.get((voice, key), 0)
        self.takes[voice, key] = 1 - take
        source = self.orchestra.note(voice, key, take)
        sustain = voice not in RESONANT | SHORT
        release = 0.19 if sustain else 0.38
        if voice in RESONANT:
            duration += 0.63
        length = min(len(source), round(RATE * (duration + release)))
        sound = source[:length].copy()
        if sustain:
            crest = self.random.uniform(0.43, 0.72)
            shape = np.interp(np.linspace(0, 1, length), [0, 0.13, crest, 0.88, 1], [0.2, 0.68, 1, 0.72, 0])
            sound *= shape[:, None]
            at -= 0.083
        fade = min(length, round(RATE * release))
        sound[-fade:] *= np.linspace(1, 0, fade)[:, None] ** 2
        sound[:220] *= np.linspace(0, 1, 220)[:, None]
        sound *= level * self.random.uniform(0.92, 1.07)
        start = round(RATE * (at + self.random.uniform(-0.013, 0.013))) % len(self.audio)
        direct = min(length, len(self.audio) - start)
        self.audio[start:start + direct] += sound[:direct]
        self.audio[:length - direct] += sound[direct:]

    def render(self, name, loop, peak):
        time = np.arange(round(RATE * 3.7)) / RATE
        impulse = self.random.normal(size=(len(time), 2))
        impulse = signal.sosfilt(signal.butter(2, (190, 4800), "bandpass", fs=RATE, output="sos"), impulse, axis=0)
        impulse *= (np.exp(-time * 2.1) * np.clip((time - 0.032) * 28, 0, 1))[:, None]
        impulse /= np.linalg.norm(impulse, axis=0)
        for delay, gain in [(0.019, (0.32, 0.1)), (0.037, (-0.14, 0.31)), (0.063, (0.18, -0.21))]:
            impulse[round(delay * RATE)] += gain
        reflections = signal.oaconvolve(self.audio.mean(axis=1, keepdims=True), impulse.astype(np.float32), axes=0)
        self.audio += 0.34 * reflections[:len(self.audio)]
        if loop:
            tail = reflections[len(self.audio):]
            self.audio[:len(tail)] += 0.34 * tail
        else:
            self.audio = edges(self.audio, 0.08)
        self.audio = np.tanh(self.audio / (5 * np.std(self.audio)))
        print(name, write(name, self.audio * (peak / np.max(np.abs(self.audio))), loop), flush=True)
