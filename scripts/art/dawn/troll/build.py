import random
from math import cos, sin, tau
from pathlib import Path

import numpy as np
from crag import crag, greave, strata
from crag_hide import guard, skirts
from elder import elder_head
from elder_garb import boot, coat, cuff, heartwood
from garb import TORSO, TORSO_SHAPE, bog_garb
from gear import belt, lantern, sack_on_belt
from hands import sculpt_hand
from kin import NAMES, bog_crown, proportion, recolor
from mantle import mantle
from palette import BOG, BONE, CORD, CRAG, ELDER, FANG, FUR, HEMP, LEATHER, NAIL, SKIN, SKIN_TONE
from sculpt import Joint, export, nodes, oval, tint
from visage import sculpt_head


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
    if kind == ELDER:
        cuff(fore, side)
    else:
        guard(fore, side)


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
        13 if kind == BOG else 32,
        2,
        SKIN,
        shape=0.799,
        warp=(heartwood(side), strata(side), None)[kind],
    )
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
        14 if kind == BOG else 32,
        2,
        SKIN,
        shape=0.749,
        warp=(heartwood(-side), strata(-side), None)[kind],
    )
    sleeve(fore, side, kind)
    sculpt_hand(tag, fore, side, kind)


def legs(body, tag, side, kind):
    thigh = Joint("Thigh" + tag, body, (side * 0.496, 0, 0))
    thigh.form(
        ("323039", "4a3a2c", SKIN_TONE)[kind],
        [
            *(((-0.931, 0.041, 0.048), (-0.896, 0.152, 0.168)) if kind == CRAG else ((-0.928, 0.157, 0.171),)),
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
        warp=heartwood(side) if kind == CRAG else None,
        caps=(0, -1) if kind == CRAG else (),
    )
    shin = Joint("Shin" + tag, thigh, (0, -0.731, 0))
    if kind == ELDER:
        boot(shin, tag, side)
        return
    if kind == CRAG:
        skirts(thigh, side)
        greave(shin, tag, side)
        return
    shin.form(
        SKIN_TONE,
        [(-0.658, 0.273, 0.285), (-0.514, 0.326, 0.333), (-0.334, 0.369, 0.35), (-0.184, 0.394, 0.387), (0.046, 0.369, 0.361), (0.188, 0.331, 0.337)],
        14,
        1,
        SKIN,
        shape=0.741,
    )
    shin.form(
        tint(SKIN_TONE, 0.92),
        [(-0.643, 0.309, 0.311), (-0.571, 0.368, 0.365), (-0.331, 0.392, 0.375), (-0.175, 0.437, 0.415), (-0.063, 0.417, 0.391), (-0.031, 0.361, 0.337)],
        13,
        1,
        SKIN,
        shape=0.78,
    )
    for index in range(3):
        level = -0.138 - index * 0.176
        width = 0.424 - 0.027 * index
        line = oval((0, level, 0), (width, width * 0.976), 16)
        line[:, 1] += 0.083 * np.cos(np.arange(16) * tau / 16 + index * 2.839)
        shin.rope("6b5f44", line, 0.03, 10, (0, 1, 0), True)
    foot = Joint("Foot" + tag, shin, (0, -0.593, 0))
    foot.form(
        SKIN_TONE,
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
        SKIN,
        shape=0.588,
    )
    for toe in (-1, 0, 1):
        foot.oval(SKIN_TONE, (toe * 0.22, -0.17, 0.64 - 0.05 * abs(toe)), (0.1, 0.075, 0.2), 10, 6, mark=SKIN)
        foot.oval("ae9a77", (toe * 0.22, -0.15, 0.83 - 0.05 * abs(toe)), (0.05, 0.035, 0.04), 7, 4, mark=NAIL)
    foot.oval(tint(SKIN_TONE, 0.85), (0, -0.2, 0.62), (0.34, 0.03, 0.18), 12, 4, mark=SKIN)


def torso(body, kind):
    breeches = Joint("Breeches", body)
    if kind == ELDER:
        coat(body, breeches)
    elif kind == CRAG:
        crag(body, breeches)
    else:
        breeches.oval("4d4a30", (0, 0.001, -0.094), (0.887, 0.29, 0.469), 20, 10, mark=HEMP, shape=0.691)
        breeches.path("624435", oval((0, 0.124, -0.047), (0.789, 0.414), 20), 0.078, 8, 2, LEATHER, True, (0, 1, 0), shape=0.617)
        breeches.path(CORD, oval((0, 0.177, -0.047), (0.778, 0.411), 20), 0.019, 6, 2, LEATHER, True, (0, 1, 0))
        body.form(SKIN_TONE, TORSO, 21, 2, SKIN, shape=TORSO_SHAPE)
        belt(body)
    lantern(body, kind)
    sack_on_belt(body, kind)
    if kind == ELDER:
        elder_head(body)
        mantle(body)
    elif kind == BOG:
        bog_garb(body)
        bog_crown(sculpt_head(body, kind))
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
