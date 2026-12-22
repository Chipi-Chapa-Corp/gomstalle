import argparse
from pathlib import Path

import numpy as np

import foley
import generate
from foley import DRUM, HIGH_BOW, cut, render
from generate import RATE, edges, noise, timeline

HARP = "KSHarp_D4_mf"


def harp(semitones, duration=1.1, bright=5400):
    return cut(HARP, 2 ** (semitones / 12), duration, 140, bright, fade=duration * 0.5)


def shimmer(frequency, duration):
    seconds = timeline(duration)
    tone = sum(np.sin(2 * np.pi * frequency * ratio * seconds) * np.exp(-seconds * decay) * gain
               for ratio, decay, gain in ((1, 5.0, 1), (2.76, 8.5, 0.42), (5.4, 15, 0.2)))
    return edges(tone, 0.002) / 0.35


def seeds():
    for index, step in enumerate((9, 12, 16)):
        pop = cut(f"wood0{index + 1}", 1.6, 0.09, 220, 3200)
        render(f"pluck_{index}", [(0, 0.4, pop), (0.012, 1, harp(step, 0.8)), (0.03, 0.17, shimmer(1174.7 * 2 ** ((step - 9) / 12), 0.6))], -18, 0.2, 0.8)
    for index, chord in enumerate(((0, 7, 12), (2, 9, 14), (4, 12, 16), (7, 14, 19))):
        rush = cut("swish-3", 0.8, 0.4, 300, 5200, fade=0.2)
        layers = [(0, 0.34, rush), (0.4, 0.5, cut(f"glass_0{index + 1}", 0.74, 0.5, 500, 6500, fade=0.3))]
        layers += [(0.42 + order * 0.055, 0.8, harp(note, 1.3)) for order, note in enumerate(chord)]
        layers.append((0.44, 0.2, shimmer(587.3 * 2 ** (chord[-1] / 12), 1.1)))
        render(f"pour_{index}", layers, -16, 0.3, 1.5, True)


def clay():
    grit = cut("gravel", 1.5, 0.32, 900, 6200, fade=0.2)
    crackle = np.zeros(round(RATE * 0.36))
    random = np.random.default_rng(41)
    for start in np.sort(random.uniform(0, 0.27, 26)):
        tick = noise(0.02, 1500, 6800) * np.exp(-timeline(0.02) * 320)
        at = round(start * RATE)
        crackle[at:at + len(tick)] += tick * random.uniform(0.2, 1)
    clink = cut("glass_02", 0.88, 0.3, 700, 5200, fade=0.2)
    render("glaze", [(0, 0.35, grit), (0, 0.9, crackle), (0.25, 0.62, clink)], -20, 0.1, 0.4)
    for index, speed in enumerate((0.62, 0.71, 0.55)):
        crash = cut(f"glass_0{3 + index}", speed, 0.75, 170, 5200, fade=0.4)
        pot = cut("stone01", 0.8 * speed / 0.62, 0.4, 90, 2600, fade=0.2)
        thud = cut(DRUM, 1.35, 0.3, 60, 700, fade=0.2)
        shards = [(0.22 + turn * 0.09, 0.42 / (turn + 1), cut(f"glass_0{1 + (index + turn) % 5}", 0.95 + turn * 0.13, 0.22, 600, 6400, fade=0.12)) for turn in range(4)]
        render(f"shatter_{index}", [(0, 0.7, thud), (0.004, 0.8, pot), (0.012, 1, crash), *shards], -12, 0.18, 0.8, True)


def sneeze():
    def vowel(contour, duration, swell, formants, air):
        seconds = timeline(duration)
        phase = np.cumsum(2 * np.pi * np.interp(seconds / duration, np.linspace(0, 1, len(contour)), contour) / RATE)
        body = np.zeros(len(seconds))
        pitch = np.interp(seconds / duration, np.linspace(0, 1, len(contour)), contour)
        for harmonic in range(1, 22):
            tone = pitch * harmonic
            weight = sum(np.exp(-((tone - center) / width) ** 2) * gain for center, width, gain in formants)
            body += np.sin(phase * harmonic) * (weight + 0.02) / harmonic ** 0.4
        body += air * noise(duration, 900, 5200)
        return edges(body * np.interp(seconds / duration, np.linspace(0, 1, len(swell)), swell), 0.006)

    ah = [(1050, 260, 1), (1650, 300, 0.7), (3400, 500, 0.25)]
    oo = [(480, 180, 1), (1100, 250, 0.5), (3000, 500, 0.15)]
    for index, pitch in enumerate((455, 520)):
        first = vowel((pitch * 0.92, pitch * 1.18), 0.19, (0, 1, 0.5, 0), ah, 0.05)
        second = vowel((pitch, pitch * 1.42), 0.2, (0, 1, 0.8, 0), ah, 0.06)
        burst = noise(0.12, 1800, 7800) * np.interp(timeline(0.12), [0, 0.012, 0.12], [0, 1, 0])
        chew = vowel((pitch * 1.5, pitch * 1.1, pitch * 0.62), 0.27, (0.4, 1, 0.6, 0), oo, 0.16)
        render(f"sneeze_{index}", [(0, 0.32, first), (0.24, 0.4, second), (0.47, 0.62, burst), (0.53, 0.8, chew)], -13, 0.2, 0.7, True)


def ignition():
    rise = cut("swish-5", 0.34, 1.0, 60, 4200, fade=0.4)[::-1]
    boom = cut(DRUM, 0.7, 1.3, 34, 520, fade=0.8)
    layers = [(0, 0.5, rise), (0.92, 1.25, boom), (0.94, 0.4, cut("fire-1", 0.8, 1.6, 90, 3800, fade=1.0))]
    layers += [(0.95 + order * 0.07, 0.72, harp(note, 2.2)) for order, note in enumerate((-12, -5, 0, 4, 7, 12, 16, 19))]
    layers += [(0.95, 0.5, cut(HIGH_BOW, 2 ** (note / 12), 2.6, 150, 5000, fade=1.6)) for note in (0, 4, 7)]
    layers.append((1.0, 0.24, cut("bell_01", 0.6, 2.4, 200, 5200, fade=1.6)))
    render("ignite", layers, -12, 0.35, 2.4, True)
    latch = cut("wooden_03", 0.62, 0.5, 70, 2400, fade=0.2)
    creak = cut("wood_squeak_02", 0.42, 0.9, 120, 2600, fade=0.3)
    render("gate", [(0, 1, latch), (0.12, 0.7, creak), (0.55, 0.9, cut(DRUM, 0.95, 0.7, 45, 600, fade=0.4)),
                    *[(0.6 + order * 0.08, 0.7, harp(note, 1.6)) for order, note in enumerate((0, 7, 12, 19))]], -12, 0.28, 1.4, True)
    home = [(order * 0.09, 0.8, harp(note, 1.4)) for order, note in enumerate((7, 12, 16, 19))]
    render("home", [(0, 0.8, cut("wooden_02", 0.8, 0.4, 90, 2600)), *home], -14, 0.25, 1.2, True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("cache", type=Path)
    foley.library = foley.sources(parser.parse_args().cache)
    foley.OUTPUT = generate.ROOT / "scenes/dawn/sound"
    seeds()
    clay()
    sneeze()
    ignition()
