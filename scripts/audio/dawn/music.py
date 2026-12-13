import argparse
from pathlib import Path

import numpy as np

import generate
from chamber import INSTRUMENTS, SHORT, Orchestra, Performance

INSTRUMENTS.update({
    "flute": ("Woodwinds/Flute/susvib/*_v1_1.wav", 12, 0.19),
    "bassoon": ("Woodwinds/Bassoon/sus/*_v1_1.wav", 12, -0.22),
    "staccato": ("Woodwinds/Bassoon/stac/*_v2_*.wav", 12, -0.22),
    "horn": ("Brass/F Horn/sus/*_v2_1.wav", 12, -0.23),
    "timpani": ("Percussion/Timpani/Timpani[1-4]_Hit_v3_*.wav", 0, -0.13),
    "ricochet": ("Strings/Viola Section/spic/*_v2_*.wav", 12, -0.34),
    "pizzicato": ("Strings/Violin Section/Pizz/*_v1_*.wav", 12, -0.37),
    "violins": ("Strings/Violin Section/susVib/*_v1.wav", 12, -0.29),
    "tremble": ("Strings/Cello Section/trem/*_v2_1.wav", 12, 0.24),
})
SHORT.update(("staccato", "pizzicato"))

VILLAGE = """
G2 D3 G3 B3 D4   | D4 G4 B4 A4 - G4 | B3 - - D4 - -
B2 D3 A3 B3 D4   | D5 - - B4 - A4  | G4 - F#4 G4 - -
C3 G3 B3 C4 E4   | G4 E4 - . D4 E4 | E5 - D5 C5 - G4
D3 A3 C4 D4 F#4  | A4 - - . . D4   | F#4 - - E4 - -
G2 D3 G3 B3 D4   | G4 - B4 A4 - G4 | D4 - - B3 - -
E2 B2 E3 G3 B3   | E5 - - D5 B4 -  | G4 - F#4 E4 - D4
A2 E3 G3 C4 E4   | C5 - B4 A4 G4 E4 | E4 - - C4 - -
D2 A2 D3 A3 C4   | F#4 - - . D4 E4 | D4 - C4 A3 - -

G2 D3 G3 B3 D4   | G4 B4 D5 B4 - A4 | B3 D4 G4 D4 - -
F#2 D3 A3 C4 D4  | A4 - - F#4 D4 - | D4 - E4 D4 - C4
E2 B2 G3 B3 D4   | E4 G4 B4 E5 - D5 | B3 - - G4 F#4 E4
B2 F#3 A3 B3 D4  | B4 - - . . A4   | D4 - - C4 B3 D4
C3 G3 B3 C4 E4   | G4 - E4 G4 C5 - | E4 - D4 E4 - -
A2 E3 G3 C4 E4   | B4 A4 - E4 - G4 | C4 - - G3 - -
D2 A2 D3 A3 C4   | F#4 D4 E4 F#4 A4 - | A3 - - C4 - D4
G2 D3 G3 B3 D4   | G4 - - . . B4   | B3 D4 G4 A4 B4 -

E2 B2 E3 G3 B3   | E5 - - G5 F#5 E5 | G4 - - B4 - -
D3 G3 B3 D4 G4   | D5 B4 - G4 - -  | G4 - - D4 - B3
C3 G3 B3 C4 E4   | E5 - D5 C5 - B4 | E4 G4 - E4 - -
B2 F#3 A3 B3 D#4 | A4 - - . F#4 B4 | D#4 - - F#4 - -
E2 B2 E3 G3 B3   | G4 - B4 E5 - F#5 | E4 - - B4 - -
F2 C3 A3 C4 E4   | G5 - E5 C5 A4 - | A4 - - F4 - E4
C3 G3 C4 E4 G4   | G4 C5 - B4 - G4 | E4 - G4 E4 - -
D2 A2 D3 A3 C4   | A4 - - . . D4   | D4 A4 - G4 F#4 E4

G2 D3 G3 B3 D4   | G4 B4 D5 A4 - G4 | B3 D4 G4 F#4 - E4
B2 D3 A3 B3 D4   | D5 - - B4 - A4   | G4 - F#4 G4 - -
C3 G3 B3 C4 E4   | G4 E4 - . D4 E4  | E5 - D5 C5 - G4
D3 A3 C4 D4 F#4  | A4 - - . . B4    | F#4 - - A4 - -
E2 B2 E3 G3 B3   | E5 - - D5 B4 -   | G4 - F#4 E4 - -
C3 G3 B3 C4 E4   | C5 - B4 G4 E4 -  | E4 - - D4 C4 -
D2 A2 D3 A3 C4   | A4 - G4 F#4 D4 - | D4 - - C4 A3 -
G2 D3 G3 B3 D4   | G4 - - . . .     | B3 - D4 G4 - -
"""

NIGHT = """
G2 D3 G3 Bb3 D4  | D4 G4 Bb4 A4 - G4 | D4 - - . . .
G2 Eb3 G3 Bb3 D4 | Eb5 - - D5 - Bb4 | . . Bb3 A3 - G3
F#2 D3 A3 C4 D4  | A4 - G4 F#4 D4 - | D4 - C4 . . .
D2 A2 D3 F#3 C4  | C5 - - . . D4   | . . . A3 - -
G2 D3 G3 Bb3 D4  | G4 - Bb4 A4 - G4 | G3 - - . D4 Eb4
Eb2 Bb2 Eb3 G3 D4 | Eb5 D5 - Bb4 - G4 | D4 - - . . .
C3 G3 Bb3 C4 Eb4 | Eb4 G4 C5 Bb4 G4 Eb4 | . . G3 A3 - Bb3
D2 A2 D3 F#3 C4  | F#4 - - . D4 F#4 | A3 - - . . .

Bb2 F3 Bb3 D4 F4 | D5 - - F5 D5 - | Bb4 - A4 F4 - -
A2 F3 A3 C4 Eb4  | C5 - A4 F4 - - | . . . C4 - -
Ab2 Eb3 G3 C4 Eb4 | C5 Eb5 - C5 G4 - | Eb4 - - G4 F4 Eb4
G2 D3 G3 B3 D4   | B4 - - . . G4 | D4 - - . . .
C3 G3 Bb3 C4 Eb4 | C5 - Bb4 C5 Eb5 D5 | . . G4 Eb4 - D4
Bb2 G3 Bb3 D4 G4 | D5 - G4 Bb4 - - | Bb3 - - . . .
A2 Eb3 A3 C4 G4  | A4 - C5 Eb5 D5 C5 | C4 Eb4 - G4 - Eb4
D2 A2 D3 F#3 C4  | A4 - F#4 . . . | D4 - - . . .

G2 D3 G3 Bb3 D4  | G4 - A4 Bb4 D5 - | . . D4 G4 - -
F2 C3 F3 A3 Eb4  | C5 - - A4 F4 - | A3 - - . . .
Eb2 Bb2 Eb3 G3 D4 | G4 Bb4 Eb5 D5 - Bb4 | . . . D4 Eb4 -
D2 A2 D3 F#3 C4  | A4 - - . F#4 D4 | F#4 - - . . .
G2 D3 G3 Bb3 D4  | Bb4 - D5 G5 - F5 | D4 - - Bb3 - A3
C3 G3 Bb3 C4 E4  | E5 - D5 C5 - G4 | G3 - - . E4 G4
Eb2 Bb2 Eb3 G3 C4 | Bb4 - G4 Eb4 - G4 | C4 - Bb3 G3 - -
D2 A2 D3 F#3 C4  | A4 - - . . D4 | F#3 - - . . .

Eb2 Bb2 Eb3 G3 D4 | G4 Bb4 D5 Eb5 - D5 | G4 - F4 Eb4 - -
D2 Bb2 D3 F3 Bb3 | F5 - - D5 Bb4 - | . . D4 F4 - -
C2 G2 C3 Eb3 Bb3 | Eb5 D5 C5 G4 - F4 | Eb4 - - . G4 Eb4
Bb2 F3 Bb3 D4 F4 | D4 - - . F4 Bb4 | D4 - - . . .
A2 Eb3 A3 C4 G4  | C5 - Eb5 G5 - Eb5 | . . C4 Eb4 - D4
Ab2 Eb3 Ab3 C4 Eb4 | C5 - - Ab4 Eb4 - | C4 - - . . .
G2 D3 G3 Bb3 D4  | G4 - D5 Bb4 A4 G4 | D4 - Bb3 G3 - -
D2 A2 D3 F#3 C4  | F#4 - - . . . | . . A3 C4 - -
"""


def bars(score, pulse):
    start = 0
    for index, measure in enumerate(score.strip().replace("\n\n", "\n").splitlines()):
        chord, melody, answer = (part.split() for part in measure.split("|"))
        assert len(chord) == 5 and len(melody) == len(answer) == 6, measure
        yield index, start, pulse[index], chord, melody, answer
        start += 6 * pulse[index]


def phrase(track, voice, notes, start, pulse, gain):
    for position, note in enumerate(notes):
        if note in (".", "-"):
            continue
        length = 1
        while position + length < len(notes) and notes[position + length] == "-":
            length += 1
        duration = pulse * length
        accent = (1.04, 0.78, 0.83, 0.96, 0.81, 0.72)[position % 6]
        track.play(voice, note, start + position * pulse, duration - 0.035, gain * accent)


def village(orchestra):
    pulses = np.array([
        274, 259, 251, 287, 269, 247, 264, 285,
        248, 255, 247, 261, 251, 255, 267, 300,
        284, 271, 263, 293, 267, 251, 265, 290,
        255, 247, 249, 265, 248, 256, 280, 318,
    ]) / 1000
    track = Performance(orchestra, 6 * sum(pulses))
    for index, start, pulse, chord, melody, answer in bars(VILLAGE, pulses):
        bass, tenor, alto, middle, high = chord
        section, bar = divmod(index, 8)
        lead = ("clarinet", "flute", "violin", "clarinet")[section]
        level = (0.95, 1, 0.87, 0.76, 1.01, 1.08, 0.96, 0.75)[bar]
        phrase(track, lead, melody, start, pulse, 1.1 * level)
        if bar in (2, 3, 5, 7) or section >= 2:
            voice = ("flute", "clarinet", "clarinet", "violin")[section]
            phrase(track, voice, answer, start, pulse, 0.51 * level)
        if section == 3:
            phrase(track, "flute", melody, start + 0.018, pulse, 0.39 * level)
        track.play("bass", bass, start, 1.2, 0.72 * level)
        track.play("pluck", tenor, start + 3 * pulse, 0.59, 0.61 * level)
        if section == 2:
            track.play("cello", tenor, start, 5.7 * pulse, 0.53 * level)
            track.play("violins", high, start + pulse, 4.7 * pulse, 0.24 * level)
        else:
            track.play("pizzicato", high, start + pulse, 0.3, 0.43 * level)
            track.play("pizzicato", middle, start + 4 * pulse, 0.32, 0.33 * level)
            if bar in (1, 4, 6):
                track.play("staccato", tenor, start + 2 * pulse, 0.33, 0.4 * level)
                track.play("staccato", alto, start + 3 * pulse, 0.38, 0.48 * level)
        if section in (1, 3) or bar in (0, 4, 6):
            track.play("viola", alto, start + 0.04, pulse * 5.65, 0.36 * level)
        pattern = (tenor, alto, middle, high, middle, alto)
        for position, key in enumerate(pattern):
            if position in (0, 2, 4) or section == 2 or bar in (3, 7):
                gain = 0.45 if position == 0 else 0.29
                track.play("harp", key, start + position * pulse, 0.82, gain * level)
        if bar in (3, 7):
            track.play("harp", high[:-1] + str(int(high[-1]) + 1), start + 5.52 * pulse, 1.15, 0.4)
    track.render("village", True, 0.73)


def forest(orchestra):
    pulses = np.array([
        236, 225, 228, 245, 225, 219, 217, 240,
        234, 224, 222, 243, 230, 221, 219, 251,
        219, 210, 206, 214, 211, 205, 218, 234,
        222, 221, 210, 226, 218, 212, 232, 264,
    ]) / 1000
    hush = Performance(orchestra, 6 * sum(pulses))
    chase = Performance(orchestra, 6 * sum(pulses))
    for index, start, pulse, chord, melody, answer in bars(NIGHT, pulses):
        bass, tenor, alto, middle, high = chord
        section, bar = divmod(index, 8)
        level = (1.07, 0.92, 0.8, 0.69, 0.87, 0.93, 1.04, 0.83)[bar]
        hush.play("bass", bass, start, 1.1, 0.88 * level)
        hush.play("cello" if section % 2 else "tremble", tenor, start, pulse * 5.85, 0.41 * level)
        phrase(hush, ("clarinet", "flute", "viola", "clarinet")[section], answer, start, pulse, 0.68 * level)
        for step in ((2, 4.5), (1.5, 3), (3, 5), (3,))[index % 4]:
            hush.play("pluck" if step == 3 else "pizzicato", alto if step == 3 else middle,
                      start + pulse * step, 0.45, 0.56 * level)
        if bar in (1, 3, 6, 7):
            hush.play("tremolo", high, start + pulse, 4.8 * pulse, 0.2 * level)
        if bar in (0, 3, 5, 7):
            hush.play("harp", high, start + 1.5 * pulse, 1.3, 0.4 * level)
            hush.play("harp", middle, start + 3 * pulse, 0.78, 0.23 * level)

        phrase(chase, ("violins", "violin", "flute", "violins")[section], melody, start, pulse, 0.93 * level)
        if bar in (0, 2, 4, 6):
            chase.play("horn", alto, start, 4.7 * pulse, 0.58 * level)
            chase.play("timpani", bass, start, 1.07, 0.93 * level)
        else:
            chase.play("bassoon", tenor, start, 3.2 * pulse, 0.51 * level)
            chase.play("timpani", tenor, start + 3 * pulse, 0.78, 0.6 * level)
        if bar in (3, 7):
            for step in (4.5, 5, 5.5):
                chase.play("timpani", tenor, start + step * pulse, 0.33, (step - 4.1) * 0.35)
        for step, key in enumerate((bass, tenor, alto, tenor, bass, tenor)):
            strength = (1.1, 0.63, 0.72, 0.91, 0.72, 0.76)[step]
            chase.play("spiccato", key, start + pulse * step, 0.17, strength * 0.82 * level)
        for step in ((1.5, 2, 4.5, 5), (0, 2.5, 3, 5), (0.5, 2, 3.5, 5.5), (0, 1.5, 3))[index % 4]:
            chase.play("ricochet", high if step >= 3 else middle, start + step * pulse, 0.18, 0.46 * level)
    hush.render("understory", True, 0.63)
    chase.render("pursuit", True, 0.78)


def signals(orchestra):
    rune = Performance(orchestra, 2.85)
    rune.play("pizzicato", "D4", 0.021, 0.4, 0.32)
    rune.play("flute", "G5", 0.109, 0.83, 0.94)
    rune.play("viola", "D4", 0.15, 1.03, 0.28)
    rune.play("violins", "G4", 0.22, 1.13, 0.29)
    rune.render("rune", False, 0.58)

    dawn = Performance(orchestra, 9.2)
    for step, key in enumerate("D3 A3 C4 D4 F#4 A4 C5 D5 F#5 A5".split()):
        dawn.play("harp", key, 0.94 - 0.92 * (1 - step / 9) ** 1.4, 1.15, 0.47 + 0.035 * step)
    dawn.play("tremolo", "D5", 0.13, 0.74, 0.3)
    dawn.play("timpani", "G2", 0.98, 2.4, 1.0)
    for start, bass, cello, horn, strings in (
        (0.98, "G2", "D3", "G3", "B4"),
        (2.43, "C3", "G3", "E4", "G4"),
        (3.87, "D2", "A3", "C4", "F#4"),
        (5.31, "G2", "D3", "B3", "G4"),
    ):
        length = 2.3 if start == 5.31 else 1.36
        dawn.play("bass", bass, start, length, 0.86)
        dawn.play("cello", cello, start, length, 0.67)
        dawn.play("horn", horn, start, length, 0.65)
        dawn.play("violins", strings, start, length, 0.51)
        dawn.play("harp", strings, start + 0.03, length, 0.46)
    tune = "D5 G5 B5 A5 - G5 E5 - D5 C5 - E5 A5 - G5 F#5 D5 - G5 - - - - -".split()
    phrase(dawn, "flute", tune, 0.98, 0.24, 0.76)
    phrase(dawn, "clarinet", [key[:-1] + str(int(key[-1]) - 1) if key != "-" else key for key in tune],
           0.98, 0.24, 0.63)
    dawn.render("dawn", False, 0.75)

    dusk = Performance(orchestra, 6.6)
    dusk.play("timpani", "G2", 0.04, 1.8, 1.05)
    dusk.play("tremble", "G2", 0.12, 2.4, 0.6)
    dusk.play("viola", "D4", 0.13, 2.45, 0.35)
    phrase(dusk, "bassoon", "D3 G3 Bb3 Ab3 - G3 F#3 - - G2 - -".split(), 0.17, 0.33, 1.0)
    dusk.play("cello", "D3", 2.15, 1.02, 0.57)
    dusk.play("bass", "G1", 3.15, 2.1, 0.78)
    dusk.play("pluck", "G3", 3.18, 1.43, 0.69)
    dusk.play("pizzicato", "Bb4", 3.72, 0.4, 0.32)
    dusk.render("defeat", False, 0.61)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("vsco", type=Path)
    generate.OUTPUT = generate.ROOT / "scenes/dawn/sound"
    generate.OUTPUT.mkdir(parents=True, exist_ok=True)
    ensemble = Orchestra(parser.parse_args().vsco)
    village(ensemble)
    forest(ensemble)
    signals(ensemble)
