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
	breeches.form(
		"443639", [(-0.34, 0.001, 0.001), (-0.31, 0.27, 0.26), (-0.14, 0.82, 0.51), (0.03, 0.878, 0.558), (0.18, 0.787, 0.467)], 28, 2, FUR, shape=0.73, warp=heartwood(1)
	)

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
	belt(body)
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


def belt(body):
	angle = np.linspace(0.30, np.pi * 2 - 0.29, 68)
	center = np.column_stack((1.023 * np.sin(angle), 0.31 + 0.034 * np.sin(2 * angle), 0.834 * np.cos(angle)))
	center[:, 0] *= 1 + 0.128 * np.cos(angle) ** 2
	center[:, 2] *= 1 + 0.139 * np.sin(angle) ** 2
	center = np.vstack(([[0.21, 0.31, 0.878]], center, [[-0.21, 0.302, 0.869], [0.09, 0.3, 0.932], [0.34, 0.31, 0.959], [0.62, 0.322, 0.816]]))
	body.path("57352b", center, 0.038, 12, 2, LEATHER, up=(0, 1, 0), aspect=3.45, shape=0.43)


def boot(shin, tag, side):
	foot = Joint("Foot" + tag, shin, (0, -0.593, 0))
	stations = [
		(-0.443, 0.051, -0.024, -0.243),
		(-0.417, 0.204, 0.041, -0.261),
		(-0.313, 0.333, 0.146, -0.261),
		(-0.161, 0.351, 0.235, -0.261),
		(0.033, 0.334, 0.305, -0.212),
		(0.172, 0.354, 0.27, -0.248),
		(0.302, 0.406, 0.179, -0.261),
		(0.405, 0.437, 0.109, -0.261),
		(0.491, 0.439, 0.086, -0.261),
		(0.627, 0.414, 0.081, -0.252),
		(0.757, 0.319, 0.057, -0.214),
		(0.831, 0.165, 0.017, -0.176),
		(0.854, 0.032, -0.019, -0.158),
	]
	depth, width, crest, ground = sample(stations, 3, False).T
	ground = ground.clip(min=-0.261)
	offset = side * (0.048 * np.exp(-((depth - 0.05) / 0.2) ** 2) - 0.071 * depth**3)
	seat = ground + 0.107
	angle = np.arange(32) * np.pi / 16
	across = np.sign(np.cos(angle)) * np.abs(np.cos(angle)) ** 0.69
	rise = np.maximum(0, np.sin(angle)) ** 0.81
	upper = np.empty((len(depth), 32, 3))
	upper[:, :, 0] = offset[:, None] + width[:, None] * across
	upper[:, :, 1] = seat[:, None] - 0.017 + (crest - seat)[:, None] * rise
	upper[:, :, 2] = depth[:, None]
	foot.strips(upper, "724431", LEATHER, reverse=True, caps=(0, -1))
	sole = upper.copy()
	sole[:, :, 0] += 0.026 * np.sign(across) * np.abs(across) ** 0.3
	sole[:, :, 1] = ground[:, None] + 0.055 * (1 + np.sign(np.sin(angle)) * np.abs(np.sin(angle)) ** 0.29)
	foot.strips(sole, "352326", LEATHER, reverse=True, caps=(0, -1))

	height, breadth, length, gap = sample([
		(-0.694, 0.302, 0.338, 0.11), (-0.545, 0.354, 0.398, 0.166),
		(-0.37, 0.351, 0.369, 0.248), (-0.288, 0.364, 0.375, 0.24),
		(-0.109, 0.407, 0.409, 0.28), (-0.027, 0.427, 0.435, 0.32)
	], 3, False).T[:, :, None]

	def panel(color, angle, inset, lift):
		direction = np.stack((np.sin(angle), np.zeros_like(angle), np.cos(angle)), axis=2)
		surface = direction.copy()
		surface[:, :, 0] *= breadth
		surface[:, :, 2] *= length
		surface[:, :, 1] = height + lift + 0.037 * np.sin(angle * 2 + side) + 0.013 * np.cos(angle * 5 + height * 8)
		surface += direction * (0.012 * np.sin(angle * 4 + height * 24 + side) - inset)[:, :, None]
		inner = surface - direction * 0.046
		shin.strips(np.concatenate((surface, inner[:, ::-1]), axis=1), color, LEATHER, reverse=True)
		vertices, faces, colors = shin.parts[-1]
		count = angle.shape[1]
		edge = np.arange(count - 1)
		lip = np.stack((edge, edge + 1, 2 * count - 1 - edge, edge + 1, 2 * count - 2 - edge, 2 * count - 1 - edge), axis=1).reshape(-1, 3)
		shin.parts[-1] = vertices, np.vstack((faces, lip[:, ::-1], lip + len(vertices) - 2 * count)), colors
		return surface

	twist = 0.086 * side * (height + 0.72)
	quarters = panel("54352a", twist + gap + (2 * np.pi - 2 * gap) * np.linspace(0, 1, 39), 0, 0)
	tongue = np.linspace(-1, 1, 13)
	panel("885436", twist + (gap + 0.175) * tongue, 0.049, 0.049 * (1 - tongue**2))
	for seam in (0, -1):
		shin.path("946141", quarters[:, seam], 0.019, 7, 1, LEATHER, up=(1, 0, 0))
