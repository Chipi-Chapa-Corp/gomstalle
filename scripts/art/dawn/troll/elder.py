from math import tau
from random import uniform

import numpy as np
from mantle import antler_growth
from palette import BARK, BONE, BRONZE, EYE, FUR, METAL, SKIN
from sculpt import Joint, path_axes, rgb, rounded, sample, tint


def grain(joint, color, points, radii, normal, depth, mark=FUR, faces=8):
	curve = sample(np.column_stack((points, radii)), 2 if mark == FUR else 3, False)
	center = curve[:, :3]
	across, outward = path_axes(center, False, normal)
	fall = np.linspace(0, 1, len(center))[:, None]
	angle = np.arange(faces) * tau / faces + uniform(-0.4, 0.4) + fall * uniform(-0.8, 0.8)
	ridge = np.cos(4 * angle + 0.6 * np.sin(fall * 5)) + 0.45 * np.sin(3 * angle - fall)
	width = curve[:, 3:4].clip(0.001) * (1 + 0.106 * ridge)
	offset = across[:, None] * np.cos(angle)[:, :, None] + outward[:, None] * (depth * np.sin(angle))[:, :, None]
	vertices = center[:, None] + offset * width[:, :, None]
	joint.strips(vertices, color, mark, shade=(0.76 + 0.38 * fall) * (1 + 0.15 * ridge))


def skull(head):
	def sculpt(points, angle):
		across, height, forward = points.transpose(2, 0, 1)
		front = np.clip(np.sin(angle) * 2.4, 0, 1)
		across += 0.025 * np.sin(7 * height) * front
		distance = np.abs(across)
		level = height - 0.024 * across

		def fold(center, altitude, width, length):
			return front * np.exp(-(((distance - center) / width) ** 2) - ((level - altitude) / length) ** 2)

		socket = fold(0.316, 0.122 + 0.21 * (distance - 0.3), 0.183, 0.109)
		cheek = fold(0.42, -0.035 + 0.24 * (distance - 0.35), 0.184, 0.125)
		bridge = fold(0, 0.035, 0.125, 0.286)
		tip = fold(0, -0.141, 0.151, 0.126)
		nostril = fold(0.142, -0.203, 0.041, 0.027)
		sneer = fold(0.23 - 0.58 * (level + 0.14), -0.22, 0.027, 0.134)
		wrinkle = np.zeros_like(height)
		frown = 0.058 + 0.31 * (level - 0.27) + 0.009 * np.sin(19 * height + 3 * across)
		wrinkle += fold(frown, 0.357, 0.023, 0.133)
		forward += 0.048 * fold(frown + 0.052, 0.341, 0.049, 0.119)
		for index, level_base in enumerate((0.433, 0.532, 0.608)):
			line = level_base + 0.033 * np.sin(8 * distance + 0.6 * index) + 0.009 * np.sin(24 * across + index)
			wrinkle += fold(0.135, line, 0.219, 0.016)
			forward += 0.029 * fold(0.137, line + 0.032, 0.228, 0.022)
		for index in range(2):
			line = 0.013 + 1.94 * (distance - 0.277) ** 2 - index * 0.048
			wrinkle += 0.81 * fold(0.378, line, 0.147, 0.014)
			forward += 0.035 * fold(0.37, line + 0.022, 0.16, 0.021)
		forward += 0.127 * cheek - 0.088 * socket + 0.245 * bridge + 0.263 * tip
		forward += 0.075 * fold(0.31, 0.033 + 0.19 * (distance - 0.31), 0.151, 0.044)
		forward += 0.181 * fold(0.154, -0.154, 0.071, 0.073) - 0.118 * nostril
		forward -= 0.056 * sneer + 0.038 * wrinkle + 0.04 * fold(0, 0.38, 0.045, 0.14)
		height -= 0.053 * tip + 0.044 * fold(0.45, -0.32, 0.14, 0.085)
		return socket + 0.48 * sneer + 1.45 * nostril + 0.65 * wrinkle, tip + 0.6 * bridge + 0.41 * cheek

	sections = [
		(-0.42, 0.004, 0.004, 0.16),
		(-0.354, 0.49, 0.54, 0.134),
		(-0.302, 0.601, 0.676, 0.079),
		(-0.244, 0.651, 0.691, 0.044),
		(-0.184, 0.676, 0.674, 0.01),
		(-0.119, 0.711, 0.645, -0.004),
		(-0.016, 0.742, 0.629, -0.008),
		(0.117, 0.707, 0.619, -0.013),
		(0.246, 0.717, 0.647, -0.018),
		(0.378, 0.709, 0.682, -0.028),
		(0.512, 0.648, 0.648, -0.045),
		(0.656, 0.523, 0.533, -0.076),
		(0.767, 0.317, 0.336, -0.104),
		(0.813, 0.004, 0.004, -0.127),
	]
	angle = tau * np.r_[np.arange(56) / 112, 0.5 + np.arange(16) / 32]
	height, width, depth, center = sample(sections, 8, False).T[:, :, None]
	points = np.stack([width * rounded(np.cos(angle), 0.87), np.broadcast_to(height, (len(height), len(angle))), center + depth * rounded(np.sin(angle), 0.87)], axis=2)
	dark, flush = sculpt(points, angle)
	head.strips(points, "849180", SKIN, caps=(0, -1))
	colors = head.parts[-1][2]
	colors[:, :3] += flush.reshape(-1, 1) * [0.092, -0.023, -0.035]
	colors[:, :3] *= np.maximum(0.16, 1 - 0.59 * dark.reshape(-1, 1))


def expression(head, side, tag, dark=False):
	eye = Joint("Eye" + tag, head, (side * 0.307, 0.127, 0.616))
	phase = np.arange(32) * tau / 32
	rows = []
	tones = []
	for width, height, depth, pigment in [
		(0.141, 0.06, -0.094, "251a19"),
		(0.181, 0.081, 0, "29211c"),
		(0.169, 0.069, 0.027, "421c16"),
		(0.132, 0.062, 0.043, "b03713"),
		(0.091, 0.061, 0.054, "ff791a"),
		(0.035, 0.056, 0.065, "ffcc54"),
		(0.023, 0.051, 0.068, "160f10"),
		(0.001, 0.001, 0.071, "110c0e"),
	]:
		across = width * np.cos(phase) - 0.015 * side
		level = height * 0.72 * np.sin(phase) * (1 - 0.36 * np.cos(phase) ** 2) + 0.32 * side * across
		rows.append(np.stack((across, level, depth - side * 0.32 * across), axis=1))
		tones.append(rgb(pigment) * (0.92 - 0.26 * np.sin(phase[:, None])))
	eye.strips(np.array(rows), "ffffff", EYE, reverse=True, caps=(-1,))
	eye.parts[-1][2][:, :3] = np.vstack(tones)
	rim = np.array([(0.134, 0.12, 0.608), (0.196, 0.044, 0.647), (0.321, 0.032, 0.638), (0.466, 0.096, 0.547), (0.553, 0.174, 0.44)])
	grain(head, "7a7963", rim * [side, 1, 1], [0.009, 0.033, 0.039, 0.032, 0.004], (0, 0, 1), 0.91, SKIN)
	brow = Joint("Brow" + tag, head, (side * 0.297, 0.26, 0.545))
	arch = np.array([(-0.27, 0.054, 0.022), (-0.185, -0.011, 0.143), (-0.061, 0.025, 0.154), (0.148, 0.093, 0.074), (0.311, 0.128, -0.042), (0.397, 0.194, -0.185)])
	arch[:, 0] *= side
	arch[:, 1] += np.array([-0.006, -0.029, -0.021, 0.013, 0.036, 0.042]) + side * 0.003
	grain(brow, "453945" if dark else "778370", arch, [0.041, 0.087, 0.108, 0.116, 0.091, 0.005], (0, 0, 1), 0.89, SKIN, 16)
	for strand in range(12):
		rise = strand * 0.012
		flow = arch.copy()
		flow[:, 1] += np.array([0, 0.51, 0.9, 1.2, 1.5, 1.1]) * rise - 0.062
		flow[:, 2] += [0, 0.067, 0.121, 0.123, 0.103, 0.184]
		flow[1:4, 0] += side * uniform(-0.061, 0.053)
		flow[2:, 1] += np.array([0.022, 0.031, 0.121, 0.195]) * uniform(-0.15, 1.04)
		flow[3:, 0] += side * uniform(-0.123, 0.044)
		flow[2:, 2] += uniform(-0.015, 0.036)
		grain(brow, tint("34303c" if dark else "9ea192", uniform(0.58, 1.17)), flow, [0.009, 0.028, 0.037, 0.029, 0.015, 0.001], (0, 0, 1), 0.69)
		if strand % 3 == 0:
			feather = flow[1:] + np.array([(0, 0, 0), (0, 0.008, 0.021), (-side * 0.035, 0.036, 0.034), (-side * 0.087, 0.056, 0.04), (-side * 0.117, 0.097, 0.066)])
			grain(brow, "574956" if dark else "cec9ad", feather, [0.012, 0.019, 0.014, 0.009, 0.001], (0, 0, 1), 0.74)
	ear = Joint("Ear" + tag, head, (side * 0.589, 0.087, 0.24))
	contour = sample(
		[
			(-0.116, 0.087),
			(0.083, 0.168),
			(0.34, 0.207),
			(0.746, 0.36 + side * 0.092),
			(0.62, 0.198),
			(0.417, 0.004),
			(0.301, -0.12),
			(0.159, -0.204),
			(0.037, -0.148),
		],
		4,
		True,
	)
	rings = []
	for reach, depth in [(0.01, -0.149), (0.69, -0.087), (1, 0.038), (0.94, 0.1), (0.81, 0.117), (0.67, 0.064), (0.42, 0.012), (0.01, 0.023)]:
		across, height = ((contour - [0.206, 0.028]) * reach + [0.206, 0.028]).T
		rings.append(np.stack([across * side, height, depth - across * 0.27 + height * 0.18 + 0.04 * np.sin(12 * across + side)], axis=1))
	ear.strips(np.array(rings), "7d8974", SKIN, reverse=side < 0, caps=(0, -1))
	ear.parts[-1][2].reshape(len(rings), -1, 4)[4:, :, :3] = np.array([rgb(tone) for tone in ("a99d79", "af7858", "885545", "553b34")])[:, None]
	if side > 0:
		hoop = [
			(0.131, -0.153, 0.024),
			(0.196, -0.176, 0.119),
			(0.258, -0.304, 0.102),
			(0.211, -0.422, 0.057),
			(0.126, -0.459, 0.013),
			(0.076, -0.358, -0.049),
			(0.091, -0.235, -0.056),
		]
		ear.path(BRONZE, hoop, [0.019, 0.026, 0.022, 0.029, 0.034, 0.026, 0.018], 7, 3, METAL, True)


def chin(head):
	jaw = Joint("Jaw", head, (0, -0.282, 0.199))
	jaw.form(
		"6c7761",
		[
			(-0.513, 0.08, 0.09, 0.206),
			(-0.402, 0.45, 0.356, 0.19),
			(-0.25, 0.592, 0.383, 0.228),
			(-0.139, 0.571, 0.411, 0.211),
			(-0.083, 0.485, 0.394, 0.196),
			(-0.06, 0.38, 0.262, 0.173),
		],
		32,
		3,
		SKIN,
		shape=0.74,
	)
	seam = [(-0.54, -0.141, 0.31), (-0.39, -0.089, 0.523), (-0.154, -0.063, 0.598), (0.086, -0.053, 0.614), (0.312, -0.082, 0.56), (0.489, -0.147, 0.421)]
	jaw.path("3c2123", np.array(seam) + [0, 0.04, -0.052], [0.024, 0.055, 0.062, 0.07, 0.053, 0.021], 12, 3, SKIN)
	grain(jaw, "977561", seam, [0.024, 0.047, 0.059, 0.063, 0.054, 0.02], (0, 0, 1), 0.89, SKIN)
	for side in (-1, 1):
		tooth = [
			(0.371 * side, -0.176, 0.472),
			(0.426 * side, -0.108, 0.553),
			(0.508 * side, 0.007, 0.633),
			(0.553 * side, 0.156, 0.651),
			(0.524 * side, 0.259 + side * 0.051, 0.619),
			(0.472 * side, 0.317 + side * 0.064, 0.581),
		]
		grain(jaw, "d7bd89", tooth, [0.077, 0.104, 0.092, 0.062, 0.036, 0.004], (0, 0, 1), 0.86, BONE, 16)
		for strand in range(7):
			shift = strand * 0.023
			points = [
				(0.54, 0.159, 0.163),
				(0.621, 0.047, 0.204 + shift),
				(0.663, -0.187, 0.243 + shift),
				(0.617 + shift, -0.376, 0.267 + shift),
				(0.59 + shift, uniform(-0.698, -0.426), 0.196 + shift),
			]
			grain(jaw, tint("858e83", uniform(0.65, 1.15)), np.array(points) * [side, 1, 1], [0.043, 0.081, 0.094, 0.06, 0.002], (side, 0, 0.42), 0.67)
		for strand in range(8):
			shift = strand * 0.013
			points = [
				(0.045 + shift, -0.23, 0.72),
				(0.152 + shift, -0.253, 0.816),
				(0.236 + shift, -0.314, 0.839),
				(0.248 + shift, -0.41, 0.851),
				(0.261 + shift, -0.522, 0.873),
				(0.341 + shift, uniform(-0.74, -0.59), 0.812),
			]
			grain(head, tint("939a89", uniform(0.69, 1.22)), np.array(points) * [side, 1, 1], [0.014, 0.041, 0.046, 0.037, 0.022, 0.001], (0, 0, 1), 0.81)
	braid = Joint("Braid", jaw, (0, -0.531, 0.511))
	for row, count in enumerate((16, 15, 15)):
		for lane in range(count):
			sweep = (lane + uniform(-0.28, 0.28)) * 2 / (count - 1) - 1
			bend = uniform(-0.092, 0.092)
			length = uniform(0.87, 1.16) - 0.49 * abs(sweep) ** 1.6 - 0.126 * row
			depth = 0.023 + row * 0.072 - sweep**2 * 0.229
			start = 0.365 + uniform(-0.041, 0.041)
			points = [
				(0.39 * sweep, start, depth - 0.183),
				(0.489 * sweep + bend, 0.22 + uniform(-0.052, 0.047), depth - 0.034),
				(0.59 * sweep + bend, 0.311 - 0.31 * length, depth + 0.078),
				(0.503 * sweep + bend, 0.31 - 0.62 * length, depth + 0.103),
				(0.401 * sweep - bend, 0.31 - 0.81 * length, depth + 0.034),
				(0.316 * sweep + bend, 0.31 - length, depth + uniform(-0.138, 0.068)),
			]
			color = tint(("4a5655", "78837b", "a4ad9c")[row], uniform(0.71, 1.17))
			grain(braid, color, points, [0.038, 0.069, 0.078, 0.059, 0.041, 0.001], (sweep * 0.47, 0, 1), 0.63)
	for lock in range(17):
		sweep = (lock - 8) * 0.052
		depth = 0.596 - 0.76 * sweep**2
		bend = uniform(-0.051, 0.05)
		points = [
			(sweep, -0.13, depth - 0.031),
			(sweep + bend, -0.207, depth + 0.049),
			(sweep + bend, -0.359, depth + 0.141),
			(sweep * 0.93, -0.53, depth + 0.207),
			(sweep * 0.89 + bend, uniform(-0.912, -0.68), depth + 0.189),
		]
		grain(jaw, tint("919b91", uniform(0.61, 1.17)), points, [0.015, 0.034, 0.047, 0.033, 0.001], (0, 0, 1), 0.74)
		jaw.parts[-1][2][:24, :3] *= np.linspace(0.44, 1, 24)[:, None]
	return braid


def plait(braid):
	progress = np.linspace(0, 1, 16)
	center = np.stack([-0.268 + 0.067 * progress, 0.137 - 0.736 * progress, 0.136 + 0.143 * np.sin(2.7 * progress)], axis=1)
	for strand, color in enumerate(("80857a", "b8b59f", "646f69")):
		angle = tau * (progress * 1.65 + strand / 3)
		line = center + np.stack([0.053 * np.cos(angle), 0.008 * np.sin(angle), 0.035 * np.sin(2 * angle)], axis=1)
		braid.path(color, line, 0.045 - 0.017 * progress, 7, 1, FUR)
	knot = center[-1]
	braid.path(
		BRONZE,
		knot + np.array([(0, 0.102, 0.025), (0, 0.081, 0.022), (0, 0.053, 0.016), (0, 0.021, 0.006), (0, -0.006, 0)]),
		[0.078, 0.098, 0.082, 0.093, 0.066],
		11,
		2,
		METAL,
	)
	for index in range(7):
		bend = (index - 3) * 0.023
		tail = knot + np.array([(0, 0.029, 0), (bend * 0.52, -0.062, 0.012), (bend, -0.136, 0.028), (bend + 0.032, uniform(-0.287, -0.171), -0.024)])
		grain(braid, tint("b2b5a3", uniform(0.7, 1.08)), tail, [0.013, 0.034, 0.029, 0.001], (0, 0, 1), 0.77)


def crown(head):
	for side in (-1, 1):
		beam = np.array(
			[
				(0.36, 0.427, 0.182),
				(0.547, 0.673, 0.279),
				(0.824, 0.81, 0.311),
				(1.099, 1.066, 0.247),
				(1.194, 1.409, 0.129),
				(1.12, 1.674, -0.015),
				(1.198, 1.974, -0.063),
			]
		)
		beam[:, 0] *= side
		beam[2:] += np.linspace(0, 1, 5)[:, None] * [-0.109, 0.117 * side, -0.141 * side]
		grain(head, "73503b", beam, [0.208, 0.185, 0.152, 0.127, 0.092, 0.051, 0.004], (0, 0, 1), 0.89, BARK, 16)
		for index, offsets, width in [
			(2, [(0.025, 0.193, 0.15), (-0.124, 0.364, 0.241), (-0.207, 0.549, 0.182)], 0.084),
			(3, [(0.227, 0.116, 0.04), (0.417, 0.322, -0.01), (0.57, 0.571, -0.143)], 0.084),
			(4, [(-0.209, 0.124, -0.049), (-0.466, 0.354, -0.169), (-0.506, 0.601, -0.196)], 0.071),
		]:
			span = np.array(offsets) * [side, uniform(0.68, 1.13), uniform(0.55, 1.21)]
			grain(head, "896345", beam[index] + np.vstack(([0, 0, 0], span)), [width, 0.64 * width, 0.37 * width, 0.003], (0, 0, 1), 0.87, BARK)
		antler_growth(head, beam, side)


def elder_head(body):
	head = Joint("Head", body, (0, 1.969, 1.136))
	skull(head)
	for side, tag in ((-1, "West"), (1, "East")):
		expression(head, side, tag)
	plait(chin(head))
	crown(head)
