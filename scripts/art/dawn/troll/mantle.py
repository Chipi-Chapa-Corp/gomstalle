from math import cos, sin, tau
from random import choice, uniform

import numpy as np

from palette import BARK, MOSS
from sculpt import path_axes, sample, tint, unit


def blade(joint, line, widths, normal, color, mark):
	center = np.asarray(line)
	across, outward = path_axes(center, False, normal)
	fold = np.array([1, 0.47, 0, -0.55, -1, -0.38, 0.44])
	rib = np.array([-0.04, 0.113, 0.363, 0.07, 0.14, -0.19, -0.24])
	curl = np.linspace(-0.15, uniform(-0.6, 0.58), len(center))[:, None]
	offset = across[:, None] * fold[:, None] + outward[:, None] * (rib + curl * fold)[:, :, None]
	vertices = center[:, None] + np.asarray(widths)[:, None, None] * offset
	value = np.linspace(0.65, 1.15, len(center))[:, None] * [0.83, 1.01, 1.24, 0.93, 0.84, 0.72, 0.81]
	joint.strips(vertices, color, mark, shade=value)


def frond(joint, root, direction, normal, length, tones):
	reach = unit(np.array(direction))
	across = unit(np.cross(normal, reach))
	phase = np.linspace(0, 1, 7)[:, None]
	stem = root + length * (phase * reach + np.sin(phase * 3.4) * across * uniform(-0.19, 0.19) + phase**2 * [0, -0.27, 0])
	joint.path("726139", stem, np.linspace(0.015, 0.002, 7), 5, 1, BARK, up=normal)
	for index in range(1, len(stem)):
		root = stem[index]
		spread = (1 - 0.16 * index) * (-1 if index % 2 else 1)
		tip = root + length * uniform(0.3, 0.48) * (reach + 1.55 * spread * across)
		width = length * uniform(0.064, 0.113)
		line = [root, root * 0.68 + tip * 0.32 + normal * width * 0.34, root * 0.31 + tip * 0.69 + normal * width * 0.74, tip]
		blade(joint, line, [0.003, width, width * 0.76, 0.001], normal, choice(tones), MOSS)


def antler_growth(head, beam, side):
	for index in range(1, 4):
		root = beam[index]
		normal = unit(np.array([side * 0.27, 0.21, 1]))
		hanging = index != 3
		tones = ("7e903e", "b6a344", "677e3d") if hanging else ("d77c30", "edac42", "b95624")
		direction = [side * uniform(0.16, 0.64), -1 if hanging else 0.8, 0.37]
		frond(head, root + normal * (0.17 - 0.027 * index), direction, normal, uniform(0.34, 0.51), tones)
		if hanging:
			for strand in range(5):
				length = uniform(0.22, 0.62)
				start = root + [side * strand * 0.026, 0.027 * strand, 0.062]
				points = [start, start + [0.01, -0.084, 0.099], start + [0.056, -0.54 * length, 0.146], start + [uniform(-0.084, 0.035), -length, 0.111]]
				blade(head, points, [0.016, 0.038, 0.024, 0.001], normal, tint("939949", uniform(0.77, 1.18)), MOSS)


def mantle(body):
	def nap(points, angle, progress):
		points[:, :, 1] += (0.063 * np.cos(angle * 5 + progress) + 0.071 * np.sin(angle * 2)) * (1 - progress)
		points[:, :, 2] += 0.067 * np.sin(angle * 7 - progress) * (1 - progress)

	body.form(
		"35493a",
		[
			(1.36, 1.165, 0.84),
			(1.72, 1.524, 1.08, -0.062),
			(2.09, 1.516, 1.08, -0.092),
			(2.429, 1.227, 0.967, -0.158),
			(2.651, 0.836, 0.681, -0.231),
			(2.753, 0.363, 0.296, -0.26),
			(2.764, 0.008, 0.007, -0.262),
		],
		36,
		2,
		MOSS,
		warp=nap,
		caps=(-1,),
	)
	for lane in range(25):
		start = lane * 0.081 - 0.99 + uniform(-0.035, 0.035)
		sweep = 0.22 * sin(4 * start + 1.6) + uniform(-0.14, 0.14)
		rise = uniform(-0.048, 0.079) - 0.28 * start**2
		spine = np.array(
			[
				(start * 0.79, 2.43 + rise, 0.231),
				(start * 0.89 - 0.101, 2.779 + rise, 0.063),
				(start, 2.877 + rise, -0.237),
				(start + sweep, 2.812 + rise, -0.625),
				(start + sweep * 1.33, 2.633 + rise, -0.879),
				(start + sweep * 1.52, 2.292 + rise + uniform(-0.247, 0.181), -1.104 + 0.23 * start**2),
			]
		)
		width = uniform(0.083, 0.172)
		blade(body, spine, width * np.array([0.24, 0.74, 1, 0.94, 0.6, 0.01]), [0, 1, -0.41], tint("424e31", uniform(0.71, 1.19)), MOSS)
	for row, count in enumerate((36, 34, 30, 26)):
		for index in range(count):
			angle = tau * (index + uniform(-0.27, 0.27) + row * 0.51) / count
			side, front = sin(angle), cos(angle)
			if front > 0.71 and row < 3:
				continue
			normal = np.array([side, 0.16, front])
			across = np.array([front, 0, -side])
			shrug = 0.128 * side + 0.08 * sin(5 * angle)
			slope = 0.216 * row + uniform(-0.157, 0.148) + 0.117 * sin(3 * angle + row)
			reach = 1.57 + 0.051 * row
			spill = uniform(-0.14, 0.19)
			hem = 0.581 + slope + 0.51 * abs(side) + 0.26 * max(front, 0) + shrug + uniform(-0.156, 0.13)
			line = np.array(
				[
					((0.42 + 0.094 * row) * side, 2.49 + 0.08 * front, 0.343 * front - 0.203),
					(0.69 * side, 2.597 + slope * 0.204, 0.635 * front - 0.155),
					(1.256 * side, 2.24 + slope * 0.398, 0.939 * front - 0.075),
					(reach * side, 1.934 + slope * 0.45 + shrug * 0.54, 1.197 * front - 0.036),
					((reach + 0.057) * side, 0.96 + slope * 0.224 + hem * 0.5, 1.212 * front - 0.096),
					((reach + spill) * side, hem, (1.031 + spill) * front - 0.082),
				]
			)
			bend = 0.34 * sin(3 * angle + 0.73) + uniform(-0.19, 0.16)
			line += across * np.array([0, -0.36 * bend, -0.19 * bend, bend, 1.23 * bend, bend + uniform(-0.19, 0.16)])[:, None]
			widths = np.array([0.081, 0.194, 0.253, 0.229, 0.172, 0.002]) * uniform(0.79, 1.23)
			if front > 0.71:
				line[2:, 2] -= 0.35
				line[3:, 1] += [0.16, 0.29, 0.43]
				line[3:, 0] += np.sign(side) * np.array([0.13, 0.21, 0.29])
			tone = tint(("202530", "283335", "384336", "495333")[row], uniform(0.69, 1.17))
			curve = sample(np.column_stack((line, widths)), 2 if row >= 2 else 1, False)
			blade(body, curve[:, :3], curve[:, 3], normal + [0, 0.72, 0], tone, MOSS)
			if row == 3:
				for offset in (-0.083, 0.058):
					root = line[0] + across * offset
					tip = line[2] + across * uniform(-0.18, 0.17) + [0, 0.127, 0]
					tuft = [root, line[1] + across * offset + [0, 0.106, 0], tip, tip + normal * 0.204 - [0, uniform(0.15, 0.37), 0]]
					blade(body, tuft, [0.044, 0.126, 0.108, 0.001], normal + [0, 1.22, 0], tint(tone, uniform(0.84, 1.31)), MOSS)
			if row >= 2:
				for offset in (-1, 1):
					start = line[2] + across * 0.068 * offset
					tip = line[4] + across * uniform(0.04, 0.23) * offset + normal * 0.123
					spine = [start, line[3] + normal * 0.046 + across * 0.089 * offset, tip, tip + [0, -uniform(0.13, 0.46), 0]]
					blade(body, spine, [0.03, 0.093, 0.065, 0.001], normal, tint(tone, uniform(0.84, 1.33)), MOSS)
				if sin(3 * angle + row * 0.42) > 0.68 and front < 0.69:
					frond(
						body,
						line[2],
						normal * 0.87 + [0, uniform(-0.47, 0.97), 0],
						unit(normal + [0, 0.52, 0]),
						uniform(0.36, 0.67),
						("89913c", "a88f32", "b4622b"),
					)
				elif row == 3 and front < 0.65:
					frond(body, line[3], across * uniform(-0.96, 0.92) + normal * 0.37 + [0, -1, 0], normal, uniform(0.37, 0.76), ("abb84a", "667b35", "8b9939"))
