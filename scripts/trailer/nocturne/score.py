import argparse
from pathlib import Path

import numpy as np

from ensemble import Orchestra, RATE, midi, place


PASSAGES = ((0, 8.38), (9, 30), (34.70, 39), (41.50, 47.90), (48, 53.75), (53.75, 57.20), (57.50, 60))
THEME = "D4 - Bb4 - A4 G4"
ANSWER = "F#4 - G4 - - ."


class Plan(Orchestra):
	def line(self, voice: str, at: float, span: float, phrase: str, level: float,
			transpose: int = 0, gate: float = 0.94) -> None:
		steps = phrase.split()
		pulse = span / len(steps)
		for index, pitch in enumerate(steps):
			if pitch in (".", "-"):
				continue
			count = 1
			while index + count < len(steps) and steps[index + count] == "-":
				count += 1
			offset = (0, 0.01, -0.07, -0.03, 0.03, 0.01)[index % 6]
			stress = (1.0, 0.72, 1.07, 0.81, 0.89, 0.76)[index % 6]
			self.play(voice, midi(pitch) + transpose, at + (index + offset) * pulse,
					pulse * count * gate, level * stress)

	def chord(self, voice: str, at: float, span: float, notes: str, level: float,
			swell: float = 0, spread: float = 0.012) -> None:
		for index, pitch in enumerate(notes.split()):
			self.play(voice, pitch, at + index * spread, span, level, swell)

	def flourish(self, voice: str, start: float, end: float, notes: str, level: float) -> None:
		pitches = notes.split()
		for pitch, position in zip(pitches, np.linspace(0, 1, len(pitches)), strict=True):
			at = end - (end - start) * (1 - position) ** 1.32
			self.play(voice, pitch, at, 0.39, level * (0.46 + 0.54 * position))

	def waltz(self, at: float, span: float, chord: str, level: float) -> None:
		bass, tenor, alto, soprano = chord.split()
		self.play("plunk", bass, at, span * 0.29, level)
		self.play("pizz", midi(bass) + 12, at + 0.016, span * 0.19, level * 0.52)
		for offset, stress in ((0.315, 0.66), (0.676, 0.48)):
			self.play("pizz", tenor, at + offset * span, 0.16, level * stress)
			self.play("pinch", alto, at + offset * span + 0.013, 0.15, level * stress * 0.90)
			self.play("tiptoe", soprano, at + offset * span + 0.024, 0.13, level * stress * 0.72)

	def gallop(self, at: float, span: float, root: str, bows: str, reply: str, level: float) -> None:
		self.play("bass", root, at, span * 0.72, level * 0.73)
		self.play("plunk", root, at, 0.31, level * 0.82)
		self.line("spiccato", at - 0.012, span, bows, level * 0.79, gate=0.75)
		self.line("saltato", at - 0.018, span, reply, level * 0.72, gate=0.72)
		self.line("ricochet", at - 0.024, span, reply, level * 0.49, 12, gate=0.69)

	def roll(self, voice: str, key: str | int, start: float, end: float, count: int, level: float) -> None:
		for index in range(count):
			position = index / count
			at = end - (end - start) * (1 - position) ** 1.18
			stress = 1 if index % 2 == 0 else 0.73
			self.play(voice, key, at, 0.17, level * (0.14 + 0.86 * position ** 2) * stress)

	def table(self) -> None:
		self.play("cello", "G2", 0.02, 3.32, 0.39)
		self.play("viola", "D4", 0.38, 1.16, 0.16, 0.54)
		self.waltz(0.018, 1.83, "G1 D3 Bb3 D4", 0.86)
		self.line("felt", 0.044, 1.81, THEME, 0.96)
		self.play("pinch", "A4", 0.53, 0.11, 0.24)
		self.play("clarinet", "Bb4", 0.61, 0.54, 0.24)
		self.waltz(1.85, 1.74, "D2 D3 Bb3 G4", 0.65)
		self.line("felt", 1.85, 1.74, ANSWER, 0.75)
		self.play("bassoon", "F#3", 1.85, 0.52, 0.34)
		self.play("bassoon", "G3", 2.40, 0.58, 0.41)
		self.line("patter", 3.01, 0.58, "D3 . G3 A3", 0.38)
		self.waltz(3.59, 1.64, "Bb1 D3 G3 D4", 0.84)
		self.line("clarinet", 3.59, 1.64, "Bb4 - D5 - C5 Bb4", 0.57)
		self.line("tiptoe", 3.59, 1.64, ". D4 . G4 . F4", 0.35)
		self.waltz(5.23, 1.56, "Eb2 G3 Bb3 Eb4", 0.91)
		self.line("tongue", 5.23, 1.56, "A4 Bb4 G4 . Eb4 .", 0.46)
		self.line("pizz", 5.23, 1.56, ". . G3 A3 Bb3 C4", 0.54)
		self.play("shiver", "A4", 5.94, 1.33, 0.18, 0.75)
		self.flourish("felt", 6.36, 6.76, "Eb3 G3 Bb3 C4 Eb4 G4", 0.42)
		self.play("plunk", "D2", 6.79, 0.62, 0.93)
		self.chord("pinch", 6.79, 0.27, "F#3 A3 C4 Eb4", 0.42)
		self.line("bassoon", 6.81, 1.48, "D3 - - Eb3 D3 .", 0.55)
		self.play("patter", "A2", 8.04, 0.14, 0.53)
		self.play("plunk", "A1", 8.06, 0.16, 0.56)

	def bear(self) -> None:
		self.impact(9.01, "G1", 1.0)
		self.play("splash", 0, 9.02, 0.73, 0.27)
		self.chord("call", 9.01, 0.35, "D3 Bb3 D4", 0.48)
		self.line("snarl", 9.02, 1.25, "G2 . D3 . . D3", 0.67)
		self.line("patter", 9.01, 1.25, "G2 G3 . D3 Bb2 A2", 0.68)
		self.gallop(9.03, 1.21, "G1", "G2 D3 G3 D3 G2 D3", ". Bb3 D4 . Bb3 A3", 0.81)
		self.gallop(10.24, 1.22, "F#1", "F#2 D3 A2 D3 F#2 D3", ". C4 A3 . A3 C4", 0.76)
		self.line("patter", 10.24, 1.22, "F#2 . A2 C3 D3 Eb3", 0.70)
		self.line("call", 10.24, 1.22, ". A3 . F#3 . A3", 0.48)
		self.line("ricochet", 10.23, 1.22, "D5 . Eb5 D5 C5 A4", 0.48)
		self.gallop(11.46, 1.26, "F1", "F2 C3 F3 C3 F2 C3", "Bb3 . F4 D4 . Bb3", 0.81)
		self.line("horn", 11.46, 1.26, THEME, 0.70, -12)
		self.line("tongue", 11.48, 1.26, THEME, 0.44)
		for at in (11.46, 12.09, 12.51):
			self.play("brush", 0, at, 0.19, 0.21)
		self.gallop(12.72, 1.23, "D2", "D3 A2 D3 F#3 A3 D3", "A3 . C4 Eb4 D4 .", 0.84)
		self.line("snarl", 12.72, 1.23, "D3 . . D3 . .", 0.60)
		self.line("patter", 12.72, 1.23, "F#3 G3 A3 C4 A3 F#3", 0.60)
		self.roll("brush", 0, 13.42, 13.95, 7, 0.26)
		self.flourish("harp", 13.63, 14.03, "D3 G3 Bb3 D4 G4 Bb4 D5", 0.48)

	def spells(self) -> None:
		self.play("splash", 0, 14, 1.09, 0.17)
		self.play("cello", "G2", 14, 2.91, 0.53)
		self.waltz(14, 1.54, "G1 D3 Bb3 D4", 0.74)
		self.line("fiddle", 14.02, 1.54, THEME, 0.65)
		self.line("felt", 14.01, 1.54, THEME, 0.66)
		self.play("silk", "D5", 14.11, 1.32, 0.21, 0.6)
		self.waltz(15.54, 1.46, "Eb2 G3 Bb3 D4", 0.83)
		self.line("clarinet", 15.54, 1.46, "F4 - G4 - Bb4 D5", 0.56)
		self.line("harp", 15.54, 1.46, "Eb3 Bb3 D4 G4 Bb4 D5", 0.43, gate=2.2)
		self.play("viola", "Bb3", 15.54, 1.45, 0.41, 0.44)
		self.waltz(17, 1.48, "C2 G3 Bb3 Eb4", 0.93)
		self.play("cello", "C3", 17, 1.44, 0.46)
		self.line("flute", 17, 1.48, "Eb5 - G5 - F5 Eb5", 0.48)
		self.line("fiddle", 17, 1.48, "G4 - C5 - Bb4 G4", 0.52)
		self.flourish("harp", 17.73, 18.43, "C3 G3 Bb3 C4 Eb4 G4 Bb4 C5 Eb5", 0.44)
		self.line("spiccato", 18.48, 1.52, "D3 A2 D3 F#3 A2 D3", 0.73)
		self.line("saltato", 18.48, 1.52, ". A3 . C4 . Eb4", 0.59)
		self.play("plunk", "D2", 18.48, 0.49, 0.82)
		self.chord("viola", 18.48, 1.43, "F#3 C4", 0.42, 0.55)
		self.play("shiver", "Eb5", 18.56, 1.39, 0.37, 0.81)
		self.play("horn", "A3", 18.92, 0.99, 0.68, 0.94)
		self.play("splash", 0, 20, 1.09, 0.30, 0.7, reverse=True)
		self.roll("timpani", "D3", 19.24, 19.99, 7, 0.76)

	def caught(self) -> None:
		self.impact(20, "G1", 1.13)
		self.chord("forte", 20, 0.74, "G1 G2 D3", 0.47)
		self.play("clash", 0, 20.02, 1.13, 0.22)
		self.gallop(20, 1.52, "G1", "G2 D3 G2 Bb2 G3 D3", "Bb3 . D4 Bb3 A3 G3", 0.96)
		self.gallop(21.52, 1.48, "E1", "E2 Bb2 G3 E3 Bb2 G2", ". G3 . Bb3 E4 D4", 0.91)
		self.line("horns", 20, 1.52, THEME, 0.91, -12)
		self.line("violins", 20, 1.52, THEME, 0.78, 12)
		self.line("horn", 21.52, 1.48, "C#3 - E3 - G3 Bb3", 0.81)
		self.line("violins", 21.52, 1.48, "C#5 - D5 - E5 G5", 0.52)
		self.line("timpani", 21.52, 1.48, "E2 . . E2 . G2", 0.75)
		self.gallop(23, 1.47, "Eb1", "Eb2 Bb2 Eb3 G3 Bb2 G2", "Bb3 G3 . D4 . Bb3", 0.99)
		self.play("trombone", "Eb2", 23, 1.38, 0.54, 0.38)
		self.chord("violas", 23, 1.33, "G3 Bb3", 0.46)
		self.line("violins", 23, 1.47, "G5 - Bb5 - A5 G5", 0.68)
		self.line("oboe", 23, 1.47, "G4 - Bb4 - A4 G4", 0.45)
		self.play("drum", 0, 23, 0.95, 0.77)
		self.gallop(24.47, 1.53, "D2", "D3 A2 D3 A2 D3 A2", "A3 D4 F#4 Eb4 D4 C4", 1.02)
		self.line("call", 24.47, 1.53, "A3 . . C4 . F#3", 0.58)
		self.line("violins", 24.47, 1.53, "F#5 - Eb5 - D5 C5", 0.73)
		self.roll("snare", 0, 25.30, 25.99, 9, 0.32)
		self.impact(26, "C2", 0.91)
		self.gallop(26, 1.28, "C2", "C3 G2 C3 Eb3 C3 G2", "G3 C4 Eb4 . D4 C4", 1.08)
		self.line("horns", 26, 1.28, "Eb3 - C4 - Bb3 A3", 0.87)
		self.line("violins", 26, 1.28, "G4 - Eb5 - D5 C5", 0.83)
		self.line("snarl", 26, 1.28, "C3 . . C3 . .", 0.63)
		self.gallop(27.28, 1.22, "D2", "D3 A2 D3 A2 Eb3 D3", "A3 C4 Eb4 F#4 A4 C5", 1.08)
		self.chord("tremolo", 27.3, 1.11, "D3 A3", 0.47, 0.77)
		self.line("horns", 27.28, 1.22, "F#3 - A3 - C4 Eb4", 0.82)
		self.line("violins", 27.28, 1.22, "A4 C5 Eb5 F#5 A5 C6", 0.71)
		self.roll("timpani", "D3", 27.32, 28.5, 11, 1.09)
		self.play("clash", 0, 28.5, 1.20, 0.42, 0.86, reverse=True)
		self.impact(28.50, "G1", 1.64)
		self.chord("forte", 28.50, 1.1, "G1 G2 Db3 G3", 0.72)
		self.play("drum", 0, 28.61, 0.96, 0.47)
		self.play("tuba", "G1", 28.5, 1.48, 0.66)
		self.chord("trombone", 28.51, 1.43, "G2 Db3", 0.67)
		self.chord("horns", 28.51, 1.43, "Bb3 E4", 0.70)
		self.chord("shiver", 28.53, 1.45, "Bb4 Db5 E5", 0.44, 0.64)
		self.line("spiccato", 28.51, 1.48, "G2 . . G2 . G2", 0.94)
		self.play("snarl", "G2", 29.75, 0.26, 0.65)

	def argument(self) -> None:
		self.roll("brush", 0, 34.73, 35, 4, 0.32)
		self.flourish("piano", 34.72, 35, "D3 F#3 A3 C4 Eb4", 0.55)
		for at, bass, bows, reed, answer in (
			(35, "G1", "G2 D3 G3 D3 Bb2 D3", "D4 G4 Bb4 D5 C5 Bb4", ". . . A3 Bb3 G3"),
			(36, "Ab1", "Ab2 Eb3 Ab3 G3 Eb3 C3", "C5 Ab4 . . G4 Ab4", "Eb3 C3 Ab2 C3 Eb3 G3"),
			(37, "A1", "A2 Eb3 A3 F#3 Eb3 C3", "A4 . Eb5 C5 A4 F#4", "A2 C3 Eb3 F#3 A3 C4"),
			(38, "D2", "D3 A2 D3 Eb3 D3 C3", "A4 C5 Eb5 F#5 G5 A5", "D3 C3 A2 F#2 A2 D3"),
		):
			self.play("plunk", bass, at, 0.34, 0.82)
			self.line("spiccato", at - 0.01, 1, bows, 0.74, gate=0.78)
			self.line("patter", at, 1, answer, 0.59, gate=0.71)
			self.line("tongue", at, 1, reed, 0.41, gate=0.70)
			self.line("ricochet", at - 0.03, 1, reed, 0.46, gate=0.71)
			self.play("snarl", midi(bass) + 12, at, 0.20, 0.49)
			self.play("brush", 0, at + 0.32, 0.16, 0.23)
		self.line("call", 36.0, 1.0, "C4 . G3 . Eb3 .", 0.48)
		self.line("violas", 37, 1, "C4 - Eb4 - F#4 -", 0.44)
		self.line("horns", 38, 1, "D4 - C4 - A3 -", 0.59)
		self.chord("shiver", 38.17, 0.8, "Eb5 F#5", 0.43, 0.91)
		self.roll("snare", 0, 38.32, 39, 10, 0.33)
		self.play("splash", 0, 39, 0.78, 0.24, 0.8, reverse=True)

	def hide(self) -> None:
		seconds = np.arange(round(RATE * 0.38)) / RATE
		for index, at in enumerate((41.51, 42.64, 43.68, 44.65, 45.49, 46.24, 46.92, 47.51)):
			for lag, pitch, strength in ((0, 47, 1), (0.157 - index * 0.005, 61, 0.58)):
				phase = 2 * np.pi * (pitch * seconds + 1.18 * (1 - np.exp(-48 * seconds)))
				pulse = np.sin(phase) + 0.43 * np.sin(phase * 2) + 0.16 * np.sin(phase * 3)
				pulse *= (1 - np.exp(-240 * seconds)) * np.exp(-17.5 * seconds)
				place(self.audio, (pulse * strength * (1.45 + index * 0.125))[:, None], at + lag)
		self.play("cello", "D2", 41.63, 3.01, 0.22, 0.90)
		self.play("shiver", "A4", 42.82, 2.71, 0.10, 0.88)
		self.play("pinch", "D4", 43.69, 0.16, 0.24)
		self.play("pinch", "Eb4", 44.65, 0.16, 0.28)
		self.play("tremolo", "D3", 44.65, 2.97, 0.40, 0.92)
		self.play("viola", "F#3", 45.47, 2.24, 0.26, 0.85)
		self.play("shiver", "Eb5", 45.55, 2.12, 0.23, 0.94)
		self.play("trombone", "D2", 46.38, 1.31, 0.38, 0.97)
		self.play("splash", 0, 47.84, 0.94, 0.16, 0.92, reverse=True)

	def escape(self) -> None:
		self.impact(48, "G1", 1.50)
		self.chord("forte", 48.012, 0.74, "G1 G2 Bb3 D4", 0.68)
		self.play("clash", 0, 48.018, 1.36, 0.32)
		self.gallop(48.02, 1.60, "G1", "G2 D3 G3 D3 G2 D3", "G3 Bb3 D4 . Bb3 A3", 1.05)
		self.line("horns", 48, 1.62, THEME, 0.81, -12)
		self.line("violins", 48, 1.62, THEME, 0.94, 12)
		self.play("trombone", "G2", 48, 0.97, 0.61)
		self.line("celli", 48, 1.62, "D3 - G3 - F#3 D3", 0.73)
		self.line("snarl", 48, 1.62, ". . . D3 A2 D3", 0.64)
		self.roll("timpani", "D3", 48.82, 49.62, 9, 0.93)
		self.flourish("harp", 48.93, 49.62, "D3 F#3 A3 C4 D4 F#4 A4 C5 D5 F#5 A5", 0.57)
		self.play("splash", 0, 49.62, 1.08, 0.34, 0.78, reverse=True)
		self.impact(49.62, "Eb1", 1.25)
		self.gallop(49.62, 1.14, "Eb1", "Eb2 Bb2 Eb3 G3 Bb2 Eb3", "G3 Bb3 D4 G4 F4 D4", 0.98)
		self.chord("violas", 49.62, 1.08, "G3 Bb3 D4", 0.49)
		self.line("violins", 49.62, 1.14, "G5 - - F5 Eb5 D5", 0.82)
		self.line("horns", 49.62, 1.14, "Bb3 - - G3 F3 Eb3", 0.86)
		self.line("flute", 49.62, 1.14, "G5 - Bb5 A5 G5 F5", 0.46)
		self.play("splash", 0, 49.62, 1.28, 0.20)
		self.chord("piano", 49.62, 0.72, "Eb3 Bb3 D4 G4", 0.49, spread=0.035)
		self.gallop(50.76, 1.14, "D2", "D3 A2 D3 F#3 A3 D3", "A3 D4 F#4 A4 C5 A4", 1.04)
		self.line("horns", 50.76, 1.14, "D3 - A3 - C4 D4", 0.77)
		self.line("violins", 50.76, 1.14, "C5 - D5 - F#5 A5", 0.81)
		self.chord("trombone", 50.76, 1.07, "D3 A3", 0.66, 0.61)
		self.play("shiver", "D5", 50.84, 1, 0.40, 0.87)
		self.roll("snare", 0, 50.84, 51.88, 14, 0.38)
		self.roll("timpani", "D3", 51.1, 51.89, 8, 1.13)
		self.play("clash", 0, 51.90, 0.78, 0.31, 0.82, reverse=True)
		self.impact(51.90, "G1", 1.52)
		self.play("clash", 0, 51.91, 1.18, 0.33)
		self.chord("forte", 51.91, 1.12, "G1 G2 D3 G3 B3 D4", 0.56)
		self.play("bass", "G1", 51.9, 1.53, 0.76)
		self.chord("horns", 51.90, 1.36, "G3 B3 D4", 0.65)
		self.chord("celli", 51.90, 1.46, "G2 D3", 0.61)
		self.line("violins", 51.90, 1.64, "B5 - A5 G5 - -", 0.78)
		self.line("violas", 51.90, 1.64, "D5 - C5 B4 - -", 0.58)
		self.flourish("harp", 52.32, 53.13, "G2 D3 G3 B3 D4 G4 B4 D5 G5", 0.41)

	def punchline(self) -> None:
		self.waltz(53.76, 1.78, "G1 D3 Bb3 D4", 0.57)
		self.line("felt", 53.78, 1.76, THEME, 0.66)
		self.play("bassoon", "F#3", 55.54, 0.39, 0.36)
		self.play("plunk", "D2", 55.54, 0.31, 0.51)
		self.play("felt", "F#4", 55.54, 0.38, 0.49)
		self.play("felt", "G4", 56.06, 0.62, 0.48)
		self.play("patter", "G2", 56.26, 0.19, 0.49)
		self.play("pizz", "G3", 56.29, 0.16, 0.38)

	def title(self) -> None:
		self.impact(57.50, "G1", 1.63)
		self.play("clash", 0, 57.51, 1.78, 0.34)
		self.chord("forte", 57.52, 1.44, "G1 G2 D3 G3 Bb3 D4", 0.67)
		self.chord("celli", 57.50, 1.86, "G2 D3", 0.77)
		self.play("bass", "G1", 57.50, 1.72, 0.78)
		self.chord("trombone", 57.50, 0.83, "G2 D3", 0.66)
		self.line("horns", 57.5, 1.38, THEME, 0.83, -12)
		self.line("violins", 57.5, 1.38, THEME, 0.99, 12)
		self.line("oboe", 57.5, 1.38, THEME, 0.46)
		self.chord("violas", 57.52, 1.28, "Bb3 D4", 0.64)
		self.flourish("harp", 57.52, 58.35, "G2 D3 G3 Bb3 D4 G4 Bb4 D5 G5", 0.48)
		self.play("timpani", "D3", 58.42, 0.53, 0.87)
		self.chord("call", 58.86, 0.20, "D3 F#3 A3", 0.49)
		self.play("violins", "F#5", 58.86, 0.21, 0.68)
		self.chord("horn", 59.10, 0.52, "G3 B3 D4", 0.61)
		self.play("violins", "G5", 59.10, 0.51, 0.75)
		self.chord("piano", 59.10, 0.57, "G2 D3 B3 G4", 0.51)
		self.play("plunk", "G1", 59.10, 0.43, 0.89)


def main() -> None:
	parser = argparse.ArgumentParser(description="Gömställe · The Plan — original score with CC0 VSCO 2 CE samples")
	parser.add_argument("--output", type=Path, required=True)
	args = parser.parse_args()
	score = Plan()
	score.table()
	score.bear()
	score.spells()
	score.caught()
	score.argument()
	score.hide()
	score.escape()
	score.punchline()
	score.title()
	score.render(args.output, PASSAGES)


if __name__ == "__main__":
	main()
