import argparse
import hashlib
import io
import json
import subprocess
from functools import cache
from pathlib import Path
from urllib.parse import quote
from zipfile import ZipFile

import numpy as np
import soundfile as sf
from scipy import signal

from generate import OUTPUT, RATE, ROOT, edges, timeline


def sources(directory):
    directory.mkdir(parents=True, exist_ok=True)
    manifest = json.loads((ROOT / "assets/castle/sources.json").read_text())["castle_foley"]
    recordings = {}
    for source in manifest["recordings"]:
        name = source["file"]
        path = directory / name
        if not path.exists():
            subprocess.run(["curl", "-fsSL", "https://opengameart.org/sites/default/files/" + name, "-o", path], check=True)
        if hashlib.sha256(path.read_bytes()).hexdigest() != source["sha256"]:
            raise ValueError(path)
        if path.suffix == ".zip":
            with ZipFile(path) as archive:
                for member in archive.namelist():
                    if name == "Creepychanting.zip" and member not in ("chant12.wav", "chant16.wav", "chant18.wav"):
                        continue
                    if member.endswith((".wav", ".ogg")) and not member.startswith("__MACOSX"):
                        recordings[Path(member).stem] = archive.read(member)
        elif path.suffix == ".7z":
            for surface in ("Stone", "Sand"):
                for foot in ("L", "R"):
                    for take in range(1, 4):
                        stem = f"{surface}{foot}{take}"
                        member = f"Fantozzi-footsteps/flac/Fantozzi-{stem}.flac"
                        recordings[stem] = subprocess.check_output(["7z", "x", "-so", path, member])
        else:
            recordings[path.stem] = path.read_bytes()
    instruments = manifest["instruments"]
    base = instruments["source"].replace("github.com", "raw.githubusercontent.com").replace("/tree/", "/")
    for member in instruments["files"]:
        path = directory / Path(member).name
        if not path.exists():
            subprocess.run(["curl", "-fsSL", base + "/" + quote(member), "-o", path], check=True)
        recordings[path.stem] = path.read_bytes()
    return recordings


@cache
def recording(name):
    samples, rate = sf.read(io.BytesIO(library[name]), always_2d=True)
    return signal.resample_poly(samples.mean(axis=1), RATE, rate)


def band(samples, low, high):
    return signal.sosfilt(signal.butter(3, (low, high), fs=RATE, btype="bandpass", output="sos"), samples)


def level(samples):
    window = min(len(samples), round(RATE * 0.045))
    energy = np.cumsum(np.r_[0, samples ** 2])
    return np.sqrt(np.max(energy[window:] - energy[:-window]) / window)


def cut(name, speed=1.0, duration=0.36, low=65, high=8500, offset=0.0, fade=0.035):
    samples = recording(name)[round(offset * RATE):]
    samples = band(signal.resample_poly(samples[:round(RATE * (duration + 0.6) * abs(speed))],
                                        1000, round(1000 * abs(speed))), low, high)
    onset = np.argmax(abs(samples) > abs(samples).max() * 0.075)
    start = max(0, onset - round(RATE * 0.008))
    result = samples[start:start + round(RATE * duration)].copy()
    release = min(len(result), round(RATE * fade))
    result[-release:] *= np.linspace(1, 0, release) ** 2
    result = edges(result, 0.001)
    return (result if speed > 0 else result[::-1]) / level(result)


@cache
def reflections(decay, side):
    seconds = timeline(decay)
    random = np.random.default_rng(6571 + side)
    tail = band(random.normal(size=len(seconds)), 160, 3600) * np.exp(-6 * seconds / decay)
    tail[:round(RATE * 0.029)] = 0
    tail /= np.linalg.norm(tail)
    for delay, gain in [(0.017, 0.52), (0.036, -0.37), (0.053, 0.26)]:
        tail[round(RATE * (delay + side * 0.004))] += gain
    return tail


def render(name, layers, db=-17, wet=0.16, decay=0.43, stereo=False, vorbis=False):
    size = max(round(start * RATE) + len(samples) for start, gain, samples in layers)
    dry = np.zeros(size)
    for start, gain, samples in layers:
        index = round(start * RATE)
        dry[index:index + len(samples)] += gain * samples
    dry *= 10 ** (db / 20) / level(dry)
    channels = []
    for side in range(2 if stereo else 1):
        sound = wet * signal.fftconvolve(dry, reflections(decay, side))
        sound[:size] += dry
        sound = 0.79 * np.tanh(sound / 0.79)
        end = len(sound) - np.argmax(abs(sound[::-1]) > 0.00015)
        channels.append(edges(sound[:end + 220], 0.001))
    length = max(map(len, channels))
    result = np.column_stack([np.pad(channel, (0, length - len(channel))) for channel in channels])
    sf.write(OUTPUT / (name + (".ogg" if vorbis else ".wav")), result, RATE)


def footsteps():
    for index, foot in enumerate(("L1", "R1", "L2", "R2", "L3", "R3")):
        weight = (0.86, 0.94, 0.91, 0.83, 0.98, 0.89)[index]
        leather = cut("step_lth" + ("1", "2", "33", "4")[index % 4], weight, 0.155, 72, 1600, fade=0.081)
        sole = cut("Stone" + foot, weight, 0.166, 120, 3650, fade=0.085)
        timber = cut(f"wood0{index % 3 + 1}", 0.84 * weight, 0.142, 80, 890, fade=0.079)
        felt = cut(f"step_cloth{index % 4 + 1}", weight, 0.19, 95, 1650, fade=0.092)
        roll = 0.019 + 0.004 * (index % 3)
        render(f"step_stone_{index}", [(0, 1, leather), (0.003, 0.57, sole), (roll, 0.16, felt)], -21, 0.095, 0.28)
        render(f"step_wood_{index}", [(0, 0.82, leather), (0.006, 0.74, timber), (roll, 0.25, felt)], -22, 0.065, 0.24)
        render(f"step_rug_{index}", [(0, 0.39, band(leather, 75, 540)), (0.008, 1, felt)], -25, 0.035, 0.2)
    for index in range(4):
        cloth = cut("Cloth_02", 0.78 + index * 0.04, 0.145, 245, 3800, 0.14 + index * 0.2, 0.071)
        metal = cut("step_metal" + (f" ({index + 1})" if index else ""), 0.74, 0.116, 330, 3500, fade=0.067)
        render(f"step_armor_{index}", [(0.009, 0.8, cloth), (0.029, 0.61, metal)], -28, 0.07, 0.26)
        render(f"step_cloth_{index}", [(0.012, 1, cloth)], -34, 0.04, 0.2)


DRUM = "BDrumNewhit_v2_rr1_Sum"
PIZZ = "pizzT_D2_v1_RR1"
BOW = "susvib_D2_v1_1"
HIGH_BOW = "susvib_D4_v1_1"
BREATH = "breathing%20tired"


def gestures(index):
    speed = (0.94, 1.0, 1.06)[index]
    cloth = cut("Cloth_03", 0.78 * speed, 0.48, 260, 7300, 0.11 + 0.32 * index, 0.15)
    flap = cut(f"Cloth_0{(4, 5, 7)[index]}", speed, 0.23, 86, 3600)
    rush = cut(f"swish-{(3, 5, 8)[index]}", speed * 0.73, low=68)
    grit = cut("Sand" + ("L2", "R3", "R1")[index], 0.72, 0.39, 150, 5100)
    weight = cut(DRUM, speed, 0.44, 49, 960, fade=0.18)
    knock = cut(f"wood_slam_0{(1, 3, 4)[index]}", speed * 0.85, 0.3, 70, 3900)
    crack = cut(f"wood_cracking_0{index + 1}", speed * 0.71, 0.38, 135, 6150)
    spark = cut("fire-1", speed * 1.08, 0.46, 235, 7100, 0.24 + index * 0.51, 0.18)
    breath = cut(BREATH, 0.79 * speed, 0.59, 290, 4200, 0.09 + 1.1 * index, 0.21)
    note = cut("KSHarp_" + ("D4", "F4", "A4")[index] + "_mf", 1, 0.88, 110, 5100, fade=0.31)
    pizz = cut(PIZZ, 1, 0.76, 80, 4600, fade=0.26)
    bow = cut(BOW, 1, 0.96, 95, 2500, 0.03 + index * 0.12, 0.67)
    ghost = cut(HIGH_BOW, -0.5, 0.71, 110, 2300, 0.02, 0.58)
    voice = cut(("chant12", "chant16", "chant18")[index], (-0.67, -0.92, -0.85)[index],
                1.03, 175, 2700, 0.3, 0.53)

    def cue(name, layers, db=-16, wet=0.16, decay=0.53, stereo=False):
        render(name + (f"_{index}" if index else ""), layers, db, wet, decay, stereo)

    cue("jump", [(0, 0.62, grit), (0.026, 0.77, flap), (0.039, 0.54, cloth)], -19)
    cue("land", [(0, 1, weight), (0.016, 0.71, flap), (0.051, 0.63, grit), (0.097, 0.4, cloth)], -18)
    cue("roll", [(0, 0.58, rush), (0.036, 0.94, cloth), (0.143, 1, flap),
                 (0.166, 0.7, weight), (0.228, 0.59, grit), (0.34, 0.45, knock)], -17)
    cue("slide", [(0, 0.8, flap), (0.018, 0.73, grit), (0.078, 0.63, cloth),
                  (0.15, 0.6, cut("SandR2", 0.54 * speed, 0.46, 250, 4700, fade=0.2))], -18)
    cue("vault", [(0, 0.8, knock), (0.019, 0.68, flap), (0.092, 0.57, cloth), (0.127, 0.58, rush)], -17)
    cue("dash", [(0, 0.59, cloth), (0.013, 0.76, rush), (0.064, 0.57, breath),
                 (0.073, 0.64, weight), (0.045, 0.29, ghost)], -16, 0.24)
    cue("throw", [(0, 0.67, cloth), (0.067, 0.91, cut(f"swish-{index + 1}")), (0.084, 0.66, flap)], -18)
    cue("swing", [(0, 0.37, cloth), (0.056, 0.52, breath), (0.132, 0.91, rush),
                  (0.166, 0.53, flap), (0.192, 0.34, cut(f"swish-{index + 10}", 0.77))], -15)
    cue("impact", [(0, 0.96, knock), (0.007, 0.71, weight), (0.02, 0.57, crack), (0.055, 0.38, grit)], -14)
    cue("capture", [(0, 1, weight), (0.004, 0.85, knock), (0.027, 0.78, pizz),
                    (0.066, 0.36, breath), (0.18, 0.42, bow)], -14, 0.34, 1.28)
    cue("door", [(0, 0.6, cut("lock_open_01", 0.68 * speed, 0.22, 220, 5600)),
                 (0.049, 0.28, cut(f"door_0{1 + index % 2}", 0.58 * speed, 0.4, 140, 2400, 0.36 + index * 0.26, 0.13)),
                 (0.418, 0.75, cut(f"door_close_0{(1, 3, 4)[index]}", 0.83, high=4600)),
                 (0.434, 0.61, weight)], -17)
    tap = cut(f"wood_hit_0{(5, 7, 8)[index]}", 1.1, 0.13, 180, 4000)
    cue("click", [(0, 1, tap), (0.008, 0.48, cut(f"switch_0{1 + index % 2}", 0.85, 0.083))], -25, 0.05)
    cue("confirm", [(0, 0.6, tap), (0.018, 0.81, pizz), (0.039, 0.46, note)], -19, 0.15, 0.57, True)
    cue("siphon", [(0, 0.59, spark), (0.014, 0.43, breath[::-1]), (0.094, 0.5, rush),
                   (0.19, 1, note), (0.213, 0.42, cut("KSHarp_D4_mf", 0.5, 0.72, fade=0.33))], -16, 0.32, 1.12, True)
    cue("deposit", [(0, 0.64, spark), (0.033, 0.7, pizz), (0.135, 0.67, note),
                    (0.26, 0.85, cut("KSHarp_A4_mf", 1, 1.21, fade=0.55)),
                    (0.291, 1, weight), (0.298, 0.69, cut("fire-1", 0.61, 0.87, 130, 5800, 0.52, 0.41))], -14, 0.27, 1.25)
    ice = cut(f"glass_0{(1, 3, 4)[index]}", 0.74, 0.16, 550, 6900)
    cue("frost", [(0, 0.7, rush), (0.045, 0.62, breath), (0.12, 0.92, crack),
                  (0.157, 0.34, ice), (0.192, 0.6, spark), (0.216, 0.41, grit)], -15, 0.33, 1.18)
    cue("haunt", [(0, 0.46, rush), (0.018, 0.54, breath), (0.026, 0.84, ghost), (0.016, 0.62, voice),
                  (0.35, 0.77, bow), (0.42, 0.56, cut(HIGH_BOW, 0.749, 1.24, 200, 1900, fade=0.87))], -18, 0.47, 1.48)
    cue("snare", [(0, 0.67, cloth), (0.04, 0.71, pizz), (0.091, 0.93, crack),
                  (0.174, 0.78, knock), (0.24, 0.46, grit)], -15, 0.19)
    cue("shadow", [(0, 0.6, breath[::-1]), (0.011, 0.73, rush), (0.07, 0.83, weight), (0.044, 0.33, voice),
                   (0.094, 0.68, cut(BOW, 0.749, 0.91, 83, 1500, 0.044 + 0.08 * index, 0.72))], -16, 0.4, 1.25)


def rooms():
    render("tick", [(0, 1, cut("switch_01", 0.89, 0.14)), (0.014, 0.7, cut("wood_hit_05"))], -19, vorbis=True)
    render("heartbeat", [(0, 1, cut(DRUM, 0.86, 0.21, 42, 195, fade=0.11)),
                         (0.156, 0.55, cut(DRUM, 1.07, 0.2, 45, 217, fade=0.14))], -13, 0.03, vorbis=True)
    for index in range(3):
        render("breath" + (f"_{index}" if index else ""),
               [(0, 1, cut(BREATH, 0.92, 0.83, 260, 4200, 0.03 + index * 1.08, 0.24))], -15, 0.06, vorbis=True)
    scenes = {
        "choir": [(0, 0.64, cut("chant12", -0.67, 3.3, 135, 1900, 0.2, 1.1)),
                  (0.25, 0.72, cut("chant16", 0.69, 3.65, 130, 1800, 0.13, 1.43)),
                  (0.56, 0.68, cut("chant18", -1, 3.11, 150, 2100, 0.3, 1.56)),
                  (0.023, 0.75, cut(BOW, 1, 3.98, 115, 1300, fade=1.6))],
        "pages": [(0, 1, cut("paper_rustling", 0.79, 1.12, 400, 6400, fade=0.32)),
                  (1.14, 1, cut("wood_close_02", 0.72, high=3000))],
        "glass": [(0, 0.69, cut("glass_01", 0.7, high=4500)), (0.19, 0.64, cut("glass_03", 0.58, high=4900)),
                  (0.48, 0.95, cut("wood_hit_08", 0.9))],
        "embers": [(0, 1, cut("fire-1", 0.88, 3.1, 59, 6300, fade=0.74))],
        "clock": [(0, 0.75, cut("wood_cracking_01", 0.56)), (0.23, 1, cut("wood_hit_09", 0.68)),
                  (1.22, 0.67, cut("wood_hit_08", 0.86))],
    }
    for name, layers in scenes.items():
        render(name, layers, -16, 0.32, 1.61, True, True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("cache", type=Path)
    library = sources(parser.parse_args().cache)
    footsteps()
    for variation in range(3):
        gestures(variation)
    rooms()
