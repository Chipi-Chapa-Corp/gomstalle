from math import cos, sin, tau
from random import uniform

import numpy as np

from palette import BARK, CRAG, ELDER, FUR, HEARTWOOD, SKIN
from sculpt import tint, unit
from visage import tuft

NAMES = ("elder", "crag", "bog")
SKIN_SHIFT = ((0.92, 0.99, 0.96), (0.92, 0.96, 1.1), (0.86, 0.94, 0.64))
PELT_SHIFT = ((0.99, 1.0, 0.98), (1.0, 1.0, 1.0), (0.92, 1.12, 0.78))
PLANS = (
    {
        "Body": (0.9, 1.06, 0.9),
        "Head": (1.04, 1.0, 1.06),
        "Arm": (0.92, 1.04, 0.92),
        "Fore": (1.0, 1.08, 1.0),
        "Hand": (1.0, 1.04, 1.0),
        "Thigh": (0.95, 1.0, 0.95),
        "Foot": (1.05, 1 / 1.06, 1.05),
    },
    {
        "Body": (1.2, 1.04, 1.12),
        "Head": (0.86, 0.98, 0.9),
        "Arm": (1.0, 1.0, 1.04),
        "Fore": (1.04, 1.0, 1.06),
        "Hand": (0.9, 1.04, 0.92),
        "Thigh": (0.88, 0.95, 0.92),
        "Foot": (1.0, 1 / (1.04 * 0.95), 1.05),
    },
    {
        "Body": (0.86, 0.95, 1.0),
        "Head": (1.3, 0.98, 1.1),
        "Arm": (0.86, 1.16, 0.86),
        "Fore": (1.0, 1.1, 1.0),
        "Hand": (1.15, 1.1, 1.15),
        "Thigh": (0.9, 1.3, 0.9),
        "Shin": (1.0, 1.1, 1.0),
        "Foot": (1.3, 1.0, 1.35),
    },
)
NECKS = ((0, -0.1, 0.16), (0, 0.05, -0.04), (0, 0.0, 0.18))


def recolor(nodes, kind):
    for node in nodes:
        for _, _, colors in node.parts:
            skin = np.isclose(colors[:, 3], SKIN)
            pelt = np.isclose(colors[:, 3], FUR)
            colors[skin, :3] *= SKIN_SHIFT[kind]
            colors[pelt, :3] *= PELT_SHIFT[kind]
            if kind == ELDER and node.name.startswith(("Arm", "Fore", "Hand")):
                colors[skin, :3] *= (1.04, 0.79, 0.64)
                colors[skin, 3] = HEARTWOOD


def proportion(nodes, kind):
    parents = {child: index for index, node in enumerate(nodes) for child in node.children}
    scales = []
    for index, node in enumerate(nodes):
        parent = parents.get(index)
        inherited = np.ones(3) if parent is None else scales[parent]
        own = next((np.array(scale) for prefix, scale in PLANS[kind].items() if node.name.startswith(prefix)), np.ones(3))
        if node.name == "Head":
            node.offset = node.offset + NECKS[kind]
        node.offset = node.offset * inherited
        node.world = node.offset + (0 if parent is None else nodes[parent].world)
        scale = inherited * own
        if kind == CRAG and node.name == "Lantern":
            scale = np.array(PLANS[ELDER]["Body"])
        scales.append(scale)
        for verts, _, _ in node.parts:
            verts *= scale
        node.poses = {label: (verts * scale, unit(normals / scale)) for label, (verts, normals) in node.poses.items()}


def bog_crown(head):
    for strand in range(34):
        angle = (strand + uniform(-0.3, 0.3)) * tau / 34
        side, front = sin(angle), cos(angle)
        if front > 0.62:
            continue
        reach = 0.5 + 0.1 * abs(side)
        fall = uniform(1.1, 1.6) - 0.35 * max(front, 0.0)
        points = [
            (side * 0.16, 0.77, front * 0.24 + 0.1),
            (side * reach, 0.7, front * reach + 0.04),
            (side * (reach + 0.14), 0.36, front * (reach + 0.12) - 0.08),
            (side * (reach + 0.2), 0.78 - fall * 0.8, front * (reach + 0.18) - 0.14),
            (side * (reach + 0.18 + uniform(-0.05, 0.05)), 0.78 - fall, front * (reach + 0.2) - 0.18),
        ]
        tuft(head, tint("3f4a2c", uniform(0.7, 1.3)), points, [0.05, 0.08, 0.07, 0.045, 0.002], normal=(side, 0.2, front), aspect=0.32)
    for index, (across, forward, height) in enumerate(((-0.34, 0.12, 0.62), (-0.14, -0.05, 0.82), (0.1, 0.06, 0.74), (0.3, -0.1, 0.56), (0.42, 0.2, 0.44))):
        base = np.array((across, 0.6, forward))
        lean = np.array((across * 0.5, 1.0, uniform(-0.1, 0.05)))
        lean /= np.linalg.norm(lean)
        head.path(tint("55603a", uniform(0.85, 1.1)), [base, base + lean * height * 0.6, base + lean * height], [0.022, 0.017, 0.012], 6, 2, BARK)
        spike = base + lean * height
        head.path(tint("4a2f22", uniform(0.85, 1.15)), [spike, spike + lean * 0.09, spike + lean * 0.26, spike + lean * 0.32], [0.03, 0.052, 0.048, 0.006], 9, 2, FUR)
        head.path("6a7046", [spike + lean * 0.32, spike + lean * 0.46], [0.008, 0.001], 5, 1, BARK)
