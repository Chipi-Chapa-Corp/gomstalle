import argparse
from pathlib import Path

import numpy as np

from chamber import Orchestra, Performance, RESONANT, pitch


NIGHT = """
D2 A3 F4 D5 | A4 D5 - C#5 F4 E4    | D2 . A2,D3 F3 . E3,C#3
Bb2 F3 A3 D5 | D4 - - . F4 A4     | Bb2 D3,F3 . A3 F3,D3 A2
G2 D3 Bb3 E4 | Bb4 - A4 G4 - E4   | G2 . D3 E3,Bb2 . G2
A2 E3 G3 C#5 | C#4 - - . . A3     | A2 E3 . Bb2,A2 . E3,C#3
D3 A3 F4 A4 | D4 F4 - E4 C#4 D4   | D3 F3,A3 . F3,D3 A2 .
C3 G3 E4 C5 | G4 - - E4 . C5      | C3 . G3,E3 C3 . G2
Eb3 Bb3 G4 D5 | Bb4 - G4 D4 - F4  | Eb3 G3 F3,Eb3 Bb2 . D3
A2 E3 G3 C#5 | E4 - - . . .       | A2 E3 . C#3,E3 . A2,Bb2

G2 D3 Bb3 A4 | . D4 G4 - F#4 Bb3  | G2 D3,G3 . A3 . Bb3,A3
F2 A3 D4 A4 | A3 - - . C4 D4      | F2 . A2,D3 . A2 D3,F3
Eb2 Bb3 G4 D5 | G4 - - . F4 Eb4   | Eb2 Bb2 . G3 . D3,Eb3
D2 A3 F#4 C5 | F#4 - C5 Bb4 A4 .  | D2 . C3 A2 . F#2,A2
G2 D3 Bb3 E4 | G4 - - . D4 E4     | G2 G3 . D3 E3,Bb2 G2
F2 Bb3 D4 F5 | F4 - D4 Bb3 - .    | F2 Bb2,D3 F3 . D3 F3,A3
E2 Bb3 D4 G4 | . G4 Bb4 - A4 G4   | E2 . G2 Bb2,D3 . G3
A2 G3 C#4 E5 | C#4 - E4 - - .     | A2 . E3 G3,E3 C#3 E3,C#3

Bb2 F3 A3 D5 | D5 - - C5 A4 F4    | Bb2 D3 . F3,A3 . G3,F3
A2 C4 F4 C5 | C5 - A4 . . G4      | A2 . E3 F3 C3 .
G2 D3 Bb3 G4 | F4 - - D4 . Bb3    | G2 . Bb2 D3 . D3,G3
C3 G3 Bb3 E5 | E4 - G4 . G4 C5    | C3 E3,G3 . Bb3 G3,E3 C3
F2 C4 A4 E5 | A4 - - . E5 F5      | F2 C3 . A3 . C3,E3
E2 G3 C4 G4 | G5 - E5 C5 - .      | E2 G2 C3 G3,E3 . G2
Eb2 Bb3 C4 G4 | . G4 C5 - Bb4 G4  | Eb2 G2,Bb2 . C3 . Eb3,G3
D2 A3 F#4 C5 | F#4 - - D4 . .     | D2 . D3 . C3,A2 F#2,A2

G2 D3 Bb3 E4 | G4 - - . A4 Bb4    | G2 D3 . G3,Bb3 . A3,G3
Eb2 Bb3 G4 D5 | D5 - Eb5 Bb4 - G4 | Eb2 . G3 . Bb2,D3 Eb3
D2 F3 Bb3 D5 | F4 - - Bb4 . A4    | D2 F3 . D3,Bb2 . F3
D2 A3 F#4 C5 | C5 - A4 F#4 - .    | D2 . F#2,A2 D3 . Eb3,D3
G2 D3 Bb3 G4 | D4 G4 - . D4 Bb3   | G2 D3 . A2,Bb2 . D3
G2 Eb3 Bb3 D5 | Eb4 - - . G4 F4   | Eb3 . Bb2 . G2 .
E2 D3 G3 Bb4 | E4 - . D4 Bb3 -    | E2 G2,Bb2 . G3 . D3,Bb2
A2 E3 G3 C#5 | A3 - - . . .       | A2 . C#3 E3,G3 . E3,C#3

D3 A3 F4 D5 | A4 D5 - C#5 F4 E4   | D3 A2,D3 F3 . A3 G3,F3
C#3 A3 F4 A4 | F4 - . E4 C#4 A3   | C#3 . A2 C#3,E3 . A3
C3 A3 D4 F5 | . A4 D5 - C5 F4     | C3 . F3,A3 C4 . A3,F3
B2 G3 D4 G4 | G4 - - A4 B4 D5     | B2 D3 . G3 D3 B2,D3
Bb2 F3 D4 G4 | F5 - - E5 D5 .     | Bb2 . D3 G3 . F3,D3
G2 D3 Bb3 E5 | G4 Bb4 - A4 . G4   | G2 G3 . Bb3,A3 G3 .
G2 Bb3 C#4 E5 | E4 - . Bb4 - G4   | G2 . Bb2 C#3 E3,G3 .
A2 E3 G3 C#5 | C#5 - - . . A4     | A2 E3 . G3,E3 . C#3,A2

F2 A3 D4 E5 | D5 - A4 F4 - E4     | F2 . A2 D3,F3 . A3
Bb2 F3 D4 G4 | D4 - G4 . . D4     | Bb2 D3 . F3 . G3,F3
A2 C4 F4 A4 | C4 F4 - E4 A3 -     | A2 . C3 F3,E3 . C3
C3 G3 Bb3 E5 | G3 - - . E4 G4     | C3 . E3 G3 . Bb3,G3
G2 D3 Bb3 A4 | A4 - Bb4 F4 - D4   | G2 D3,G3 . Bb3 . A3,G3
F2 A3 D4 A4 | A3 - - . D4 E4      | F2 . D3 . A2 F3,D3
E2 Bb3 D4 G4 | G4 . Bb4 - G4 E4   | E2 . Bb2 G3,E3 D3 .
A2 E3 G3 C#5 | C#4 - - . . .      | A2 E3 . A3 . G3,E3

Eb2 Bb3 G4 D5 | . G4 Bb4 D5 - C5  | Eb2 . G2 Bb2,D3 Eb3 .
D2 F3 Bb3 D5 | Bb4 - - A4 F4 .    | D2 Bb2 . F3 D3,Bb2 .
C3 G3 Bb3 D5 | G4 D5 - C5 Bb4 G4  | C3 . G3,Bb3 . G3 E3,D3
A2 F3 D4 A4 | A4 - - . E4 D4      | A2 . D3 F3 . A3,F3
Bb2 F3 A3 D5 | F4 - A4 D5 - C5    | Bb2 F3 . A3,F3 . D3
A2 C4 F4 A4 | A4 - . G4 F4 -      | A2 C3,E3 . F3 . E3,C3
G2 Bb3 D4 E5 | E4 G4 - Bb4 . G4   | G2 . Bb2 E3 . D3,Bb2
A2 E3 G3 C#5 | E4 - - C#4 . A3    | A2 . E3 C#3,A2 . E3,C#3

D2 A3 F4 D5 | A4 D5 - C#5 F4 E4   | D2 D3 . F3,A3 . E3,C#3
Bb2 F3 A3 D5 | D4 - - . A4 Bb4    | Bb2 F3,D3 . A2 Bb2 D3,F3
G2 D3 Bb3 E5 | E5 - D5 Bb4 - G4   | G2 . D3 G3 . Bb3,G3
A2 E3 G3 C#5 | C#5 - A4 E4 . G4   | A2 C#3,E3 . A3 . G3,E3
A2 F3 D4 A4 | F4 - E4 D4 - A3     | A2 D3 . F3 D3 .
G2 Bb3 Eb4 D5 | Bb3 Eb4 - D4 . G4 | G2 . Bb2 Eb3 . D3,Bb2
A2 G3 D4 E5 | E4 - - . D4 .       | A2 . D3 E3 . G3,E3
A2 E3 G3 C#5 | C#4 - - . . .      | A2 C#3 E3 . Bb2,A2 .
"""

MEASURES = [tuple(part.split() for part in line.split("|")) for line in NIGHT.splitlines() if line]
ANSWERS = {
    1: ("violin", "A4 D5 - C#5 F5 E5 | E5 - - C5 - . | G4 Bb4 D5 - Eb5 Bb4 | A4 - G4 E4 - C#4"),
    2: ("violin", "D5 - Bb4 A4 - G4 | F4 A4 D5 - E5 F5 | Bb4 - . D5 G5 - | A5 - F#5 . D5 C5"),
    4: ("violin", "F4 - A4 . D5 - | F5 - E5 . C5 - | Bb4 - . D5 G5 - | G5 E5 - D5 C5 Bb4"),
    6: ("flute", "D5 - . Bb4 D5 G5 | G5 - . Eb5 - D5 | Bb4 D5 - F5 - . | A5 - F#5 D5 - C5"),
    9: ("clarinet", "D4 - . G4 - F4 | E4 G4 - D4 - . | Bb3 E4 - C#4 G4 - | A4 - G4 E4 - ."),
    10: ("violin", "F5 - E5 D5 - A4 | Bb4 D5 - G5 - F5 | E5 - C5 . F5 - | E5 D5 C5 - Bb4 G4"),
    13: ("flute", "D5 - C5 F5 - E5 | F5 C5 - E5 - F5 | G5 - . E5 - D5 | C#5 - D5 E5 G5 E5"),
    14: ("violin", "D5 - F5 E5 - C#5 | D5 - - F5 C5 D5 | Bb4 D5 - E5 - Bb4 | A4 C#5 - G5 - E5"),
}
BAR_SECONDS = np.array([
    3.13, 2.92, 2.76, 3.19, 3.07, 2.83, 2.94, 3.16,
    3.04, 2.96, 3.08, 2.92, 2.88, 2.84, 2.98, 3.30,
    3.12, 3.04, 2.96, 2.88, 2.90, 2.82, 2.92, 3.36,
    2.86, 2.92, 2.82, 2.77, 3.05, 3.11, 3.14, 3.33,
    3.20, 3.04, 2.97, 2.79, 2.94, 2.83, 2.89, 3.34,
    3.08, 3.02, 2.96, 2.94, 3.13, 3.04, 2.79, 3.04,
    3.24, 3.02, 2.83, 2.91, 2.98, 2.83, 2.94, 3.25,
    3.03, 2.92, 2.85, 2.83, 2.94, 3.01, 3.08, 3.34,
])


def phrase(track, voice, notes, start, beat, level):
    assert len(notes) == 6, notes
    for step, note in enumerate(notes):
        if note in (".", "-"):
            continue
        length = 1
        while step + length < 6 and notes[step + length] == "-":
            length += 1
        accent = (0.96, 1.05, 0.78, 0.89, 0.83, 0.67)[step]
        track.play(voice, note, start + step * beat, beat * length, level * accent)


def nocturne(orchestra, menu):
    order = [0, 1, 4, 5, 6, 7] if menu else range(16)
    voices = ("violin", "piano", "clarinet", "flute", "violin", "piano") if menu else (
        "piano", "clarinet", "clarinet", "harp", "flute", "piano", "violin", "clarinet",
        "piano", "violin", "harp", "clarinet", "flute", "violin", "piano", "clarinet",
    )
    stretch = 1.17 if menu else 1
    track = Performance(orchestra, sum(BAR_SECONDS[page * 4:page * 4 + 4].sum() for page in order) * stretch)
    start = 0
    for page, voice in zip(order, voices, strict=True):
        for section in range(4):
            bar = page * 4 + section
            chord, melody, _ = MEASURES[bar]
            bass, tenor, alto, soprano = chord
            duration = BAR_SECONDS[bar] * stretch
            beat = duration / 6
            level = (0.91, 0.68, 0.79, 0.54, 1.05, 0.74, 1.13, 0.56, 0.85, 1.12, 0.62, 0.76, 0.88, 1.1, 1.0, 0.63)[page]
            level *= (0.96, 0.84, 1.06, 0.78)[section]
            phrase(track, voice, melody, start, beat, level * (1.22 if voice in RESONANT else 1))
            if page in (2, 5, 7, 10, 13):
                track.play("pluck", bass, start, 1.2, level * 0.73)
                track.play("viola", tenor, start + beat * 0.5, 5.3 * beat, level * 0.45)
            else:
                track.play("cello", bass, start, duration, level * 0.50)
                track.play("piano", tenor, start + 0.06, beat * 3, level * 0.48)
            if page in (1, 4, 6, 9, 12, 14) or menu:
                track.play("viola", alto, start + beat * 1.4, beat * 4.5, level * 0.33)
            if section in (1, 3):
                answer = "piano" if voice == "harp" else "harp"
                track.play(answer, alto, start + beat * 3.03, beat * 2.3, level * 0.57)
                track.play(answer, soprano, start + beat * (4.48 if section == 1 else 5), beat * 1.8, level * 0.52)
            if menu or page in (6, 8, 11, 13):
                track.play("harp", bass, start + 0.02, beat * 3, level * 0.59)
                track.play("harp", tenor, start + beat * 1.95, beat * 3, level * 0.38)
            start += duration
    track.render("castle_music" if menu else "nocturne", True, 0.81)


def pursuit(orchestra):
    track = Performance(orchestra, BAR_SECONDS.sum())
    start = 0
    dynamics = (0.89, 1.06, 0.81, 0.68, 0.95, 1.12, 1.21, 0.62, 0.74, 0.91, 1.13, 0.83, 0.66, 0.96, 1.23, 1.02)
    for bar, (chord, _, bows) in enumerate(MEASURES):
        bass, tenor, alto, soprano = chord
        duration = BAR_SECONDS[bar]
        beat = duration / 6
        page = bar // 4
        level = dynamics[page] * (1, 0.88, 1.12, 0.95, 1.07, 0.84, 1.16, 0.79)[bar % 8]
        assert len(bows) == 6, bows
        for step, group in enumerate(bows):
            if group == ".":
                continue
            notes = group.split(",")
            for index, note in enumerate(notes):
                at = start + (step + index / len(notes)) * beat
                voice = "ricochet" if pitch(note) >= 55 else "spiccato"
                accent = (1, 0.69, 0.57, 0.9, 0.65, 0.76)[step]
                track.play(voice, note, at, 0.31, level * accent * (0.72 if index else 1))
        track.play("bass", bass, start, 1.12, level * 0.73)
        if page in ANSWERS:
            voice, response = ANSWERS[page]
            phrase(track, voice, response.split("|")[bar % 4].split(), start, beat, level * 0.67)
            track.play("cello", bass, start, beat * 5, 0.41 * level)
        else:
            track.play("tremolo", soprano, start + 0.28, duration - 0.33, 0.28 * level)
            track.play("horn", tenor, start, beat * (3 if bar % 2 else 5), 0.51 * level)
        accents = ((2.5, 4.5), (1.5, 3, 5.5), (0, 2, 4), (1.5, 2, 4.5, 5))[bar % 4]
        for index, step in enumerate(accents):
            track.play("ricochet", alto if index % 2 == 0 else tenor, start + step * beat, 0.23, level * 0.51)
        if bar % 4 in (0, 3):
            track.play("timpani", bass, start, 1.4, level * 0.43)
        start += duration
    track.render("pursuit", True, 0.78)


def signals(orchestra):
    shrine = Performance(orchestra, 3.4)
    for note, at, gain in [("A4", 0.04, 0.72), ("D5", 0.19, 0.94), ("F5", 0.28, 0.46), ("A5", 0.49, 0.39)]:
        shrine.play("harp", note, at, 1.45, gain)
    shrine.play("flute", "D5", 0.21, 1.05, 0.30)
    shrine.render("shrine", False, 0.48)

    opening = Performance(orchestra, 3.4)
    opening.play("bass", "D2", 0.05, 1.5, 0.63)
    opening.play("piano", "A3", 0.11, 1.78, 0.78)
    opening.play("viola", "D4", 0.23, 1.8, 0.42)
    opening.render("round_start", False, 0.51)

    ending = Performance(orchestra, 4.2)
    ending.play("cello", "D3", 0.11, 2.4, 0.55)
    for index, note in enumerate(("A4", "D5", "C#5", "F4", "D4")):
        ending.play("piano", note, (0.03, 0.25, 0.76, 1.03, 1.44)[index], 1.5, 0.87)
    ending.render("round_end", False, 0.64)

    portal = Performance(orchestra, 5.5)
    portal.play("cello", "D2", 0.1, 3.3, 0.57)
    portal.play("tremolo", "E5", 0.12, 1.52, 0.44)
    portal.play("viola", "Bb3", 0.13, 1.46, 0.42)
    for index, note in enumerate(("D3", "A3", "Bb3", "E4", "F4", "A4", "Bb4", "E5", "F5", "A5", "D6")):
        portal.play("harp", note, 1.58 - 1.44 * (1 - index / 10) ** 1.5, 1.35, 0.31 + 0.041 * index)
    portal.play("timpani", "D2", 1.58, 2.6, 1.38)
    portal.play("piano", "D3", 1.59, 2.6, 0.85)
    portal.play("horn", "A3", 1.52, 2.0, 0.78)
    portal.play("violin", "D5", 1.57, 2.28, 0.53)
    portal.render("portal", False, 0.78)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("vsco", type=Path, help="https://github.com/sgossner/VSCO-2-CE/tree/440300901dfe9275fd84e0b7763af1f8443ae62e")
    orchestra = Orchestra(parser.parse_args().vsco)
    signals(orchestra)
    nocturne(orchestra, menu=True)
    nocturne(orchestra, menu=False)
    pursuit(orchestra)
