import random
from math import cos, sin, tau
from pathlib import Path

import numpy as np

from gear import belt, lantern, sack_on_belt
from hands import sculpt_hand
from kin import CRAG, NAMES, bog_crown, crag_back, crag_crown, elder_crown, recolor
from mantle import lichen, mantle
from palette import BRONZE, CORD, FUR, LEATHER, METAL, SKIN, SKIN_TONE, TARNISH
from sculpt import Joint, export, nodes, oval, tint
from visage import sculpt_head, tuft


def arms(body, tag, side):
    arm = Joint("Arm" + tag, body, (side * 1.108, 1.847, 0.036))
    arm.form(
        SKIN_TONE,
        [
            (-1.079, 0.229, 0.256, 0.003, side * 0.238),
            (-1.011, 0.347, 0.391, 0.024, side * 0.24),
            (-0.839, 0.381, 0.408, 0.027, side * 0.247),
            (-0.658, 0.391, 0.477, 0.042, side * 0.189),
            (-0.487, 0.451, 0.49, 0.032, side * 0.145),
            (-0.188, 0.493, 0.528, 0.014, side * 0.082),
            (0.057, 0.472, 0.477),
            (0.237, 0.37, 0.359),
            (0.363, 0.019, 0.02),
        ],
        13,
        2,
        SKIN,
        shape=0.799,
    )
    for index in range(7):
        angle = index * 0.61 - 0.95
        outward = np.array([side * sin(angle), 0, cos(angle)])
        points = (
            np.array([[0.032 * side, 0.072, 0], [0.093 * side, -0.219, 0], [0.192 * side, -0.562, 0], [0.238 * side, -0.834, 0], [0.24 * side, -0.977, 0]])
            + np.array([0.395, 0.451, 0.452, 0.368, 0.343])[:, None] * outward
        )
        tuft(arm, tint("726f58", random.uniform(0.794, 1.069)), points, [0.04, 0.132, 0.099, 0.071, 0.003], normal=outward, aspect=0.583, mark=SKIN)
    fore = Joint("Fore" + tag, arm, (side * 0.236, -0.969, 0))
    fore.form(
        SKIN_TONE,
        [
            (-1.137, 0.01, 0.01),
            (-1.085, 0.164, 0.149),
            (-1.028, 0.233, 0.21),
            (-0.932, 0.271, 0.265),
            (-0.741, 0.292, 0.302),
            (-0.621, 0.374, 0.363),
            (-0.354, 0.449, 0.438),
            (-0.199, 0.443, 0.471),
            (0.077, 0.366, 0.39),
            (0.19, 0.272, 0.256),
            (0.257, 0.024, 0.021),
        ],
        14,
        2,
        SKIN,
        shape=0.749,
    )
    for index in range(7):
        angle = index * 0.584 - 1.024
        outward = np.array([side * sin(angle), 0, cos(angle)])
        points = np.array([outward * 0.346 + [0, 0.02, 0], outward * 0.449 + [0, -0.224, 0], outward * 0.421 + [0, -0.393, 0], outward * 0.31 + [0, -0.689, 0]])
        tuft(fore, tint("615c48", random.uniform(0.783, 1.19)), points, [0.019, 0.089, 0.092, 0.002], normal=outward, aspect=0.628, mark=SKIN)
    fore.form("392727", [(-0.914, 0.261, 0.289), (-0.877, 0.313, 0.32), (-0.576, 0.404, 0.421), (-0.48, 0.404, 0.416)], 13, 1, LEATHER)
    for index in range(3):
        level = -0.507 - 0.174 * index
        width = 0.424 - 0.054 * index
        band = oval((0, level, 0), (width, width + 0.012), 18)
        band[:, 1] += 0.083 * np.sin(np.arange(18) * tau / 18 + index * 2.174)
        fore.path(("5b382d", "764937", "58352c")[index], band, 0.067, 8, 1, LEATHER, True, (0, 1, 0), 1.386, shape=0.618)
        fore.path("90603e", band + [0, -0.063, 0], 0.035, 6, 1, LEATHER, True, (0, 1, 0))
    if side > 0:
        fore.rope(CORD, oval((0, -0.719, 0), (0.438, 0.458), 22), 0.044, 12, (0, 1, 0), True)
        lichen(fore, np.array([0.282, -0.286, 0.377]), np.array([0.77, 0, -0.533]), np.array([0.59, 0, 0.79]), 0.321, 0.384, 7)
    else:
        for index in range(4):
            sideward = -0.329 + index * 0.128
            fore.path(
                TARNISH,
                [(sideward, -0.479, 0.419 + sideward * 0.245), (sideward, -0.625, 0.436 + sideward * 0.25), (sideward, -0.873, 0.369 + sideward * 0.423)],
                [0.049, 0.058, 0.037],
                7,
                1,
                METAL,
                aspect=0.65,
                shape=0.538,
            )
            fore.oval(BRONZE, (sideward, -0.603, 0.471 + sideward * 0.274), (0.033, 0.031, 0.023), 7, 4, mark=METAL)
    sculpt_hand(tag, fore, side)


def legs(body, tag, side):
    thigh = Joint("Thigh" + tag, body, (side * 0.496, 0, 0))
    thigh.form(
        "323039",
        [
            (-0.928, 0.157, 0.171),
            (-0.814, 0.293, 0.309),
            (-0.677, 0.367, 0.384),
            (-0.515, 0.398, 0.424),
            (-0.199, 0.472, 0.49),
            (0.064, 0.434, 0.395),
            (0.151, 0.326, 0.304),
            (0.205, 0.173, 0.163),
            (0.219, 0.001, 0.001),
        ],
        14,
        2,
        FUR,
        shape=0.713,
    )
    shin = Joint("Shin" + tag, thigh, (0, -0.731, 0))
    shin.form(
        "3f3333",
        [(-0.658, 0.273, 0.285), (-0.514, 0.326, 0.333), (-0.334, 0.369, 0.35), (-0.184, 0.394, 0.387), (0.046, 0.369, 0.361), (0.188, 0.331, 0.337)],
        14,
        1,
        LEATHER,
        shape=0.741,
    )
    shin.form(
        "664135",
        [(-0.643, 0.309, 0.311), (-0.571, 0.368, 0.365), (-0.331, 0.392, 0.375), (-0.175, 0.437, 0.415), (-0.063, 0.417, 0.391), (-0.031, 0.361, 0.337)],
        13,
        1,
        LEATHER,
        shape=0.78,
    )
    for index in range(3):
        level = -0.138 - index * 0.176
        width = 0.424 - 0.027 * index
        line = oval((0, level, 0), (width, width * 0.976), 16)
        line[:, 1] += 0.083 * np.cos(np.arange(16) * tau / 16 + index * 2.839)
        shin.path(("4e352c", "895235", "302324")[index], line, 0.057, 7, 1, LEATHER, True, (0, 1, 0), 1.579, shape=0.597)
    foot = Joint("Foot" + tag, shin, (0, -0.593, 0))
    foot.form(
        "51322b",
        [
            (-0.254, 0.344, 0.501, 0.157),
            (-0.188, 0.434, 0.596, 0.15),
            (-0.076, 0.438, 0.617, 0.171),
            (0.029, 0.427, 0.609, 0.162),
            (0.091, 0.357, 0.573, 0.154),
            (0.172, 0.343, 0.468, 0.096),
            (0.229, 0.307, 0.324, 0.019),
            (0.251, 0.259, 0.26),
        ],
        16,
        1,
        LEATHER,
        shape=0.588,
    )
    foot.form("291f22", [(-0.261, 0.383, 0.583, 0.161), (-0.217, 0.467, 0.651, 0.151), (-0.142, 0.465, 0.642, 0.149), (-0.12, 0.437, 0.621, 0.156)], 16, 1, LEATHER, shape=0.544)
    foot.path(
        "79503c",
        [(-0.433, -0.131, 0.27), (-0.413, 0.027, 0.293), (-0.304, 0.136, 0.36), (0, 0.2, 0.401), (0.304, 0.136, 0.36), (0.413, 0.027, 0.293), (0.433, -0.131, 0.27)],
        0.087,
        8,
        2,
        LEATHER,
        shape=0.621,
    )
    foot.oval(TARNISH, (side * 0.374, 0.072, 0.414), (0.074, 0.064, 0.043), 8, 5, mark=METAL, shape=0.557)


def torso(body, kind):
    breeches = Joint("Breeches", body)
    breeches.oval("323039", (0, 0.001, -0.094), (0.887, 0.29, 0.469), 20, 10, mark=FUR, shape=0.691)
    breeches.path("624435", oval((0, 0.124, -0.047), (0.789, 0.414), 20), 0.078, 8, 2, LEATHER, True, (0, 1, 0), shape=0.617)
    breeches.path(CORD, oval((0, 0.177, -0.047), (0.778, 0.411), 20), 0.019, 6, 2, LEATHER, True, (0, 1, 0))
    body.form(
        "442e2e",
        [
            (-0.203, 0.35, 0.326),
            (-0.046, 0.82, 0.657),
            (0.444, 0.917, 0.716),
            (0.722, 0.939, 0.757),
            (0.967, 1.042, 0.863),
            (1.45, 1.263, 0.943, 0.037),
            (1.834, 1.299, 0.918, 0.09),
            (2.19, 1.188, 0.811, 0.105),
            (2.436, 0.677, 0.416, 0.134),
            (2.496, 0.01, 0.01, 0.14),
        ],
        21,
        2,
        LEATHER,
        shape=0.779,
    )
    for ring in range(2):
        for index in range(22):
            theta = (index + ring * 0.5) * tau / 22
            front, side = cos(theta), sin(theta)
            fall = random.uniform(0.319, 0.616) - ring * 0.165
            shade = tint("402b28" if ring else "342529", random.uniform(0.788, 1.263))
            bulge = 1 + ring * 0.066
            points = [
                (side * 0.907, 0.34, front * 0.723),
                (side * 0.935 * bulge, 0.128, front * 0.753 * bulge),
                (side * 0.994 * bulge, -0.095, front * 0.803 * bulge),
                (side * 1.071 * bulge, -fall + 0.161, front * 0.849 * bulge),
                (side * 1.168 * bulge - 0.061, -fall, front * 0.91 * bulge),
            ]
            tuft(body, shade, points, [0.14, 0.229, 0.203, 0.125, 0.001], normal=(side, 0, front), aspect=0.26, mark=LEATHER)
    belt(body)
    lantern(body)
    sack_on_belt(body)
    mantle(body)
    (elder_crown, crag_crown, bog_crown)[kind](sculpt_head(body))
    if kind == CRAG:
        crag_back(body)
    for side, tag in ((-1, "West"), (1, "East")):
        arms(body, tag, side)
        legs(body, tag, side)


if __name__ == "__main__":
    for kind, name in enumerate(NAMES):
        random.seed(31)
        nodes.clear()
        torso(Joint("Body", Joint("Elder"), (0, 1.58, 0)), kind)
        recolor(nodes, kind)
        export(Path(__file__).resolve().parents[4] / f"scenes/dawn/troll/{name}.glb")
