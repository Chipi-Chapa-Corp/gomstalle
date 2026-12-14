import random
from math import cos, sin, tau
from pathlib import Path

import numpy as np

from garb import TORSO, TORSO_SHAPE, bog_garb, charms, crag_garb, fur_skirt
from gear import bandolier, belt, lantern, sack_on_belt, trophies
from hands import sculpt_hand
from kin import NAMES, bog_crown, entwine, crag_back, crag_crown, elder_crown, proportion, recolor
from mantle import lichen, mantle
from palette import BARK, BOG, BONE, BRONZE, CORD, CRAG, ELDER, FANG, FUR, HEMP, LEATHER, METAL, NAIL, SKIN, SKIN_TONE, TARNISH
from sculpt import Joint, export, nodes, oval, tint
from visage import sculpt_head, tuft


def sleeve(fore, side, kind):
    if kind == BOG:
        for index in range(4):
            fore.rope("6b5f44", oval((0, -0.48 - 0.1 * index, 0), (0.4 - 0.02 * index, 0.42 - 0.02 * index), 18), 0.03, 10, (0, 1, 0), True)
        if side > 0:
            for index in range(9):
                angle = index * tau / 9
                fore.path(
                    tint(FANG, random.uniform(0.85, 1.1)), [(0.4 * sin(angle), -0.86, 0.4 * cos(angle)), (0.46 * sin(angle), -0.94, 0.46 * cos(angle))], [0.03, 0.012], 6, 1, BONE
                )
        return
    fore.form("392727" if kind == ELDER else "2f2826", [(-0.914, 0.261, 0.289), (-0.877, 0.313, 0.32), (-0.576, 0.404, 0.421), (-0.48, 0.404, 0.416)], 13, 1, LEATHER)
    for index in range(3):
        level = -0.507 - 0.174 * index
        width = 0.424 - 0.054 * index
        band = oval((0, level, 0), (width, width + 0.012), 18)
        band[:, 1] += 0.083 * np.sin(np.arange(18) * tau / 18 + index * 2.174)
        if kind == ELDER:
            fore.path(("5b382d", "764937", "58352c")[index], band, 0.067, 8, 1, LEATHER, True, (0, 1, 0), 1.386, shape=0.618)
            fore.path("90603e", band + [0, -0.063, 0], 0.035, 6, 1, LEATHER, True, (0, 1, 0))
        else:
            fore.path(tint(TARNISH if index % 2 else "4a4440", random.uniform(0.85, 1.1)), band, 0.07, 8, 1, METAL, True, (0, 1, 0), 0.6, shape=0.5)
    if kind == CRAG:
        fore.oval(tint("5d6470", 1.05), (side * 0.12, -0.66, 0.42), (0.26, 0.36, 0.09), 12, 6, mark=BARK, shape=0.4, yaw=side * 0.35)
        fore.rope(CORD, oval((0, -0.66, 0.03), (0.47, 0.5), 20), 0.03, 10, (0, 1, 0), True)
    elif side > 0:
        fore.rope(CORD, oval((0, -0.719, 0), (0.438, 0.458), 22), 0.044, 12, (0, 1, 0), True)
        lichen(fore, np.array([0.282, -0.286, 0.377]), np.array([0.77, 0, -0.533]), np.array([0.59, 0, 0.79]), 0.321, 0.384, 7)
    else:
        for index in range(4):
            sideward = -0.329 + index * 0.128
            fore.path(
                "6d5036",
                [(sideward, -0.479, 0.419 + sideward * 0.245), (sideward, -0.625, 0.436 + sideward * 0.25), (sideward, -0.873, 0.369 + sideward * 0.423)],
                [0.049, 0.058, 0.037],
                7,
                1,
                BARK,
                aspect=0.65,
                shape=0.538,
            )
            fore.oval("4a3426", (sideward, -0.603, 0.471 + sideward * 0.274), (0.033, 0.031, 0.023), 7, 4, mark=BARK)


def arms(body, tag, side, kind):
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
    for index in range(7 if kind == ELDER else 0):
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
    for index in range(7 if kind == ELDER else 0):
        angle = index * 0.584 - 1.024
        outward = np.array([side * sin(angle), 0, cos(angle)])
        points = np.array([outward * 0.346 + [0, 0.02, 0], outward * 0.449 + [0, -0.224, 0], outward * 0.421 + [0, -0.393, 0], outward * 0.31 + [0, -0.689, 0]])
        tuft(fore, tint("615c48", random.uniform(0.783, 1.19)), points, [0.019, 0.089, 0.092, 0.002], normal=outward, aspect=0.628, mark=SKIN)
    sleeve(fore, side, kind)
    if kind == ELDER:
        entwine(arm, side, [(side * 0.02, 0.18, 0.46), (side * 0.07, -0.25, 0.53), (side * 0.15, -0.7, 0.52), (side * 0.22, -1.0, 0.4)], 4)
        entwine(fore, side, [(0, 0.2, 0.41), (0, -0.25, 0.5), (0, -0.62, 0.5), (0, -0.9, 0.44), (0, -1.06, 0.24)], 3)
    sculpt_hand(tag, fore, side, kind == ELDER, 2.6 if kind == CRAG else 1.0)


def legs(body, tag, side, kind):
    thigh = Joint("Thigh" + tag, body, (side * 0.496, 0, 0))
    thigh.form(
        ("323039", "4a3a2c", SKIN_TONE)[kind],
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
        (FUR, LEATHER, SKIN)[kind],
        shape=0.713,
    )
    shin = Joint("Shin" + tag, thigh, (0, -0.731, 0))
    bare = kind == BOG
    shin.form(
        SKIN_TONE if bare else "3f3333",
        [(-0.658, 0.273, 0.285), (-0.514, 0.326, 0.333), (-0.334, 0.369, 0.35), (-0.184, 0.394, 0.387), (0.046, 0.369, 0.361), (0.188, 0.331, 0.337)],
        14,
        1,
        SKIN if bare else LEATHER,
        shape=0.741,
    )
    shin.form(
        tint(SKIN_TONE, 0.92) if bare else ("664135", "4a3a30")[kind],
        [(-0.643, 0.309, 0.311), (-0.571, 0.368, 0.365), (-0.331, 0.392, 0.375), (-0.175, 0.437, 0.415), (-0.063, 0.417, 0.391), (-0.031, 0.361, 0.337)],
        13,
        1,
        SKIN if bare else LEATHER,
        shape=0.78,
    )
    for index in range(3):
        level = -0.138 - index * 0.176
        width = 0.424 - 0.027 * index
        line = oval((0, level, 0), (width, width * 0.976), 16)
        line[:, 1] += 0.083 * np.cos(np.arange(16) * tau / 16 + index * 2.839)
        if bare:
            shin.rope("6b5f44", line, 0.03, 10, (0, 1, 0), True)
        else:
            shin.path(("4e352c", "895235", "302324")[index], line, 0.057, 7, 1, LEATHER, True, (0, 1, 0), 1.579, shape=0.597)
    if kind == CRAG:
        shin.oval(TARNISH, (0, -0.32, 0.4), (0.26, 0.34, 0.07), 12, 6, mark=METAL, shape=0.4)
        shin.oval(BRONZE, (0, -0.1, 0.46), (0.035, 0.035, 0.025), 7, 4, mark=METAL)
        shin.oval(BRONZE, (0, -0.54, 0.45), (0.035, 0.035, 0.025), 7, 4, mark=METAL)
    foot = Joint("Foot" + tag, shin, (0, -0.593, 0))
    foot.form(
        (SKIN_TONE if bare else ("51322b", "3a2e28")[kind]),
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
        SKIN if bare else LEATHER,
        shape=0.588,
    )
    if bare:
        for toe in (-1, 0, 1):
            foot.oval(SKIN_TONE, (toe * 0.22, -0.17, 0.64 - 0.05 * abs(toe)), (0.1, 0.075, 0.2), 10, 6, mark=SKIN)
            foot.oval("ae9a77", (toe * 0.22, -0.15, 0.83 - 0.05 * abs(toe)), (0.05, 0.035, 0.04), 7, 4, mark=NAIL)
        foot.oval(tint(SKIN_TONE, 0.85), (0, -0.2, 0.62), (0.34, 0.03, 0.18), 12, 4, mark=SKIN)
        return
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
    breeches.oval(("323039", "4a3a2c", "4d4a30")[kind], (0, 0.001, -0.094), (0.887, 0.29, 0.469), 20, 10, mark=(FUR, LEATHER, HEMP)[kind], shape=0.691)
    breeches.path("624435", oval((0, 0.124, -0.047), (0.789, 0.414), 20), 0.078, 8, 2, LEATHER, True, (0, 1, 0), shape=0.617)
    breeches.path(CORD, oval((0, 0.177, -0.047), (0.778, 0.411), 20), 0.019, 6, 2, LEATHER, True, (0, 1, 0))
    body.form(("442e2e", "3b3330", SKIN_TONE)[kind], TORSO, 21, 2, (LEATHER, LEATHER, SKIN)[kind], shape=TORSO_SHAPE)
    belt(body)
    lantern(body)
    sack_on_belt(body)
    if kind == ELDER:
        bandolier(body)
        fur_skirt(body)
        mantle(body)
        charms(body)
    elif kind == CRAG:
        bandolier(body)
        trophies(body)
        crag_garb(body)
        crag_back(body)
    else:
        bog_garb(body)
    (elder_crown, crag_crown, bog_crown)[kind](sculpt_head(body, kind))
    for side, tag in ((-1, "West"), (1, "East")):
        arms(body, tag, side, kind)
        legs(body, tag, side, kind)


if __name__ == "__main__":
    for kind, name in enumerate(NAMES):
        random.seed(31)
        nodes.clear()
        torso(Joint("Body", Joint("Elder"), (0, 1.58, 0)), kind)
        proportion(nodes, kind)
        recolor(nodes, kind)
        export(Path(__file__).resolve().parents[4] / f"scenes/dawn/troll/{name}.glb")
