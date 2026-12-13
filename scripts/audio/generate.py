from pathlib import Path
import json
import subprocess
import tempfile

import numpy as np
from scipy import signal
from scipy.io import wavfile

RATE = 44100
RNG = np.random.default_rng(70431)
ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / "assets/sounds/castle"


def timeline(duration):
    return np.arange(round(duration * RATE)) / RATE


def noise(duration, low, high):
    samples = RNG.normal(size=round(duration * RATE))
    filtered = signal.sosfilt(signal.butter(2, [low, high], btype="bandpass", fs=RATE, output="sos"), samples)
    return filtered / max(np.std(filtered), 0.0001)


def edges(samples, duration=0.008):
    samples = samples.copy()
    count = min(round(duration * RATE), len(samples) // 2)
    ramp = np.sin(np.linspace(0, np.pi / 2, count)) ** 2
    shape = ramp[:, None] if samples.ndim == 2 else ramp
    samples[:count] *= shape
    samples[-count:] *= shape[::-1]
    return samples


def room(samples, amount=0.15):
    result = np.pad(samples, (0, round(RATE * 0.65)))
    for delay, gain in [(0.043, 0.8), (0.079, -0.6), (0.127, 0.55), (0.193, 0.4), (0.311, -0.3), (0.487, 0.18)]:
        offset = round(delay * RATE)
        result[offset:offset + len(samples)] += samples * gain * amount
    return edges(result)


def pluck(frequency, duration=3.2):
    seconds = timeline(duration)
    result = np.zeros(len(seconds))
    for harmonic in range(1, 13):
        phase = RNG.uniform(0, 2 * np.pi)
        decay = np.exp(-seconds * (1.7 + harmonic * 0.48))
        result += np.sin(2 * np.pi * frequency * harmonic * seconds + phase) * decay / harmonic ** 1.45
    result += noise(duration, 900, 3800) * np.exp(-seconds * 100) * 0.045
    return edges(result, 0.003)


def recorder(frequency, duration):
    seconds = timeline(duration)
    envelope = np.minimum(seconds / 0.22, 1) * np.minimum((duration - seconds) / 0.35, 1)
    phase = 2 * np.pi * frequency * seconds + 0.045 * np.sin(2 * np.pi * 4.7 * seconds) * np.minimum(seconds, 1)
    return edges((np.sin(phase) + 0.16 * np.sin(phase * 2) + 0.06 * np.sin(phase * 3) + noise(duration, 800, 5000) * 0.025) * envelope * 0.36)


def mix_at(target, source, start, gain=1, pan=0, wrap=False):
    offset = round(start * RATE)
    stereo = source[:, None] * np.array([np.sqrt((1 - pan) / 2), np.sqrt((1 + pan) / 2)]) if source.ndim == 1 else source
    if wrap:
        indices = (np.arange(len(source)) + offset) % len(target)
        target[indices] += stereo * gain
    else:
        count = min(len(source), len(target) - offset)
        target[offset:offset + count] += stereo[:count] * gain


def ambience():
    duration = 48
    result = np.zeros((RATE * duration, 2))
    seconds = timeline(duration)
    for channel in range(2):
        air = noise(duration + 2, 70, 550)
        overlap = RATE * 2
        blend = np.linspace(0, 1, overlap)
        air[:overlap] = air[:overlap] * blend + air[-overlap:] * (1 - blend)
        air = air[:RATE * duration]
        result[:, channel] = air * (0.045 + 0.012 * np.sin(2 * np.pi * seconds / 16 + channel))
    for _ in range(55):
        duration = RNG.uniform(0.04, 0.14)
        spark = noise(duration, 450, 4500) * np.exp(-timeline(duration) * 65)
        mix_at(result, spark, RNG.uniform(0, 47.8), RNG.uniform(0.004, 0.012), RNG.uniform(-0.8, 0.8), True)
    return result


def write(name, samples, loop=False):
    peak = float(np.max(np.abs(samples)))
    samples = samples * min(1, 0.82 / peak)
    pcm = np.round(samples * 32767).astype(np.int16)
    destination = OUTPUT / (name + (".ogg" if loop else ".wav"))
    if loop:
        with tempfile.NamedTemporaryFile(suffix=".wav") as source:
            wavfile.write(source.name, RATE, pcm)
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", source.name, "-c:a", "libvorbis", "-q:a", "5", str(destination)], check=True)
    else:
        wavfile.write(destination, RATE, pcm)
    return {"duration": round(len(samples) / RATE, 3), "peak_dbfs": round(20 * np.log10(np.max(np.abs(samples))), 2), "rms_dbfs": round(20 * np.log10(np.sqrt(np.mean(samples ** 2))), 2)}


if __name__ == "__main__":
    OUTPUT.mkdir(parents=True, exist_ok=True)
    print(json.dumps(write("castle_air", ambience(), True), indent=2))
