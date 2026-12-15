import numpy as np

from garb import TORSO, TORSO_SHAPE
from palette import BRONZE, CORD, FUR, HEMP, LEATHER, METAL, SKIN
from sculpt import Joint, path_axes, sample


def heartwood(side):
	def twist(points, angle, progress):
		sweep = angle + side * (0.41 * progress + 0.09 * np.sin(7 * progress))
		swelling = np.sin(progress * np.pi) * (0.033 * np.cos(7 * sweep) + 0.016 * np.sin(11 * sweep + 0.9))
		points[:, :, 0] += swelling * np.cos(angle)
		points[:, :, 2] += swelling * np.sin(angle)
		points[:, :, 1] += 0.028 * np.sin(3 * sweep + side * progress)

	return twist


def cuff(fore, side):
	wood = fore.parts[0][0].reshape(-1, 32, 3)
	profile = sample([(-0.938, -0.037), (-0.974, 0.056), (-0.811, 0.063), (-0.611, 0.059), (-0.433, 0.054), (-0.444, -0.041)], 3, False)
	sleeve = np.empty((len(profile), 32, 3))
	for column, grain in enumerate(wood.transpose(1, 0, 2)):
		angle = column * np.pi / 16
		level = profile[:, 0] + side * 0.049 * np.cos(angle) + 0.013 * np.sin(angle * 4 + profile[:, 0] * 5)
		sleeve[:, column, 1] = level
		for axis, direction in ((0, np.cos(angle)), (2, np.sin(angle))):
			sleeve[:, column, axis] = np.interp(level, grain[:, 1], grain[:, axis]) + profile[:, 1] * direction
	fore.strips(sleeve, "4f3027", LEATHER)
	for index in (3, 12):
		line = sleeve[index]
		fore.path("855336", line, 0.029, 8, 1, LEATHER, True, (0, 1, 0), 1.37, shape=0.67)
	seam = 8 - side
	fore.path("301d1a", sleeve[3:13, seam], 0.016, 6, 1, LEATHER)
	for start in (-1, 1):
		edge = start
		fore.path("8c5638", sleeve[3:13, seam + edge], 0.022, 7, 1, LEATHER)
		lace = []
		for row in (4, 6, 8, 10, 11):
			anchor = sleeve[row, seam + edge]
			lace.extend([anchor - [0, 0, 0.019], anchor + [0, 0, 0.039]])
			if row < 11:
				lace.append(sleeve[row + 1, seam] + [0, 0, 0.072 + edge * 0.018])
			edge = -edge
		fore.path(CORD, lace, 0.016, 7, 2, HEMP, up=(1, 0, 0))


def coat(body, breeches):
	body.form(
		"737e69",
		[(1.36, 0.293, 0.328, 0.639), (1.564, 0.472, 0.476, 0.798), (1.792, 0.507, 0.522, 0.864), (2.108, 0.408, 0.394, 0.835), (2.271, 0.173, 0.162, 0.697)],
		32,
		3,
		SKIN,
		warp=heartwood(-1),
	)
	breeches.form("443639", [(-0.34, 0.001, 0.001), (-0.31, 0.27, 0.26), (-0.14, 0.82, 0.51), (0.03, 0.878, 0.558), (0.18, 0.787, 0.467)], 28, 2, FUR, shape=0.73, warp=heartwood(1))

	def pleat(points, angle, progress):
		height = points[:, :, 1]
		flap = np.clip((0.26 - height) * 1.57, 0, 1)
		wave = angle + 0.087 * np.sin(4 * angle - height) + 0.058 * height
		ridge = 0.048 * np.sin(11 * wave) + 0.023 * np.cos(17 * wave + 2.4 * height)
		fold = ridge * (0.52 + flap) + 0.034 * np.cos(14 * height + 5 * wave)
		fold *= np.clip((2.496 - height) * 5, 0, 1)
		points[:, :, 0] += fold * np.cos(angle)
		points[:, :, 2] += fold * np.sin(angle)
		height += flap * (0.117 * np.sin(angle) + 0.069 * np.cos(5 * wave) + 0.04 * np.sin(13 * angle))

	hem = [
		(0.083, 0.741, 0.429),
		(-0.28, 1.103, 0.768),
		(-0.361, 1.178, 0.85),
		(-0.337, 1.201, 0.885),
		(-0.121, 1.153, 0.83),
		(0.092, 1.036, 0.762),
		(0.242, 0.899, 0.69),
	]
	body.form("42514b", [*hem, *TORSO[2:]], 72, 3, HEMP, shape=TORSO_SHAPE, warp=pleat, caps=(-1,))
	tones = body.parts[-1][2].reshape(-1, 72, 4)
	tones[:7, :, :3] *= 0.55
	tones[7:9, :, :3] *= [1.73, 1.22, 0.79]
	body.form(
		"513127",
		[(0.113, 0.914, 0.71), (0.155, 1.017, 0.821), (0.247, 1.01, 0.797), (0.423, 1.016, 0.819), (0.469, 0.939, 0.708)],
		40,
		2,
		LEATHER,
		shape=0.78,
		warp=pleat,
	)
	belt = body.parts[-1][0].reshape(-1, 40, 3)
	for seam in (belt[2], belt[6]):
		body.path("b16e41", seam, 0.021, 6, 1, LEATHER, True, (0, 1, 0))
	strap = np.array(
		[
			(0.689, 0.222, 0.619),
			(0.621, 0.361, 0.758),
			(0.552, 0.592, 0.786),
			(0.314, 0.919, 0.903),
			(0.033, 1.217, 0.991),
			(-0.463, 1.593, 1.025),
			(-0.836, 1.905, 0.816),
			(-0.911, 2.267, 0.566),
			(-0.872, 2.379, 0.093),
			(-0.834, 2.258, -0.488),
			(-0.631, 1.94, -0.788),
			(-0.212, 1.429, -0.935),
			(0.152, 1.014, -0.878),
			(0.426, 0.627, -0.756),
			(0.527, 0.354, -0.718),
		]
	)
	center = sample(strap, 4, False)
	across, outward = path_axes(center, False, (center - [0, 1.4, 0]) * [0.35, 0.65, 1])
	section = np.array([(0.15, 0), (0.13, 0.052), (0.082, 0.067), (-0.08, 0.063), (-0.131, 0.047), (-0.15, 0), (-0.122, -0.055), (0.128, -0.052)])
	leather = center[:, None] + across[:, None] * section[:, :1] + outward[:, None] * section[:, 1:]
	body.strips(leather, "6c3925", LEATHER)
	for edge in (1, 4):
		body.path("bd8650", leather[:, edge], 0.013, 5, 1, HEMP)
	buckle = [
		(-0.211, 0.294, 0.846),
		(-0.172, 0.418, 0.849),
		(-0.011, 0.493, 0.853),
		(0.198, 0.429, 0.838),
		(0.244, 0.31, 0.829),
		(0.077, 0.149, 0.85),
		(-0.062, 0.103, 0.856),
	]
	body.path(BRONZE, buckle, [0.037, 0.042, 0.048, 0.032, 0.052, 0.041, 0.044], 8, 3, METAL, True)
	body.path("dba15a", [(-0.167, 0.393, 0.841), (-0.047, 0.321, 0.896), (0.123, 0.31, 0.895), (0.249, 0.307, 0.85)], [0.023, 0.032, 0.025, 0.008], 7, 2, METAL)
	body.path(BRONZE, [(0.533, 0.392, -0.764), (0.561, 0.332, -0.946), (0.539, 0.19, -0.898), (0.524, 0.214, -0.747)], 0.034, 9, 4, METAL, True, (1, 0, 0))
	body.path(
		"714333",
		[(0.552, 0.142, -0.602), (0.549, 0.179, -0.78), (0.536, 0.326, -0.822), (0.52, 0.512, -0.748), (0.485, 0.534, -0.616)],
		[0.079, 0.093, 0.091, 0.083, 0.064],
		9,
		2,
		LEATHER,
		aspect=0.49,
	)


def boot(shin, tag, side):
	def wrinkle(points, angle, progress):
		height = points[:, :, 1]
		fold = 0.027 * np.sin(5 * angle + 4 * progress) + 0.014 * np.cos(8 * angle - 12 * progress)
		height += 0.043 * np.cos(3 * angle + side * 4 * progress) + side * 0.034 * np.sin(angle)
		points[:, :, 0] += fold * np.cos(angle)
		points[:, :, 2] += fold * np.sin(angle)

	shin.form(
		"563a30",
		[
			(-0.627, 0.262, 0.265),
			(-0.535, 0.36, 0.337),
			(-0.482, 0.358, 0.344),
			(-0.442, 0.328, 0.322),
			(-0.332, 0.398, 0.373),
			(-0.221, 0.384, 0.364),
			(-0.089, 0.399, 0.376),
			(0.039, 0.369, 0.351),
			(0.16, 0.281, 0.278),
		],
		28,
		2,
		LEATHER,
		warp=wrinkle,
	)
	shin.form(
		"81543a", [(-0.244, 0.374, 0.362), (-0.236, 0.44, 0.42), (-0.179, 0.467, 0.442), (-0.042, 0.439, 0.41), (-0.023, 0.378, 0.36)], 28, 2, LEATHER, warp=wrinkle
	)

	def last(points, angle, progress):
		across, height, forward = points.transpose(2, 0, 1)
		across += 0.055 * side * forward**2 + 0.009 * np.sin(5 * angle + side)
		ball = np.exp(-(((forward - 0.379 - across * side * 0.133) / 0.046) ** 2))
		height -= 0.047 * ball * np.clip(4 * progress - 1, 0, 1)
		height += 0.058 * np.maximum(0, forward - 0.546) ** 2 * 12

	foot = Joint("Foot" + tag, shin, (0, -0.593, 0))
	foot.form(
		"684334",
		[
			(-0.189, 0.422, 0.59, 0.153),
			(-0.094, 0.459, 0.641, 0.152),
			(0.012, 0.436, 0.618, 0.158),
			(0.083, 0.393, 0.56, 0.143),
			(0.131, 0.329, 0.432, 0.082),
			(0.205, 0.318, 0.331, 0.009),
			(0.249, 0.241, 0.237, 0),
		],
		36,
		3,
		LEATHER,
		shape=0.687,
		warp=last,
	)
	foot.form(
		"342328",
		[
			(-0.261, 0.414, 0.599, 0.159),
			(-0.217, 0.469, 0.653, 0.151),
			(-0.151, 0.481, 0.662, 0.155),
			(-0.123, 0.469, 0.651, 0.15),
			(-0.113, 0.42, 0.572, 0.136),
		],
		36,
		1,
		LEATHER,
		shape=0.624,
		warp=last,
	)
	sole, triangles, pigment = foot.parts[-1]
	pigment.reshape(-1, 36, 4)[2:4, :, :3] *= [2.28, 2.25, 1.58]
	across, height, forward = sole.T
	instep = np.exp(-((forward + 0.018 + side * across * 0.076) / 0.142) ** 2)
	arch = instep * np.clip(1 - side * across, 0, 1.5)
	height += 0.055 * arch * np.clip((-height - 0.125) * 8, 0, 1)
	across -= 0.096 * arch * across
	pigment[:, :3] *= 1 - 0.34 * arch[:, None]
	edge = np.arange(36)
	left = edge[10:27]
	right = (18 - left) % 36
	cap = [(9, left[0], right[0]), (left[-1], 27, right[-1])]
	for index in range(len(left) - 1):
		cap.append((left[index], left[index + 1], right[index]))
		cap.append((right[index], left[index + 1], right[index + 1]))
	foot.parts[-1] = sole, np.vstack((triangles, cap)), pigment
	welt = foot.parts[0][0].reshape(-1, 36, 3)[4]
	foot.path("9b643e", welt, 0.022, 5, 1, LEATHER, True, (0, 1, 0))
	upper = foot.parts[0][0].reshape(-1, 36, 3)
	strap = upper[2:, :19]
	sections = []
	for row in strap:
		depth = 0.417 + side * row[:, 0] * 0.053
		offset = row[:, 2] - depth
		ends = np.flatnonzero(np.diff(np.signbit(offset)))
		if len(ends) < 2:
			break
		weight = offset[ends] / (offset[ends] - offset[ends + 1])
		sections.append(row[ends] + weight[:, None] * (row[ends + 1] - row[ends]))
	outside, inside = np.array(sections).transpose(1, 0, 2)
	line = np.vstack((outside, inside[::-1]))
	line[[0, -1], 0] *= 0.94
	line[:, 1] += 0.009 * np.sin(np.linspace(0, np.pi, len(line)))
	foot.path("422c26", line, 0.032, 10, 2, LEATHER, up=(0, 0, 1), aspect=2.63, shape=0.62)
