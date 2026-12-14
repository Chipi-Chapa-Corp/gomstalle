import argparse
from pathlib import Path

import numpy as np
from scipy import signal

import foley
import generate
from foley import BREATH, DRUM, cut, render
from generate import RATE, edges, mix_at, noise, timeline


def voice(frequency, contour, duration, air):
    seconds = timeline(duration)
    position = seconds / duration
    drift = np.interp(position, np.linspace(0, 1, len(contour)), contour)
    phase = np.cumsum(2 * np.pi * frequency / RATE * drift)
    breath = noise(duration, frequency * 0.67, frequency * 1.8)
    sound = np.sin(phase) + 0.12 * np.sin(2 * phase) + air * breath
    return sound * np.sin(np.pi * position) ** 1.6


def canopy():
    random = np.random.default_rng(1582)
    duration = 41
    output = np.zeros((duration * RATE, 2))
    for channel in range(2):
        wind = noise(duration + 2, 95, 550)
        leaves = noise(duration + 2, 540, 3400)
        gusts = 0.8 + 0.27 * np.sin(timeline(duration + 2) * 0.95 + channel)
        air = 0.13 * wind * gusts + 0.046 * leaves * gusts ** 2
        overlap = RATE * 2
        blend = np.linspace(0, 1, overlap)
        air[:overlap] = blend * air[:overlap] + (1 - blend) * air[-overlap:]
        output[:, channel] = air[:-overlap]
    for frequency, pan in ((3840, -0.75), (4430, 0.26), (3580, 0.71)):
        chirp = voice(frequency, (0.984, 1.01, 1, 0.976), 0.017, 0.1)
        for start in random.uniform(0, duration, 18):
            gain = random.uniform(0.028, 0.082)
            for step in range(random.integers(3, 6)):
                mix_at(output, chirp, start + step * 0.029, gain, pan, True)
    for start, pitch, pan in ((2.5, 377, -0.55), (12.7, 331, 0.56), (32.3, 351, -0.32)):
        for delay, length, ratio in ((0, 0.47, 1), (0.78, 0.19, 1.09), (1.05, 0.67, 0.92)):
            call = voice(pitch * ratio, (0.85, 1.012, 1, 0.985, 0.986, 0.94), length, 0.046)
            mix_at(output, call, start + delay, 0.28, pan)
            mix_at(output, call, start + delay + 0.23, 0.074, -pan)
    for start in random.uniform(0, duration, 44):
        fragment = cut(random.choice(("leaves01", "leaves02", "paper_rustling", "wood_cracking_01")),
                       random.uniform(0.44, 1.1), 0.41, 410, 4100, fade=0.15)
        mix_at(output, fragment, start, random.uniform(0.027, 0.098), random.uniform(-0.88, 0.88), True)
    for channel in range(2):
        wet = signal.fftconvolve(output[:, channel], foley.reflections(1.7, channel))
        output[:, channel] += 0.42 * wet[:len(output)]
        output[:len(wet) - len(output), channel] += 0.42 * wet[len(output):]
    generate.write("canopy", output * 0.086 / output.std(), True)


def footfalls():
    for index, foot in enumerate(("L1", "R2", "L3", "R1")):
        speed = (0.96, 1.07, 0.91, 1.02)[index]
        sole = cut("Sand" + foot, 1.22 * speed, 0.17, 100, 3700, fade=0.073)
        heel = cut("step_lth" + ("1", "2", "33", "4")[index], 1.07 * speed, 0.17, 105, 2200)
        leaves = cut("leaves0" + str(1 + index % 2), 1.27 * speed, 0.2, 650, 5400, fade=0.085)
        render(f"step_{index}", [(0, 1, heel), (0.014, 0.73, sole), (0.037, 0.53, leaves)], -23, 0.07, 0.29)
        seconds = timeline(0.95)
        rumble = np.sin(2 * np.pi * (36 * seconds + 1.45 * (1 - np.exp(-seconds * 36))) * speed)
        rumble += noise(0.95, 49, 141) * 0.75
        rumble = edges(rumble * np.exp(-seconds * 5.2))
        drum = cut(DRUM, speed * 0.88, 0.68, 42, 640, fade=0.31)
        mud = cut("mud02", speed * 0.47, 0.54, 75, 2650, fade=0.16)
        crack = cut(f"wood_cracking_0{index + 1}", speed * 0.48, 0.5, 85, 3700)
        grit = cut("gravel", speed * 0.7, 0.52, 300, 4900, fade=0.28)
        render(f"stomp_{index}", [(0, 1.05, drum), (0.009, 0.87, mud), (0.023, 0.64, crack),
                                  (0.029, 1.13, rumble), (0.059, 0.28, grit)], -12, 0.24, 1.19, True)


def knot():
    grip = cut("Cloth_05", 0.76, 0.19, 110, 1900)
    sack = cut("Cloth_03", 0.73, 0.69, 220, 5200, 0.81, 0.13)
    strands = cut("Velcro_02", 0.39, 0.68, 190, 3900, 0.24, 0.09)
    pressure = np.interp(timeline(0.68), [0, 0.16, 0.27, 0.31, 0.54, 0.68], [0, 0.78, 0.08, 0.14, 1, 0])
    twist = np.cumsum(2 * np.pi * (12 + 23 * pressure) / RATE)
    cord = signal.lfilter(*signal.iirpeak(435, 6, fs=RATE), strands)
    friction = (strands + 1.44 * cord) * pressure * (0.81 + 0.34 * np.sin(twist))
    tug = cut("wood_squeak_02", 0.58, 0.25, 195, 2200, 0.066, 0.09)
    slip = cut("wood_squeak_01", 0.73, 0.26, 180, 3100, 0.07, 0.08)
    render("knot", [(0, 0.48, grip), (0.022, 0.62, sack), (0.053, 0.98, friction),
                    (0.105, 0.46, tug), (0.433, 0.48, slip)], -19, 0.075, 0.16)


def gestures():
    for index, speed in enumerate((0.89, 1, 1.08)):
        leaves = cut("leaves02", speed * 0.79, 0.47, 320, 5300, fade=0.21)
        foliage = cut("leaves01", speed * 0.67, 0.46, 360, 4700, fade=0.2)
        paper = cut("paper_rustling", speed * 0.92, 0.54, 340, 5300, 0.47 * index, 0.17)
        render(f"rustle_{index}", [(0, 1, leaves), (0.102, 0.86, paper), (0.224, 0.57, foliage)], -20, 0.12)
        breath = cut(BREATH, -0.58 * speed, 0.55, 180, 3700, index * 0.83, 0.29)
        first = noise(0.27, 820, 3100) + 0.91 * noise(0.27, 210, 430)
        first *= np.interp(timeline(0.27), [0, 0.07, 0.22, 0.27], [0, 0.32, 1, 0])
        snort = voice(81 * speed, (0.87, 0.96, 1.23, 1.14, 1.1, 0.91), 0.42, 0.41)
        render(f"sniff_{index}", [(0, 0.74, first), (0.31, 1, breath), (0.57, 0.76, first),
                                  (0.56, 1.07, snort)], -16, 0.23, 0.8, True)
    sack = cut("Cloth_02", 0.72, 0.62, 90, 4900, 0.24, 0.21)
    snap = cut("Cloth_04", 0.78, 0.37, 88, 4200)
    rush = cut("swish-5", 0.52, 0.68, 65, 3600, fade=0.22)
    growl = cut(BREATH, 0.48, 0.56, 93, 2200, 0.08, 0.25)
    render("grab", [(0, 0.92, growl), (0.05, 1, rush), (0.19, 0.85, snap)], -15, 0.19, 0.61)
    weight = cut(DRUM, 0.99, 0.66, 52, 840, fade=0.26)
    knot = cut("wood_squeak_01", 0.68, 0.28, 180, 2200, fade=0.13)
    scrape = cut("paper_rustling", 0.57, 0.53, 430, 4200, 1.1, 0.18)
    render("catch", [(0, 0.98, weight), (0.022, 0.85, snap), (0.13, 0.74, sack), (0.24, 0.42, scrape),
                     (0.46, 0.46, knot)], -14, 0.17, 0.91, True)
    release = [(0, 0.88, snap), (0.03, 0.72, scrape), (0.14, 0.54, sack)]
    for step, transpose in enumerate((0, 5, 9, 12)):
        harp = cut("KSHarp_D4_mf", 2 ** (transpose / 12), 1.14, 140, 5400, fade=0.52)
        release.append((0.058 + step * 0.075, 0.73, harp))
    render("rescue", release, -14, 0.24, 1.18, True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("cache", type=Path)
    foley.library = foley.sources(parser.parse_args().cache)
    foley.OUTPUT = generate.OUTPUT = generate.ROOT / "scenes/dawn/sound"
    foley.OUTPUT.mkdir(parents=True, exist_ok=True)
    canopy()
    footfalls()
    gestures()
    knot()
