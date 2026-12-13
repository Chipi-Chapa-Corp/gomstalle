from math import cos, sin, tau
from random import uniform

import numpy as np

from palette import BARK, BONE, CORD, CRYSTAL, ELDER, EMBER, FANG, FUR, HEARTWOOD, METAL, MOSS, OLD_OAK, PELT, SKIN, TARNISH
from sculpt import tint, unit
from visage import tuft

NAMES = ("elder", "crag", "bog")
SKIN_SHIFT = ((1.04, 0.93, 0.86), (0.92, 0.96, 1.1), (0.86, 0.94, 0.64))
PELT_SHIFT = ((1.05, 1.0, 0.86), (1.0, 1.0, 1.0), (0.92, 1.12, 0.78))
PLANS = (
    {
        "Body": (0.9, 1.06, 0.9),
        "Head": (1.04, 1.0, 1.06),
        "Arm": (0.92, 1.04, 0.92),
        "Fore": (1.0, 1.08, 1.0),
        "Hand": (1.0, 1.04, 1.0),
        "Thigh": (0.95, 1.0, 0.95),
        "Foot": (1.05, 1.0, 1.05),
    },
    {
        "Body": (1.2, 1.04, 1.12),
        "Head": (0.86, 0.98, 0.9),
        "Arm": (1.0, 1.0, 1.04),
        "Fore": (1.04, 1.0, 1.06),
        "Hand": (0.9, 1.04, 0.92),
        "Thigh": (0.88, 0.95, 0.92),
        "Foot": (1.0, 1.0, 1.05),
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
                colors[skin, :3] *= (0.97, 0.84, 0.7)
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
        scales.append(scale)
        for verts, _, _ in node.parts:
            verts *= scale
        node.poses = {label: (verts * scale, unit(normals / scale)) for label, (verts, normals) in node.poses.items()}


def mirror(side, points):
    return [(side * across, level, forward) for across, level, forward in points]


def crystal(joint, color, base, direction, length, radius):
    base = np.array(base, float)
    axis = np.array(direction, float)
    axis /= np.linalg.norm(axis)
    points = [base - axis * radius, base + axis * length * 0.72, base + axis * length]
    joint.path(color, points, [radius * 0.92, radius, 0.001], 6, 1, CRYSTAL, up=(0.31, 0.17, 0.93))


def elder_crown(head):
    for side in (-1, 1):
        head.path(
            OLD_OAK,
            mirror(side, [(0.27, 0.45, 0.31), (0.5, 0.68, 0.34), (0.76, 0.84, 0.31), (0.93, 1.1, 0.36), (0.98, 1.42, 0.3), (0.87, 1.72, 0.18), (0.93, 1.98, 0.05)]),
            [0.15, 0.13, 0.108, 0.088, 0.066, 0.04, 0.005],
            9,
            3,
            BARK,
            shape=0.78,
        )
        for base, tip, end, width in (
            ((0.95, 1.2, 0.34), (1.22, 1.38, 0.43), (1.41, 1.62, 0.38), 0.05),
            ((0.88, 1.66, 0.2), (0.66, 1.86, 0.25), (0.58, 2.06, 0.14), 0.036),
            ((0.97, 1.44, 0.29), (1.12, 1.62, 0.1), (1.18, 1.86, -0.06), 0.04),
        ):
            head.path(OLD_OAK, mirror(side, [base, tip, end]), [width, width * 0.66, 0.004], 7, 2, BARK)
        head.path(OLD_OAK, mirror(side, [(0.83, 0.79, 0.37), (0.99, 0.8, 0.55), (1.15, 0.88, 0.67)]), [0.05, 0.034, 0.004], 7, 2, BARK)
        head.path(OLD_OAK, mirror(side, [(1.04, 1.12, 0.4), (1.24, 1.24, 0.31), (1.33, 1.41, 0.21)]), [0.04, 0.027, 0.003], 7, 2, BARK)
        for strand in range(5):
            start = np.array(mirror(side, [(0.62 + 0.11 * strand, 0.72 + 0.06 * strand, 0.36)])[0])
            sway = uniform(-0.05, 0.05)
            fall = uniform(0.42, 0.74)
            points = [start, start + (side * 0.02, -0.18 * fall, sway), start + (side * 0.04, -0.52 * fall, sway * 2), start + (side * 0.03, -fall, sway * 2.6)]
            tuft(head, tint("98a284", uniform(0.78, 1.12)), points, [0.022, 0.034, 0.026, 0.001], normal=(0, 0, 1), aspect=0.5, mark=MOSS)


def entwine(joint, side, profile, count):
    profile = np.array(profile, float)
    stations = np.linspace(0, len(profile) - 1, 11)
    span = np.arange(len(profile))
    centers, levels, girths = (np.interp(stations, span, profile[:, column]) for column in range(3))
    for strand in range(count):
        start = strand * tau / count + uniform(-0.35, 0.35)
        turn = side * uniform(0.45, 0.8) * tau
        angles = start + turn * np.linspace(0, 1, len(stations))
        swell = girths + uniform(0.025, 0.04)
        points = np.column_stack([centers + swell * np.sin(angles), levels, swell * np.cos(angles)])
        thickness = np.array([0.012, 0.038, 0.05, 0.042, 0.055, 0.044, 0.04, 0.05, 0.036, 0.028, 0.004]) * uniform(0.85, 1.2)
        joint.path(tint(OLD_OAK, uniform(0.8, 1.25)), points, thickness, 7, 2, BARK, up=(0, 1, 0), shape=0.8)
        fork = 3 + strand % 4
        twig = points[fork] + np.array([sin(angles[fork]), -0.12, cos(angles[fork])]) * 0.16
        joint.path(tint(OLD_OAK, 0.9), [points[fork], (points[fork] + twig) * 0.5 + [0, 0.03, 0], twig], [0.03, 0.022, 0.003], 6, 2, BARK)


def crag_crown(head):
    head.oval(tint(PELT, 0.9), (0, 0.45, -0.04), (0.7, 0.52, 0.64), 22, 12, mark=FUR, shape=0.86)
    for index in range(46):
        angle = 0.78 + (tau - 1.56) * (index + uniform(-0.3, 0.3)) / 45
        side, front = sin(angle), cos(angle)
        fall = uniform(0.85, 1.25) * (1.2 - 0.45 * max(0.0, front))
        points = [
            (side * 0.64, 0.62, front * 0.58 - 0.04),
            (side * 0.78, 0.34, front * 0.72 - 0.06),
            (side * 0.86, 0.34 - 0.55 * fall, front * 0.8 - 0.1),
            (side * (0.9 + uniform(-0.04, 0.06)), 0.34 - 1.05 * fall, front * 0.82 - 0.16),
        ]
        tuft(
            head,
            tint(("2a2731", "35303a", "403830")[index % 3], uniform(0.75, 1.25)),
            points,
            np.array([0.11, 0.16, 0.12, 0.001]) * uniform(0.85, 1.15),
            normal=(side, 0, front),
            aspect=0.32,
        )
    for index in range(13):
        across = (index - 6) / 6.5
        points = [(across * 0.5, 0.78, 0.2), (across * 0.56, 0.66, 0.56), (across * 0.6, 0.44, 0.7), (across * 0.62, 0.3 + 0.05 * across * across, 0.72)]
        tuft(head, tint("2e2a33", uniform(0.8, 1.2)), points, [0.1, 0.13, 0.09, 0.001], normal=(0, 0.3, 1), aspect=0.3)
    for side in (-1, 1):
        head.path(TARNISH, mirror(side, [(0.18, 0.66, 0.6), (0.44, 0.62, 0.55), (0.66, 0.5, 0.4)]), [0.02, 0.022, 0.018], 6, 2, METAL)
        for index in range(3):
            head.path(
                FANG,
                mirror(
                    side,
                    [
                        (0.3 + 0.13 * index, 0.6 - 0.03 * index, 0.6 - 0.06 * index),
                        (0.31 + 0.13 * index, 0.47 - 0.03 * index, 0.63 - 0.06 * index),
                        (0.32 + 0.13 * index, 0.37 - 0.03 * index, 0.61 - 0.06 * index),
                    ],
                ),
                [0.014, 0.024, 0.001],
                6,
                2,
                BONE,
            )
    shards = [
        ((0.0, 0.84, 0.18), (0.0, 1.0, -0.25), 0.42, 0.075),
        ((0.05, 0.86, -0.06), (0.18, 1.0, -0.4), 0.34, 0.06),
        ((-0.06, 0.82, -0.2), (-0.2, 1.0, -0.55), 0.3, 0.055),
        ((0.1, 0.8, 0.31), (0.25, 1.0, 0.2), 0.22, 0.045),
        ((-0.11, 0.79, 0.26), (-0.3, 1.0, 0.1), 0.25, 0.05),
    ]
    for base, direction, length, radius in shards:
        crystal(head, tint("8adbe8", uniform(0.85, 1.1)), base, direction, length, radius)


def crag_back(body):
    for center, direction, count, size in (((1.0, 2.42, 0.02), (0.7, 1.0, 0.0), 4, 0.55), ((-1.0, 2.41, 0.04), (-0.7, 1.0, 0.0), 4, 0.56)):
        center = np.array(center)
        outward = np.array(direction) / np.linalg.norm(direction)
        body.oval(tint("4d545e", uniform(0.85, 1.1)), center - outward * 0.05, (size * 0.36, size * 0.18, size * 0.34), 9, 6, mark=BARK, shape=0.6)
        for index in range(count):
            angle = index * tau / count + uniform(-0.3, 0.3)
            lean = np.array((cos(angle), 0.0, sin(angle))) * (0.0 if index == 0 else 0.42)
            length = size * (1.0 if index == 0 else uniform(0.5, 0.78))
            crystal(body, tint("86d4e6", uniform(0.8, 1.15)), center + lean * size * 0.35, outward + lean, length, size * uniform(0.1, 0.13))
    body.oval(tint(PELT, 0.85), (0, 2.62, -0.62), (0.92, 0.5, 0.62), 20, 10, mark=FUR, shape=0.8)
    for index in range(30):
        angle = (index + uniform(-0.3, 0.3)) * tau / 30
        side, back = sin(angle), cos(angle)
        root = np.array((side * 0.6, 3.0, -0.62 - 0.38 * abs(back)))
        rim = np.array((side * 1.0, 2.5, -0.62 - 0.6 * back))
        points = [root, (root + rim) * 0.5 + (0, 0.12, 0), rim, rim + (side * 0.08, -0.45, -0.05)]
        tuft(body, tint(("2a2731", "35303a", "403830")[index % 3], uniform(0.75, 1.25)), points, [0.12, 0.17, 0.12, 0.001], normal=(side, 0.5, -0.6), aspect=0.3)
    staff = np.array([(0.62, 0.7, -1.02), (0.36, 1.7, -1.3), (0.02, 2.65, -1.34), (-0.32, 3.36, -1.2), (-0.64, 3.56, -0.96), (-0.9, 3.42, -0.78)])

    def along(level):
        return np.array([np.interp(level, staff[:, 1], staff[:, column]) if column != 1 else level for column in range(3)])

    body.path(OLD_OAK, staff, [0.07, 0.075, 0.068, 0.06, 0.05, 0.03], 8, 3, BARK, shape=0.8)
    for level, girth in ((1.55, 0.11), (2.55, 0.1)):
        body.rope("8a6a48", [along(level) + (girth * cos(angle), 0.025 * sin(3 * angle), girth * sin(angle)) for angle in np.arange(10) * tau / 10], 0.03, 5, loop=True)
    body.rope(CORD, [(-0.9, 3.42, -0.78), (-0.91, 3.3, -0.77), (-0.92, 3.18, -0.76)], 0.018, 3)
    cage = np.array((-0.92, 2.95, -0.76))
    body.oval("ffb45c", cage, (0.12, 0.17, 0.12), 12, 8, mark=EMBER, shape=0.8)
    body.oval(TARNISH, cage + (0, 0.21, 0), (0.15, 0.06, 0.15), 12, 5, mark=METAL)
    body.oval(TARNISH, cage - (0, 0.2, 0), (0.13, 0.04, 0.13), 12, 4, mark=METAL)
    for index in range(5):
        angle = index * tau / 5
        body.path(
            TARNISH,
            [cage + (0.15 * cos(angle), 0.19, 0.15 * sin(angle)), cage + (0.155 * cos(angle), 0, 0.155 * sin(angle)), cage + (0.135 * cos(angle), -0.19, 0.135 * sin(angle))],
            0.014,
            5,
            2,
            METAL,
        )
    for index in range(4):
        hang = along(2.95 - 0.38 * index) + (0, 0, -0.06)
        body.rope(CORD, [hang, hang + (0.03, -0.12, -0.04), hang + (0.04, -0.26, -0.05)], 0.012, 2)
        body.path(FANG, [hang + (0.04, -0.26, -0.05), hang + (0.05, -0.33, -0.03), hang + (0.04, -0.4, 0.0)], [0.025, 0.02, 0.001], 6, 2, BONE)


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
