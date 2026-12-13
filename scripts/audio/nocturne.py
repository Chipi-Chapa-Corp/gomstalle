import numpy as np
from scipy import signal

from generate import RATE, RNG, edges, impact, mix_at, noise, room, swell, timeline, write


def stereo(duration):
    return np.zeros((round(RATE * duration), 2))


def vault(samples, decay):
    reflections = stereo(decay)
    for channel in range(2):
        reflections[:, channel] = noise(decay, 130, 3200) * np.exp(-timeline(decay) * 6 / decay)
        reflections[:round(RATE * 0.036), channel] = 0
        reflections[:, channel] /= np.linalg.norm(reflections[:, channel])
    wet = signal.fftconvolve(samples, reflections, axes=0)
    result = samples + 0.32 * wet[:len(samples)]
    return edges(result, 0.08)


def strings(note, duration):
    seconds = timeline(duration)
    frequency = 440 * 2 ** ((note - 69) / 12)
    result = noise(duration, 270, 3500) * 0.025
    for detune in [-0.003, 0.002]:
        wobble = 0.07 * np.sin(2 * np.pi * RNG.uniform(4.6, 5.3) * seconds)
        phase = 2 * np.pi * frequency * (1 + detune) * seconds + wobble
        for harmonic in range(1, 10):
            result += np.sin(phase * harmonic + RNG.uniform(0, 6)) / harmonic ** 1.55
    return result * np.sin(np.pi * seconds / duration) ** 1.6


def heartbeat():
    result = np.zeros(round(RATE * 0.44))
    for start, pitch, strength in [(0, 55, 1.0), (0.157, 73, 0.61)]:
        seconds = timeline(0.25)
        phase = 2 * np.pi * (pitch * seconds + 1.8 * (1 - np.exp(-seconds * 23)))
        body = np.sin(phase) + 0.26 * np.sin(phase * 2) + 0.12 * noise(0.25, 60, 210)
        offset = round(start * RATE)
        result[offset:offset + len(seconds)] += strength * edges(body * np.exp(-seconds * 23), 0.021)
    return result


def breath():
    seconds = timeline(1.38)
    shape = np.exp(-((seconds - 0.28) / 0.14) ** 2) * 0.65 + np.exp(-((seconds - 0.89) / 0.24) ** 2)
    return edges((noise(1.38, 380, 690) + noise(1.38, 1010, 1560) * 0.43 + noise(1.38, 2100, 3700) * 0.12) * shape)


def sweep():
    seconds = timeline(0.74)
    edge = np.sin(2 * np.pi * (970 * seconds - 385 * seconds ** 2))
    air = noise(0.74, 140, 1800) + 0.25 * noise(0.74, 900, 7400) + edge * 0.22
    result = air * np.exp(-((seconds - 0.222) / 0.06) ** 2)
    result += 0.48 * noise(0.74, 70, 260) * np.exp(-((seconds - 0.25) / 0.097) ** 2)
    result += 0.19 * impact(0.74, [706, 1441, 2130, 3263], 8)
    return room(result, 0.29)


def chambers():
    pages = stereo(3.2)
    for index in range(6):
        mix_at(pages, swell(0.26, 1250, 5900), 0.12 + index * 0.098, 0.036, index * 0.19 - 0.6)
    mix_at(pages, impact(0.4, [89, 207, 343], 24, 0.32), 0.93, 0.31, 0.38)
    glass = stereo(3.8)
    for start, pitch in [(0.12, 872), (0.38, 1169), (1.13, 654), (1.22, 693)]:
        seconds = timeline(1.1)
        bubble = np.sin(2 * np.pi * pitch * (seconds + 1.6 * seconds ** 2)) * np.exp(-seconds * 39)
        drop = edges(bubble, 0.004) + 0.18 * impact(1.1, [pitch, pitch * 2.72], 5)
        mix_at(glass, drop, start, 0.16, RNG.uniform(-0.54, 0.54))
    embers = stereo(4)
    mix_at(embers, swell(3.7, 85, 390), 0, 0.055)
    for _ in range(43):
        mix_at(embers, impact(0.1, [RNG.uniform(570, 1900)], 124, 1.8), RNG.uniform(0.3, 3.5), RNG.uniform(0.006, 0.055), RNG.uniform(-0.7, 0.7))
    choir = stereo(5.2)
    for voice, note in enumerate([57, 62, 65, 64]):
        mix_at(choir, strings(note, 3.2), voice * 0.37, 0.1, (-1) ** voice * 0.53)
    clock = stereo(5)
    for strike in range(3):
        mix_at(clock, impact(2.6, [295, 440, 611, 803, 1376], 1.75, 0.08), 0.17 + strike * 0.84, 0.22 / (strike + 1), -0.28)
    return {"pages": pages, "glass": glass, "embers": embers, "choir": choir, "clock": clock}


def main():
    sounds = {"heartbeat": heartbeat(), "breath": breath(),
              "sweep": sweep(), "tick": room(impact(0.13, [390, 963, 2187], 52, 0.61), 0.23)}
    sounds.update({name: vault(samples, 2.3) for name, samples in chambers().items()})
    for name, samples in sounds.items():
        print(name, write(name, samples / np.max(np.abs(samples)), True))


if __name__ == "__main__":
    main()
