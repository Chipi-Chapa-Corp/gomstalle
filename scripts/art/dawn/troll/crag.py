import numpy as np
from crag_hide import dress, instep
from elder_garb import heartwood, shoe
from outcrop import crest, lantern_tree, mantle
from palette import CRAG, LEATHER, SKIN
from visage import sculpt_head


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


def greave(shin, tag, side):
    calf = [
        (-0.598, 0.175, 0.182),
        (-0.543, 0.253, 0.211),
        (-0.416, 0.29, 0.262),
        (-0.337, 0.331, 0.31),
        (-0.198, 0.354, 0.358),
        (-0.09, 0.389, 0.367),
        (-0.041, 0.412, 0.403),
        (-0.014, 0.396, 0.378),
        (-0.051, 0.318, 0.315),
    ]
    shin.form("4f3227", calf, 32, 3, LEATHER, shape=0.76, warp=heartwood(side), caps=(0, -1))
    x, y, z = shin.parts[0][0].T
    ankle = np.clip((-y - 0.31) / 0.29, 0, 1)
    x *= 1 - 0.28 * ankle
    y += 0.087 * ankle
    z -= (0.53 * z - 0.24 * side * x + 0.077) * np.clip((z + 0.34) / 0.45, 0, 1)
    foot = shoe(shin, tag, side)
    for points, _, colors in foot.parts:
        x, y, z = points.T
        toe = np.clip((z - 0.22) / 0.53, 0, 1)
        x *= 1 + 0.09 * toe
        y += toe * np.maximum(y + 0.117, 0) * 0.54
        z -= 0.112 * toe**2
        colors[:, :3] *= [0.83, 0.89, 0.92]
    tongue = [
        (0.057, 0.157, 0.127, 0.173),
        (0.144, 0.248, 0.175, 0.191),
        (0.229, 0.24, 0.141, 0.202),
        (0.292, 0.218, 0.139, 0.189),
        (0.356, 0.222, 0.11, 0.187),
        (0.408, 0.214, 0.085, 0.176),
        (0.429, 0.192, 0.064, 0.157),
        (0.426, 0.166, 0.043, 0.149),
    ]
    foot.form("563023", tongue, 24, 3, LEATHER, shape=0.65, warp=heartwood(-side), caps=(0, -1))
    instep(foot, side)


def crag(body, breeches):
    torso = [
        (-0.256, 0.329, 0.251),
        (-0.144, 0.732, 0.55),
        (0.036, 0.909, 0.692),
        (0.284, 0.932, 0.745),
        (0.51, 0.961, 0.779),
        (0.842, 1.066, 0.844),
        (1.275, 1.212, 0.961),
        (1.672, 1.304, 1.018),
        (2.028, 1.263, 0.975),
        (2.262, 1.128, 0.861, -0.087),
        (2.423, 0.936, 0.737, -0.162),
        (2.611, 0.649, 0.543, -0.306),
        (2.729, 0.352, 0.281, -0.416),
        (2.775, 0.071, 0.045, -0.459),
    ]
    body.form("3e302b", torso, 72, 4, LEATHER, shape=0.78, warp=strata(-1), caps=(0, -1))
    x, y, z = body.parts[0][0].T
    belly = np.exp(-((y - 0.61) / 0.481) ** 2) * np.clip((y - 0.393) / 0.196, 0, 1)
    z += 0.193 * belly * np.clip(z / 0.479, 0, 1)
    x *= 1 + 0.12 * belly
    breeches.form("483329", [(-0.355, 0.19, 0.23), (-0.234, 0.69, 0.397), (-0.081, 0.873, 0.536), (0.213, 0.846, 0.501)], 32, 3, LEATHER, warp=heartwood(-1), caps=(0, -1))
    neck = [
        (1.453, 0.294, 0.458, 0.42),
        (1.654, 0.466, 0.511, 0.674),
        (1.935, 0.532, 0.497, 0.786),
        (2.186, 0.417, 0.357, 0.749),
        (2.292, 0.203, 0.205, 0.681),
        (2.308, 0.067, 0.082, 0.642),
    ]
    body.form("758175", neck, 32, 3, SKIN, warp=strata(1), caps=(0, -1))
    crest(sculpt_head(body, CRAG))
    mantle(body)
    dress(body)
    lantern_tree(body)
