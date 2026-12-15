from math import tau

import numpy as np
from elder import expression, grain, skull
from elder_garb import belt, harness, heartwood
from embreex.mesh_construction import TriangleMesh
from embreex.rtcore_scene import EmbreeScene
from outcrop import crest, lantern_tree, mantle
from palette import BONE, LEATHER, SKIN
from sculpt import Joint, rounded, sample, tint, unit


def strata(side):
    def warp(points, angle, progress):
        x, y, z = points.transpose(2, 0, 1)
        line = angle + side * (0.32 * progress - 0.11 * np.sin(y * 6))
        ridge = 0.052 * np.cos(line * 5 + y) + 0.021 * np.sin(line * 9 + 1.3)
        muscle = np.maximum(0, side * np.cos(angle)) ** 3
        lift = np.sin(progress * np.pi) * (0.66 * ridge + 0.052 * muscle)
        x += lift * np.cos(angle)
        z += lift * np.sin(angle)
        y += 0.033 * np.sin(3 * line + side) * np.sin(progress * np.pi)

    return warp


def fit_boot(shin, side):
    for vertices, _, _ in shin.parts:
        x, y, z = vertices.T
        ankle = np.clip((-y - 0.258) / 0.419, 0, 1)
        turn = side * (1.29 + 0.23 * y)
        across = x * np.cos(turn) + z * np.sin(turn)
        z[:] = z * np.cos(turn) - x * np.sin(turn)
        x[:] = across * (1.045 - 0.38 * ankle)
        y += 0.124 * ankle**2
        z *= 1 - 0.39 * ankle
        z -= (0.52 * z - 0.235 * side * x + 0.085) * np.clip((z + 0.33) / 0.45, 0, 1)


def jerkin(body):
    stations = [
        (0.13, 0.78, 0.47, 0),
        (-0.39, 1.04, 0.73, 0),
        (-0.48, 1.12, 0.82, 0),
        (-0.46, 1.15, 0.86, 0),
        (-0.31, 1.14, 0.836, 0),
        (0.09, 1.017, 0.768, 0),
        (0.296, 0.985, 0.786, 0),
        (0.51, 1.016, 0.817, 0),
        (0.863, 1.103, 0.902, 0),
        (1.238, 1.24, 0.962, -0.02),
        (1.69, 1.308, 1.034, -0.018),
        (2.03, 1.291, 0.978, -0.004),
        (2.26, 1.132, 0.885, -0.105),
        (2.423, 0.951, 0.781, -0.182),
        (2.602, 0.706, 0.583, -0.302),
        (2.738, 0.407, 0.334, -0.403),
        (2.79, 0.048, 0.069, -0.482),
    ]
    height, width, depth, center = sample(stations, 4, False).T[:, :, None]
    angle = np.arange(80) * tau / 80
    front = np.sin(angle)
    hem = np.clip((0.2 - height) * 2, 0, 1)
    line = angle + 0.061 * np.sin(angle * 3 + height) + 0.053 * height
    taper = np.clip(2 * (2.78 - height), 0, 1)
    crease = 0.037 * np.sin(9 * line + 0.46) + 0.023 * np.cos(14 * line - height * 2)
    gather = np.exp(-((height - 0.47) ** 2) * 8) * np.cos(17 * height + 4 * line + np.sin(6 * line))
    fold = (crease * (0.54 + 1.31 * hem) + 0.022 * gather) * taper
    level = height + hem * (0.155 * front + 0.076 * np.cos(5 * line) - 0.043 * np.sin(9 * line))
    vertices = np.stack(((width + fold) * rounded(np.cos(angle), 0.78), level, center + (depth + fold) * rounded(front, 0.78)), axis=2)
    compression = np.exp(-(((vertices[:, :, 0] - 0.704) / 0.214) ** 4) - ((level - 0.419) / 0.155) ** 4)
    vertices[:, :, 2] -= 0.103 * compression * np.maximum(front, 0)
    shade = 0.94 + fold * 1.9
    shade[:9] *= 0.49
    shade[9:13] *= 1.24
    body.strips(vertices, "583832", LEATHER, shade=shade, caps=(0, -1))


def sling(body):
    coat = EmbreeScene()
    vertices, triangles, _ = body.parts[0]
    TriangleMesh(coat, vertices.astype("f"), triangles.astype("i"))

    def conform(leather, section):
        points = leather.reshape(-1, 3)
        normal = unit((points - [0, 1.31, 0]) * [0.35, 0.65, 1])
        distance = coat.run((points + normal * 0.7).astype("f"), -normal.astype("f"), query="DISTANCE")
        assert np.all((distance > 0) & (distance < 1.4))
        relief = np.tile(section[:, 1], len(leather))
        points += normal * (0.73 - distance + 0.73 * relief)[:, None]
        width, depth = section.T
        under_belt = np.column_stack((0.621 + 0.78 * width, 0.322 + 0.046 * width, 0.659 - 0.44 * width + depth * 0.32))
        lip = under_belt + [0, 0.153, 0]
        turn = lip + np.column_stack((-0.013 + 0.051 * width, 0.047 + 0.096 * width, 0.074 + 0.21 * width))
        leather[:5] = np.linspace(under_belt, lip, 5)
        leather[5:9] = np.linspace(turn, leather[9], 5)[:-1]

    belt(body, tension=0.009)
    harness(body, conform)


def underbite(head):
    jaw = Joint("Jaw", head, (0, -0.282, 0.199))
    profile = [
        (-0.514, 0.114, 0.123, 0.256),
        (-0.438, 0.429, 0.321, 0.274),
        (-0.296, 0.593, 0.394, 0.289),
        (-0.172, 0.622, 0.421, 0.285),
        (-0.112, 0.532, 0.408, 0.26),
        (-0.053, 0.454, 0.344, 0.217),
        (0.061, 0.309, 0.198, 0.142),
    ]
    jaw.form("65716b", profile, 40, 4, SKIN, shape=0.63, warp=heartwood(1), caps=(0, -1))
    throat = [(-0.177, 0.36, 0.21, 0.318), (-0.064, 0.434, 0.231, 0.304), (0.014, 0.394, 0.12, 0.188), (0.097, 0.362, 0.084, 0.108), (0.24, 0.272, 0.07, 0.029)]
    jaw.form("462532", throat, 28, 3, SKIN, shape=0.72, caps=(0, -1))
    grain(
        jaw,
        "934f52",
        [(-0.021, -0.078, 0.165), (0, -0.037, 0.354), (0.021, -0.046, 0.488), (0.01, -0.091, 0.588)],
        [0.131, 0.269, 0.222, 0.098],
        (0, 1, 0),
        0.24,
        SKIN,
        20,
    )
    lip = np.array([(-0.56, -0.176, 0.39), (-0.411, -0.127, 0.614), (-0.12, -0.106, 0.705), (0.147, -0.098, 0.7), (0.392, -0.111, 0.626), (0.569, -0.17, 0.42)])
    grain(jaw, "352229", lip + [0, 0.054, -0.048], [0.018, 0.067, 0.069, 0.07, 0.061, 0.014], (0, 0, 1), 0.81, SKIN)
    grain(jaw, "886962", lip, [0.021, 0.056, 0.064, 0.061, 0.049, 0.012], (0, 0, 1), 0.83, SKIN)
    for side in (-1, 1):
        fang = np.array(
            [(0.38, -0.237, 0.478), (0.431, -0.152, 0.619), (0.492, -0.024, 0.719), (0.517, 0.101, 0.752), (0.502, 0.221, 0.745), (0.437, 0.325 + side * 0.053, 0.669)]
        )
        grain(jaw, tint("dfbd8e", 1 + side * 0.046), fang * [side, 1, 1], [0.068, 0.112, 0.119, 0.089, 0.05, 0.006], (0, 0, 1), 0.91, BONE, 18)
    braid = Joint("Braid", jaw, (0, -0.374, 0.53))
    for lane in range(-4, 5):
        x = lane * 0.084
        fall = 0.46 - 1.6 * x**2 + 0.042 * np.sin(17 * x)
        flow = [(x, 0.19, -0.11), (x, 0.024, 0.107 - x**2), (x * 0.83, -0.117, 0.14 - x**2), (x * 0.58, -0.63 * fall, 0.095), (x * 0.46 + 0.053, -fall, 0.017)]
        grain(braid, tint("3b3541", 1 + x * 0.52), flow, [0.053, 0.099, 0.091, 0.064, 0.002], (x, 0, 1), 0.74)


def crag(body, breeches):
    jerkin(body)
    sling(body)
    breeches.form(
        "392731", [(-0.335, 0.19, 0.23), (-0.234, 0.69, 0.397), (-0.081, 0.873, 0.536), (0.213, 0.846, 0.501)], 32, 3, LEATHER, warp=heartwood(-1), caps=(0, -1)
    )
    neck = [(1.453, 0.294, 0.458, 0.42), (1.654, 0.466, 0.511, 0.674), (1.935, 0.532, 0.497, 0.786), (2.247, 0.472, 0.384, 0.696), (2.421, 0.339, 0.284, 0.484)]
    body.form("758175", neck, 32, 3, SKIN, warp=strata(1), caps=(0, -1))
    head = Joint("Head", body, (0, 1.969, 1.136))
    skull(head)
    vertices, _, pigment = head.parts[0]
    x, y, z = vertices.T
    flare = np.exp(-(((y + 0.182) / 0.176) ** 2))
    x *= 1 + 0.146 * flare
    z += 0.103 * np.clip(z, 0, 1) * flare
    pigment[:, :3] *= [0.88, 0.916, 0.97]
    for side, tag in ((-1, "West"), (1, "East")):
        expression(head, side, tag, dark=True)
    underbite(head)
    crest(head)
    mantle(body)
    lantern_tree(body)
