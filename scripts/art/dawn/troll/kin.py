from math import cos, sin, tau
from random import uniform

import numpy as np

from palette import BARK, CRYSTAL, FUR, MOSS, OLD_OAK, SKIN
from sculpt import tint
from visage import tuft

ELDER, CRAG, BOG = range(3)
NAMES = ("elder", "crag", "bog")
SKIN_SHIFT = ((1.0, 1.0, 1.0), (0.84, 0.93, 1.12), (1.04, 1.06, 0.74))
PELT_SHIFT = ((1.0, 1.0, 1.0), (0.9, 0.95, 1.08), (0.92, 1.12, 0.78))


def recolor(nodes, kind):
    for node in nodes:
        for _, _, colors in node.parts:
            skin = np.isclose(colors[:, 3], SKIN)
            pelt = np.isclose(colors[:, 3], FUR)
            colors[skin, :3] *= SKIN_SHIFT[kind]
            colors[pelt, :3] *= PELT_SHIFT[kind]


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
            mirror(side, [(0.29, 0.47, 0.31), (0.52, 0.66, 0.36), (0.79, 0.77, 0.37), (1.01, 0.98, 0.41), (1.07, 1.27, 0.37), (0.94, 1.49, 0.27)]),
            [0.13, 0.116, 0.093, 0.074, 0.048, 0.006],
            9,
            3,
            BARK,
            shape=0.82,
        )
        head.path(OLD_OAK, mirror(side, [(0.83, 0.79, 0.37), (0.99, 0.8, 0.55), (1.15, 0.88, 0.67)]), [0.05, 0.034, 0.004], 7, 2, BARK)
        head.path(OLD_OAK, mirror(side, [(1.04, 1.12, 0.4), (1.24, 1.24, 0.31), (1.33, 1.41, 0.21)]), [0.04, 0.027, 0.003], 7, 2, BARK)
        for strand in range(5):
            start = np.array(mirror(side, [(0.62 + 0.11 * strand, 0.72 + 0.06 * strand, 0.36)])[0])
            sway = uniform(-0.05, 0.05)
            fall = uniform(0.42, 0.74)
            points = [start, start + (side * 0.02, -0.18 * fall, sway), start + (side * 0.04, -0.52 * fall, sway * 2), start + (side * 0.03, -fall, sway * 2.6)]
            tuft(head, tint("98a284", uniform(0.78, 1.12)), points, [0.022, 0.034, 0.026, 0.001], normal=(0, 0, 1), aspect=0.5, mark=MOSS)


def crag_crown(head):
    for index in range(5):
        rise = index / 4.0
        center = (uniform(-0.03, 0.03), 0.66 + 0.1 * sin(rise * 3.0), 0.36 - 0.6 * rise)
        head.oval(tint("58606a", uniform(0.85, 1.12)), center, (0.07, 0.16 - 0.04 * rise, 0.2), 9, 6, tilt=uniform(-0.12, 0.12), mark=BARK, shape=0.55)
    for side in (-1, 1):
        head.oval(tint("4e5560", 0.95), mirror(side, [(0.33, 0.43, 0.42)])[0], (0.2, 0.09, 0.15), 10, 6, tilt=side * 0.35, mark=BARK, shape=0.6)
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
    clusters = [
        ((0.0, 2.86, -0.3), (0.0, 1.0, -0.35), 7, 0.95),
        ((0.46, 2.74, -0.52), (0.45, 1.0, -0.5), 5, 0.7),
        ((-0.44, 2.76, -0.5), (-0.45, 1.0, -0.5), 5, 0.72),
        ((1.24, 2.4, 0.08), (0.8, 1.0, 0.0), 4, 0.6),
        ((-1.22, 2.38, 0.1), (-0.8, 1.0, 0.0), 4, 0.62),
    ]
    for center, direction, count, size in clusters:
        center = np.array(center)
        outward = np.array(direction) / np.linalg.norm(direction)
        body.oval(tint("4d545e", uniform(0.85, 1.1)), center - outward * 0.05, (size * 0.36, size * 0.18, size * 0.34), 9, 6, mark=BARK, shape=0.6)
        for index in range(count):
            angle = index * tau / count + uniform(-0.3, 0.3)
            lean = np.array((cos(angle), 0.0, sin(angle))) * (0.0 if index == 0 else 0.42)
            length = size * (1.0 if index == 0 else uniform(0.5, 0.78))
            crystal(body, tint("86d4e6", uniform(0.8, 1.15)), center + lean * size * 0.35, outward + lean, length, size * uniform(0.1, 0.13))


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
        head.path(
            tint("4a2f22", uniform(0.85, 1.15)), [spike, spike + lean * 0.09, spike + lean * 0.26, spike + lean * 0.32], [0.03, 0.052, 0.048, 0.006], 9, 2, FUR
        )
        head.path("6a7046", [spike + lean * 0.32, spike + lean * 0.46], [0.008, 0.001], 5, 1, BARK)
