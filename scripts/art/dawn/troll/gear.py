from math import cos, sin

import numpy as np

from palette import (
    BONE,
    BRONZE,
    CORD,
    ELDER,
    FANG,
    FIRE,
    HEMP,
    LEATHER,
    METAL,
    TARNISH,
    WORN_HIDE,
)
from sculpt import Joint, oval, sample


def belt(body):
    body.form("3c2826", [(0.12, 0.886, 0.72), (0.166, 0.979, 0.791), (0.384, 0.988, 0.794), (0.487, 0.938, 0.759), (0.518, 0.88, 0.724)], 26, 1, LEATHER)
    body.rope(CORD, oval((0, 0.365, 0), (0.97, 0.778), 30), 0.056, 17, up=(0, 1, 0), loop=True)
    body.oval(TARNISH, (-0.042, 0.319, 0.798), (0.227, 0.151, 0.061), 14, 8, mark=METAL, shape=0.376)
    body.oval("312021", (-0.042, 0.319, 0.829), (0.169, 0.108, 0.042), 14, 8, shape=0.32)
    body.path(BRONZE, [(-0.121, 0.336, 0.869), (-0.034, 0.357, 0.888), (0.109, 0.362, 0.877), (0.146, 0.331, 0.85)], [0.006, 0.022, 0.021, 0.002], 7, 2, METAL)
    for angle in (1.039, 2.875, 4.118, 5.291):
        side, forward = sin(angle), cos(angle)
        body.path(
            WORN_HIDE,
            [(side * 0.93, 0.158, forward * 0.73), (side * 1.012, 0.261, forward * 0.804), (side * 1.021, 0.405, forward * 0.814), (side * 0.909, 0.516, forward * 0.71)],
            [0.058, 0.083, 0.086, 0.051],
            9,
            2,
            LEATHER,
            up=(side, 0, forward),
            aspect=0.54,
        )
        body.oval(BRONZE, (side * 1.044, 0.258, forward * 0.83), (0.032, 0.032, 0.031), 9, 5, mark=METAL)
    for scale, tail in ((1.12, -0.047), (0.87, 0.026)):
        line = [
            (0.572, 0.393, 0.609),
            (0.435 + tail, 0.23, 0.772),
            (0.411 + tail, -0.047, 0.888),
            (0.527 + tail, 0.32 - 0.577 * scale, 0.871),
            (0.722, 0.34 - 0.538 * scale, 0.69),
            (0.802, 0.048, 0.567),
            (0.759, 0.316, 0.502),
        ]
        body.rope("b78654", line, 0.036, 10)
    body.hoop(TARNISH, (0.649, 0.329, 0.638), (0.111, 0.108), 0.032, METAL, "xy", 18)
    body.rope("845a3e", [(0.55, 0.29, 0.715), (0.547, 0.24, 0.709), (0.612, 0.193, 0.702), (0.599, 0.124, 0.737), (0.647, 0.09, 0.764)], 0.055, 3)


def bandolier(body):
    band = np.array(
        [
            (-0.789, 0.293, 0.386),
            (-0.616, 0.562, 0.609),
            (-0.369, 0.8, 0.814),
            (0.002, 1.067, 0.926),
            (0.369, 1.36, 0.989),
            (0.715, 1.687, 0.94),
            (0.893, 1.976, 0.577),
            (0.934, 2.025, 0.42),
        ]
    )
    body.path("2d2021", band, 0.204, 12, 4, LEATHER, aspect=0.316, shape=0.583)
    band[:, 2] += 0.037
    body.path(WORN_HIDE, band, 0.171, 12, 4, LEATHER, aspect=0.316, shape=0.537)
    for signum in (-1, 1):
        piping = band + np.array((-0.086 * signum, 0.097 * signum, 0.042))
        body.path("996239", piping, 0.011, 5, 4, LEATHER)
        for location in sample(piping, 3, False)[2:16:4]:
            body.oval("cb9250", location, (0.025, 0.025, 0.023), 8, 4, mark=METAL)


def trophies(body):
    body.path(
        "452c27",
        [(-1.222, 1.724, 0.621), (-0.962, 1.435, 0.941), (-0.715, 1.186, 1.051), (-0.285, 1.082, 1.118), (0.202, 1.084, 1.111), (0.769, 1.233, 1.058), (1.074, 1.614, 0.614)],
        0.049,
        7,
        3,
        LEATHER,
    )
    for index, base in enumerate(
        ((-1.046, 1.485, 0.913), (-0.87, 1.332, 0.996), (-0.714, 1.192, 1.047), (-0.553, 1.126, 1.08), (0.607, 1.181, 1.068), (0.785, 1.249, 1.031), (0.884, 1.357, 0.935))
    ):
        length = (0.238, 0.177, 0.289, 0.144, 0.203, 0.255, 0.189)[index]
        center = np.array(base)
        body.path(
            FANG,
            [center, center + [0.011, -0.081, 0.043], center + [0.063, -length * 0.727, 0.091], center + [0.118, -length, 0.102]],
            [0.053, 0.074, 0.051, 0.003],
            8,
            2,
            BONE,
            shape=0.658,
        )
        body.hoop(TARNISH, center + [0.009, -0.058, 0.032], (0.073, 0.073), 0.014, METAL, count=10, faces=6)


def burlap(points, angle, progress):
    gathering = np.sin(angle * 9 + 0.373) * (0.027 + 0.01 * np.sin(angle * 6.4))
    folds = gathering * 0.559 + 0.019 * np.sin(angle * 5.0 + progress * 4.22)
    points[:, :, 0] += folds * np.cos(angle)
    points[:, :, 2] += folds * np.sin(angle)
    points[:, :, 1] += progress * 0.073 * np.cos(angle * 2.0) + 0.017 * np.cos(angle * 7 + 0.354)


def sack_on_belt(body, kind):
    sack = Joint("Sack", body, (0.538, 0.283, -0.836))
    sack.form(
        "94693f",
        [
            (-1.142, 0.021, 0.021, -0.327),
            (-1.068, 0.392, 0.358, -0.332),
            (-0.876, 0.546, 0.472, -0.334),
            (-0.586, 0.564, 0.492, -0.346),
            (-0.338, 0.487, 0.403, -0.351),
            (-0.269, 0.418, 0.362, -0.348),
            (-0.164, 0.484, 0.412, -0.341),
            (-0.118, 0.483, 0.411, -0.341),
            (-0.12, 0.428, 0.373, -0.342),
            (-0.326, 0.353, 0.319, -0.32),
            (-0.889, 0.342, 0.294, -0.32),
            (-0.934, 0.01, 0.01, -0.32),
        ],
        56,
        2,
        mark=HEMP,
        warp=burlap,
    )
    top = sack.parts[-1][2].reshape((-1, 56, 4))
    top[:, :, :3] *= (1 + 0.09 * np.sin(np.arange(56) * 0.988))[None, :, None]
    top[13:16, :, :3] *= 1.168
    top[17:, :, :3] *= 0.513
    sack.rope("bb8953", oval((0, -0.247, -0.347), (0.469, 0.417), 32), 0.053, 15, (0, 1, 0), True)
    if kind != ELDER:
        body.hoop(BRONZE, (0.514, 0.266, -0.739), (0.146, 0.163), 0.036, METAL, "xy")
    for side in (-1, 1):
        sack.rope(CORD, [(0, 0.035, 0.01), (0.068 * side, 0.027, -0.066), (0.279 * side, -0.043, -0.19), (0.404 * side, -0.149, -0.325), (0.451 * side, -0.249, -0.376)], 0.049, 6)
        sack.hoop("a67547", (0.442 * side, -0.239, -0.371), (0.082, 0.083), 0.027, plane="xy", count=12)
    sack.path("442622", [(0.182, -0.357, -0.728), (0.244, -0.515, -0.785), (0.301, -0.695, -0.771), (0.329, -0.916, -0.701), (0.319, -1.074, -0.587)], 0.023, 6, 3)
    for level, offset, forward in (
        (-0.394, 0.193, -0.758),
        (-0.495, 0.235, -0.786),
        (-0.592, 0.276, -0.793),
        (-0.687, 0.297, -0.777),
        (-0.789, 0.311, -0.741),
        (-0.881, 0.322, -0.715),
        (-0.979, 0.325, -0.672),
    ):
        sack.path(
            "dda46c",
            [
                (offset - 0.066, level - 0.018, forward - 0.009),
                (offset - 0.038, level - 0.009, forward - 0.052),
                (offset + 0.029, level + 0.009, forward - 0.027),
                (offset + 0.068, level + 0.022, forward + 0.065),
            ],
            0.017,
            7,
            2,
        )
    if kind == ELDER:
        patch = sample([(-0.355, -0.623), (-0.269, -0.551), (-0.062, -0.593), (0.003, -0.652), (-0.056, -0.861), (-0.129, -0.919), (-0.308, -0.872), (-0.374, -0.811)], 3, True)
        across, level = patch.T
        depth = -0.863 + 0.79 * across**2 + 0.48 * (level + 0.65) ** 2
        edge = np.column_stack((across, level, depth))
        center = np.array([-0.183, -0.732, -0.847])
        sack.strips(np.array([edge + [0, 0, 0.051], edge, edge * 0.79 + center * 0.21 - [0, 0, 0.011], center + (edge - center) * 0.01]), "673526", LEATHER, reverse=True)
    else:
        sack.oval("553027", (-0.185, -0.73, -0.806), (0.186, 0.169, 0.034), 16, 8, tilt=-0.258, mark=LEATHER, shape=0.54, yaw=0.369)
    for direction in (-1, 1):
        sack.path("c99355", [(-0.269, -0.73 + direction * 0.087, -0.796), (-0.181, -0.733, -0.849), (-0.095, -0.73 - direction * 0.095, -0.857)], [0.013, 0.018, 0.013], 7, 3)


def lantern(body, kind):
    iron = "302329"
    lamp = Joint("Lantern", body, (-0.623, 0.368, 0.694))
    if kind == ELDER:
        hinge = [
            (-0.036, 0.009, 0),
            (-0.089, -0.042, 0.003),
            (-0.082, -0.128, 0.006),
            (-0.047, -0.238, 0.004),
            (0.038, -0.245, 0),
            (0.094, -0.101, -0.008),
            (0.071, -0.019, -0.006),
        ]
        lamp.path(BRONZE, hinge, [0.025, 0.023, 0.019, 0.028, 0.032, 0.021, 0.026], 8, 3, METAL, True)
    else:
        lamp.hoop(BRONZE, (0, -0.126, 0), (0.104, 0.152), 0.026, METAL, "xy")
        body.oval(WORN_HIDE, (-0.581, 0.356, 0.66), (0.097, 0.174, 0.071), 13, 7, mark=LEATHER, shape=0.617)
        body.oval(BRONZE, (-0.614, 0.37, 0.721), (0.041, 0.042, 0.042), 10, 6, mark=METAL)
    lamp.form(
        iron,
        [(-0.436, 0.193, 0.193), (-0.384, 0.267, 0.267), (-0.328, 0.264, 0.264), (-0.294, 0.158, 0.158), (-0.214, 0.062, 0.062), (-0.21, 0.01, 0.01)],
        8,
        mark=METAL,
        caps=(-1,) if kind == ELDER else (),
    )
    lamp.form("ffc549", [(-0.826, 0.195, 0.195), (-0.661, 0.193, 0.193), (-0.421, 0.19, 0.19)], 8, mark=FIRE)
    lamp.form(
        iron,
        [(-0.934, 0.01, 0.01), (-0.894, 0.203, 0.203), (-0.858, 0.251, 0.251), (-0.812, 0.245, 0.245), (-0.785, 0.194, 0.194)],
        8,
        mark=METAL,
        caps=(0,) if kind == ELDER else (),
    )
    lamp.hoop("ba7647", (0, -0.366, 0), (0.262, 0.262), 0.021, METAL, count=8)
    lamp.hoop("a46840", (0, -0.835, 0), (0.248, 0.248), 0.019, METAL, count=8)
    for side in (-1, 1):
        for direction in (-1, 1):
            lamp.path(iron, [(side * 0.14, -0.834, direction * 0.14), (side * 0.14, -0.348, direction * 0.14)], 0.026, 6, 1, METAL)
            lamp.path(iron, [(side * 0.14, -0.814, direction * 0.14), (0, -0.611, direction * 0.196), (-side * 0.14, -0.39, direction * 0.14)], 0.014, 6, 3, METAL)
    if kind == ELDER:
        for points, _, _ in lamp.parts:
            across, height, depth = points.T
            angle = np.arctan2(depth, across)
            bulge = 1 + 0.096 * np.exp(-(((height + 0.629) / 0.132) ** 2)) + 0.022 * np.sin(angle * 3 + height)
            across *= bulge
            depth *= bulge
            height += 0.008 * np.cos(angle * 5 + height * 8)
