from math import cos, sin
from random import uniform

import numpy as np
from palette import (
    BEARD,
    BOG,
    BONE,
    BRONZE,
    CRAG,
    EYE,
    FANG,
    FUR,
    METAL,
    MOSS,
    SHADE,
    SKIN,
    SKIN_TONE,
    TARNISH,
)
from sculpt import Joint, rgb, sample, tint


def tuft(joint, color, points, widths, normal=(0, 0, 1), aspect=0.52, mark=FUR):
    joint.path(color, points, widths, 7, 2, mark, up=normal, aspect=aspect, shape=0.68)
    colors = joint.parts[-1][2].reshape((-1, 7, 4))
    colors[:, :, :3] *= np.array([0.88, 1.08, 1.21, 0.86, 0.75, 0.73, 0.84])[None, :, None]
    colors[:, :, :3] *= np.linspace(0.724, 1.039, len(colors))[:, None, None]
    return colors


def face(head, kind):
    head.form(
        SHADE,
        [
            (-0.405, 0.303, 0.334),
            (-0.303, 0.529, 0.479, 0.03),
            (-0.132, 0.651, 0.549, 0.021),
            (0.045, 0.639, 0.533),
            (0.107, 0.654, 0.51),
            (0.374, 0.696, 0.584),
            (0.537, 0.562, 0.508, -0.01),
            (0.661, 0.367, 0.387, -0.06),
            (0.712, 0, 0, -0.074),
        ],
        18,
        2,
        SKIN,
        shape=0.692,
    )
    head.form(
        "565b4a",
        [(-0.36, 0.33, 0.13, 0.433), (-0.314, 0.486, 0.19, 0.468), (-0.234, 0.514, 0.226, 0.491), (-0.133, 0.409, 0.214, 0.501), (-0.008, 0.196, 0.134, 0.491)],
        16,
        2,
        SKIN,
        shape=0.628,
    )
    head.path(
        "201a1b",
        [
            (-0.511, -0.395, 0.528),
            (-0.437, -0.341, 0.603),
            (-0.261, -0.302, 0.678),
            (-0.104, -0.282, 0.71),
            (0.113, -0.275, 0.708),
            (0.277, -0.298, 0.678),
            (0.443, -0.33, 0.617),
            (0.521, -0.407, 0.52),
        ],
        [0.013, 0.051, 0.056, 0.069, 0.07, 0.07, 0.07, 0.003],
        9,
        2,
        aspect=0.861,
        shape=0.714,
    )
    head.form("28201d", [(-0.518, 0.381, 0.097, 0.503), (-0.441, 0.531, 0.119, 0.486), (-0.292, 0.473, 0.123, 0.493), (-0.211, 0.305, 0.114, 0.506)], 15, 2, shape=0.689)
    head.form(
        "876456",
        [
            (-0.249, 0.025, 0.02, 0.992, 0.021),
            (-0.224, 0.106, 0.08, 0.966, 0.022),
            (-0.165, 0.137, 0.132, 0.934, 0.023),
            (-0.061, 0.132, 0.156, 0.892, 0.016),
            (0.064, 0.123, 0.157, 0.737),
            (0.137, 0.103, 0.155, 0.663, -0.013),
            (0.272, 0.111, 0.111, 0.567, -0.016),
            (0.335, 0.091, 0.109, 0.539),
        ],
        13,
        2,
        SKIN,
        shape=0.613,
    )
    nose_colors = head.parts[-1][2].reshape((-1, 13, 4))
    nose_colors[:, :, :3] *= np.linspace(1.031, 0.754, len(nose_colors))[:, None, None]
    nose_colors[:, 2:5, :3] *= 1.116
    head.path("a8846d", [(-0.054, 0.169, 0.784), (-0.027, 0.058, 0.888), (0.022, -0.079, 1.036), (0.073, -0.123, 1.037)], [0.002, 0.02, 0.02, 0.001], 6, 2, SKIN, aspect=0.447)
    for level in range(2 if kind == CRAG else 3):
        scale = 1 - level * 0.181
        line = [(offset * scale, 0.437 + 0.057 * level + 0.037 * abs(offset), 0.581 - 0.29 * offset**2 - 0.016 * level) for offset in (-0.43, -0.23, -0.047, 0.094, 0.267, 0.43)]
        head.path("3c443c", line, [0.002, 0.016, 0.018, 0.019, 0.016, 0.001], 6, 2, SKIN, aspect=0.627)
    for offset in (-0.069, 0.059):
        head.path(
            "758069",
            [(offset, 0.227, 0.656), (offset * 1.35, 0.351, 0.641), (offset * 0.77, 0.449, 0.579), (offset * 2.35, 0.534, 0.52)],
            [0.051, 0.042, 0.023, 0.002],
            7,
            2,
            SKIN,
        )


def barbels(jaw):
    braid = Joint("Braid", jaw, (-0.23, -0.753, 0.504))
    for side in (-1, 1):
        jaw.path(SKIN_TONE, [(side * 0.48, -0.12, 0.42), (side * 0.6, -0.3, 0.46), (side * 0.62, -0.6, 0.4), (side * 0.55, -0.85, 0.42)], [0.045, 0.035, 0.022, 0.004], 7, 2, SKIN)
    braid.path("3f4a2c", [(0.0, 0.5, -0.05), (0.03, 0.2, 0.0), (-0.02, -0.1, 0.02), (0.02, -0.35, 0.0)], [0.05, 0.04, 0.03, 0.004], 7, 2, MOSS)
    braid.oval("d8cfb6", (0.01, -0.02, 0.04), (0.08, 0.06, 0.04), 9, 5, mark=BONE)
    return jaw


def beard(head, kind):
    jaw = Joint("Jaw", head, (0, -0.282, 0.199))
    jaw.form(
        SKIN_TONE,
        [
            (-0.43, 0.247, 0.257, 0.231),
            (-0.347, 0.479, 0.343, 0.193),
            (-0.222, 0.589, 0.36, 0.19),
            (-0.143, 0.587, 0.383, 0.186),
            (-0.078, 0.509, 0.408, 0.181),
            (-0.037, 0.394, 0.364, 0.152),
        ],
        16,
        2,
        SKIN,
        shape=0.621,
    )
    jaw.path(
        "836954",
        [
            (-0.53, -0.147, 0.321),
            (-0.436, -0.134, 0.461),
            (-0.28, -0.091, 0.548),
            (-0.101, -0.071, 0.573),
            (0.09, -0.064, 0.568),
            (0.251, -0.081, 0.538),
            (0.428, -0.114, 0.443),
            (0.532, -0.151, 0.324),
        ],
        [0.013, 0.045, 0.055, 0.061, 0.061, 0.062, 0.047, 0.003],
        10,
        2,
        SKIN,
        aspect=0.879,
        shape=0.665,
    )
    if kind == BOG:
        return barbels(jaw)
    fall = 0.45
    throat = [(-0.203, 0.231, 0.163, 0.257), (-0.064, 0.434, 0.221, 0.264), (0.024, 0.397, 0.118, 0.174), (0.125, 0.358, 0.097, 0.083), (0.258, 0.23, 0.071, 0.022)]
    jaw.form("3f2328", throat, 28, 3, SKIN, shape=0.72, caps=(0, -1))
    jaw.path(
        "89484a", [(0, -0.101, 0.146), (0, -0.047, 0.275), (0.019, -0.063, 0.409), (0.012, -0.102, 0.504)], [0.101, 0.242, 0.21, 0.091], 20, 3, SKIN, up=(0, 1, 0), aspect=0.22
    )
    jaw.form(
        BEARD,
        [
            (-0.219 + (height + 0.219) * fall, width, depth, forward)
            for height, width, depth, forward in (
                (-0.93, 0.105, 0.162, 0.371),
                (-0.827, 0.324, 0.212, 0.323),
                (-0.57, 0.553, 0.286, 0.259),
                (-0.341, 0.646, 0.328, 0.169),
                (-0.219, 0.549, 0.335, 0.12),
            )
        ],
        16,
        2,
        FUR,
        shape=0.661,
    )
    for row in range(3):
        for index in range(-5, 6):
            ratio = index * 0.2
            spread = abs(ratio)
            shade = tint(("2c2d31", "34393a", "434741")[row], uniform(0.76, 1.148))
            offset = (index + 0.41 * (row % 2)) * 0.105
            root = -0.379 + row * 0.076
            edge = root + (-1.05 + spread * 0.286 + row * 0.141 + uniform(-0.141, 0.053) - root) * fall
            forward = 0.528 - spread**2 * 0.196 + 0.028 * row
            tip_x = offset * (0.614 + row * 0.18) + 0.069 * sin(index + row * 2)
            points = [
                (offset * 0.96, root, forward - 0.088),
                (offset * 1.127 - 0.008, root - 0.143, forward),
                (offset * 0.985 - 0.023, root * 0.33 + edge * 0.67, forward + 0.065),
                (tip_x, edge, forward + 0.07 + uniform(-0.023, 0.069)),
            ]
            tuft(jaw, shade, points, [0.043, 0.114, 0.087, 0.001])
    braid = Joint("Braid", jaw, (-0.23, -0.379 - 0.374 * fall, 0.504))
    for signum in (-1, 1):
        braid.path(
            "363532", [(signum * 0.048 * cos(level * 2.14), 0.059 - 0.051 * level, 0.032 * signum * sin(level * 2.09)) for level in range(10)], [0.068] * 9 + [0.007], 7, 2, FUR
        )
    braid.form(TARNISH, [(-0.273, 0.086, 0.084), (-0.264, 0.109, 0.107), (-0.156, 0.116, 0.111), (-0.131, 0.094, 0.097)], 9, 1, METAL)
    for height, width in ((-0.246, 0.107), (-0.175, 0.113)):
        braid.hoop(BRONZE, (0, height, 0), (width, width - 0.002), 0.013, METAL, count=10, faces=6)
    for offset in (-0.06, 0.023, 0.056):
        tuft(
            braid,
            BEARD,
            [(offset * 0.51, -0.224, 0.012), (offset, -0.353, 0.016), (offset * 1.681, -0.43, 0.055), (offset * 1.364, -0.492 + offset, 0.089)],
            [0.034, 0.063, 0.042, 0.001],
        )
    return jaw


def slit(head, side, tag):
    eye = Joint("Eye" + tag, head, (side * 0.307, 0.127, 0.616))
    angle = np.arange(36) * np.pi / 18
    c, s = np.cos(angle), np.sin(angle)
    rings = []
    colors = []
    for width, height, z, tone in [
        (0.201, 0.133, -0.162, "382727"),
        (0.207, 0.109, -0.033, "1e171b"),
        (0.162, 0.078, 0.019, "201b19"),
        (0.106, 0.068, 0.042, "5e3616"),
        (0.088, 0.062, 0.051, "d88b31"),
        (0.067, 0.059, 0.059, "ffc554"),
        (0.018, 0.042, 0.067, "ffd86c"),
        (0.012, 0.039, 0.068, "281a16"),
        (0.002, 0.004, 0.071, "171011"),
    ]:
        x = width * c - side * 0.009
        y = height * s * (1 - 0.29 * c**2) + x * (0.21 * side + 0.019)
        rings.append(np.column_stack((x, y, z - side * x * 0.18 - x**2 * 0.48)))
        colors.append(rgb(tone) * (1 - 0.19 * s[:, None]))
    eye.strips(np.array(rings), "ffffff", EYE, reverse=True, caps=(0, -1))
    pigments = eye.parts[0][2].reshape(-1, len(angle), 4)
    pigments[:, :, :3] = colors


def side_features(head, jaw, side, tag, kind):
    def mirror(points):
        return [(side * offset, level, forward) for offset, level, forward in points]

    head.path(
        "765c50", mirror([(0.064, -0.033, 0.782), (0.157, -0.072, 0.79), (0.202, -0.116, 0.805), (0.117, -0.147, 0.865)]), [0.062, 0.081, 0.069, 0.019], 9, 2, SKIN, shape=0.656
    )
    head.path("332723", mirror([(0.092, -0.145, 0.842), (0.139, -0.129, 0.842), (0.182, -0.132, 0.841), (0.197, -0.154, 0.821)]), [0.01, 0.026, 0.031, 0.003], 7, 2)
    head.path("302f2b", mirror([(0.173, -0.088, 0.692), (0.252, -0.155, 0.692), (0.413, -0.231, 0.627), (0.497, -0.326, 0.538)]), [0.015, 0.026, 0.033, 0.004], 6, 2, SKIN)
    for index in range(3):
        offset = 0.044 * index
        head.path(
            tint(SKIN_TONE, 1 - 0.084 * index),
            mirror(
                [
                    (0.156 + offset, -0.083, 0.69),
                    (0.243 + offset, -0.154, 0.69 - offset * 0.27),
                    (0.413 + offset, -0.202, 0.611 - offset * 0.43),
                    (0.527 + offset, -0.341, 0.484 - offset * 0.61),
                ]
            ),
            [0.01, 0.049, 0.043, 0.004],
            7,
            2,
            SKIN,
            aspect=0.731,
            shape=0.659,
        )
    head.path(
        "69745f",
        mirror([(0.181, 0.032, 0.563), (0.314, -0.011, 0.587), (0.485, 0.014, 0.493), (0.647, 0.069, 0.32), (0.705, 0.103, 0.01)]),
        [0.024, 0.084, 0.144, 0.123, 0.039],
        9,
        2,
        SKIN,
        aspect=1.112,
        shape=0.566,
    )
    head.path(
        "87906e",
        mirror([(0.235, 0.012, 0.659), (0.347, -0.016, 0.674), (0.502, 0.036, 0.629), (0.602, 0.062, 0.503)]),
        [0.008, 0.031, 0.056, 0.001],
        7,
        2,
        SKIN,
        aspect=0.586,
        shape=0.62,
    )
    head.path("363c36", mirror([(0.181, 0.023, 0.641), (0.299, 0.013, 0.663), (0.422, 0.023, 0.651), (0.593, 0.131, 0.486)]), [0.011, 0.019, 0.027, 0.001], 6, 2, SKIN)
    if kind == CRAG:
        slit(head, side, tag)
    else:
        head.oval("211f20", (side * 0.299, 0.138, 0.545), (0.21, 0.149, 0.106), 16, 8, side * 0.228, yaw=side * 0.205, shape=0.744)
        eye = Joint("Eye" + tag, head, (side * 0.307, 0.127, 0.616))
        eye.oval("ad7934", (0, 0, 0.006), (0.111, 0.071, 0.047), 14, 8, side * 0.235, yaw=side * 0.181, shape=0.724)
        eye.oval("ffc45e", (-side * 0.005, -0.004, 0.029), (0.084, 0.052, 0.041), 14, 8, side * 0.236, mark=EYE, yaw=side * 0.18)
        eye.oval("32201a", (-side * 0.014, -0.011, 0.067), (0.012, 0.036, 0.009), 8, 5)
        eye.oval("ffdfa4", (-side * 0.027, 0.001, 0.074), (0.013, 0.013, 0.007), 8, 5, mark=EYE)
    head.path("292928", mirror([(0.177, 0.083, 0.629), (0.262, 0.062, 0.661), (0.373, 0.092, 0.657), (0.467, 0.147, 0.634)]), [0.017, 0.026, 0.023, 0.003], 8, 2, SKIN)
    brow = Joint("Brow" + tag, head, (side * 0.297, 0.255, 0.545))
    brow.path(
        "484e42",
        mirror([(-0.267, -0.013, 0.026), (-0.177, 0.018, 0.121), (-0.017, 0.067, 0.11), (0.174, 0.132, 0.049), (0.301, 0.149, -0.096), (0.371, 0.161, -0.173)]),
        [0.027, 0.131, 0.139, 0.142, 0.118, 0.008],
        9,
        2,
        SKIN,
        aspect=1.273,
        shape=0.474,
    )
    brow.path(
        "292d2a",
        mirror([(-0.233, -0.082, 0.086), (-0.169, -0.064, 0.124), (-0.011, -0.019, 0.129), (0.161, 0.052, 0.091), (0.32, 0.107, -0.036), (0.428, 0.199, -0.141)]),
        [0.016, 0.071, 0.084, 0.107, 0.079, 0.001],
        8,
        2,
        SKIN,
        aspect=1.219,
        shape=0.57,
    )
    for index in range(4):
        rise = index * 0.04
        tuft(
            brow,
            tint("464a3d", 0.93 + 0.069 * index),
            mirror(
                [
                    (-0.221, -0.067 + rise, 0.119),
                    (-0.147, -0.046 + rise, 0.215),
                    (0.008, 0.011 + rise, 0.236),
                    (0.151, 0.05 + rise, 0.206),
                    (0.319, 0.154 + rise, 0.114),
                    (0.393 + rise, 0.207 + rise, -0.013),
                ]
            ),
            [0.019, 0.04, 0.05, 0.058, 0.049, 0.001],
            aspect=0.649,
        )
    for strand in range(3):
        start = 0.077 * strand
        rise = (strand - 1) * 0.032 if kind == CRAG else 0
        tuft(
            brow,
            tint(BEARD, 1 + 0.13 * strand),
            mirror([(-0.128 + start, 0.012, 0.167), (0.035 + start, 0.059, 0.219), (0.163 + start, 0.111 + rise, 0.199), (0.223 + start, 0.229 + rise, 0.169 - rise)]),
            [0.016, 0.051, 0.048, 0.001],
        )
    if side == 1:
        head.path("ac8671", mirror([(0.405, 0.009, 0.666), (0.459, -0.031, 0.652), (0.484, -0.118, 0.623), (0.506, -0.154, 0.556)]), [0.006, 0.019, 0.012, 0.002], 7, 2, SKIN)
    offset = 0.013 if side < 0 else -0.009
    if kind == CRAG:
        fang = [(0.357, -0.185, 0.411), (0.399, -0.089, 0.513), (0.424, 0.014, 0.544), (0.451, 0.156, 0.561), (0.484, 0.269 + offset, 0.526), (0.564, 0.352 + offset, 0.467)]
        girth = [0.067, 0.119, 0.111, 0.076, 0.041, 0.004]
    else:
        fang = [(0.39, -0.176, 0.461), (0.417, -0.089, 0.498), (0.457, 0.017, 0.508), (0.489, 0.141, 0.477), (0.469, 0.243 + offset, 0.42), (0.425, 0.304 + offset, 0.368)]
        girth = [0.049, 0.101, 0.091, 0.061, 0.03, 0.004]
    jaw.path(
        FANG,
        mirror(fang),
        girth,
        10,
        2,
        BONE,
        shape=0.731,
    )
    tusk_colors = jaw.parts[-1][2].reshape((-1, 10, 4))
    tusk_colors[:, :, :3] *= np.linspace(0.537, 1.23, len(tusk_colors))[:, None, None]
    for index in range(2 if side < 0 else 1):
        offset = index * 0.083
        jaw.path(
            "c3a475",
            mirror([(0.318 - offset, -0.111, 0.516), (0.318 - offset, -0.049, 0.541), (0.324 - offset, 0.019, 0.546), (0.286 - offset, 0.079 - 0.032 * index, 0.518)]),
            [0.03, 0.057, 0.042, 0.002],
            7,
            2,
            BONE,
            shape=0.719,
        )
    for strand in range(6):
        depth = 0.418 - 0.086 * strand
        tuft(
            head,
            tint(BEARD, uniform(0.83, 1.59)),
            mirror(
                [
                    (0.518, 0.263, depth - 0.106),
                    (0.618, 0.102, depth),
                    (0.659, -0.183, depth + 0.02),
                    (0.637, -0.441, depth + 0.041),
                    (0.809 - 0.043 * strand, -0.686 + 0.06 * strand, depth - 0.048),
                ]
            ),
            [0.093, 0.138, 0.124, 0.091, 0.003],
        )
        tuft(
            head,
            tint(BEARD, uniform(0.86, 1.38)),
            mirror([(0.619, 0.032, depth), (0.683, -0.117, depth + 0.096), (0.714, -0.246, depth + 0.128), (0.916 - 0.023 * strand, -0.398 + 0.042 * strand, depth + 0.093)]),
            [0.034, 0.103, 0.086, 0.001],
        )
    ear = Joint("Ear" + tag, head, (side * 0.589, 0.087, 0.24))
    edge = np.array(
        mirror(
            [
                (-0.073, -0.044, 0.01),
                (0.087, -0.229, 0.077),
                (0.257, -0.157, 0.034),
                (0.359, -0.084, -0.014),
                (0.404, 0.009, -0.026),
                (0.444, -0.031, -0.04),
                (0.632, 0.125, -0.096),
                (0.894, 0.388, -0.173),
                (0.528, 0.315, -0.104),
                (0.213, 0.263, -0.017),
                (-0.031, 0.194, 0.028),
            ]
        )
    )
    edge = sample(edge, 3, True)
    middle = np.array([side * 0.255, 0.077, -0.121])
    levels = [(0.001, -0.125), (0.55, -0.112), (0.92, -0.041), (1, 0), (0.902, 0.064), (0.718, 0.069), (0.54, 0.002), (0.265, -0.001), (0.001, -0.005)]
    shell = np.array([middle + (edge - middle) * scale + [0, 0, depth] for scale, depth in levels])
    ear.strips(shell, SKIN_TONE, SKIN, reverse=side > 0)
    colors = ear.parts[-1][2].reshape((len(levels), -1, 4))
    for ring, color in enumerate(("435143", "56624d", SKIN_TONE, SKIN_TONE, "929178", "907964", "785143", "593d38", "40302b")):
        colors[ring, :, :3] = rgb(color)
    if side == 1:
        ear.hoop(BRONZE, (0.213, -0.247, 0.097), (0.093, 0.14), 0.029, METAL, plane="xy", count=16)
        if kind == CRAG:
            ear.path(TARNISH, [(0.188, -0.124, -0.053), (0.199, -0.144, 0.067), (0.213, -0.138, 0.103), (0.208, -0.131, 0.141)], [0.026, 0.03, 0.052, 0.014], 11, 3, METAL)
        else:
            ear.oval(TARNISH, (0.213, -0.129, 0.091), (0.044, 0.045, 0.045), 9, 5, mark=METAL)


def sculpt_head(body, kind):
    head = Joint("Head", body, (0, 1.969, 1.136))
    face(head, kind)
    jaw = beard(head, kind)
    for side, tag in ((-1, "West"), (1, "East")):
        side_features(head, jaw, side, tag, kind)
    return head
