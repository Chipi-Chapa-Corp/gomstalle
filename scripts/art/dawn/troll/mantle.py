from math import cos, sin, tau
from random import uniform

import numpy as np

from palette import (
    BARK,
    FUR,
    LEAF,
    LEATHER,
    METAL,
    MOSS,
    OLD_OAK,
    PELT,
    TARNISH,
    WORN_HIDE,
)
from sculpt import tint
from visage import tuft


def lichen(joint, base, across, outward, length, width, count):
    down = np.array([0, -1, 0])
    for index in range(count):
        scale = uniform(0.42, 1.3)
        edge = length * scale
        wander = uniform(-0.131, 0.097)
        tip = base + across * (index / (count - 1) - 0.5) * width
        points = [
            tip - outward * 0.086,
            tip + outward * 0.026 + down * 0.042,
            tip + outward * 0.078 + down * (edge * 0.45) + across * wander * 0.41,
            tip + down * (edge * 0.73) + outward * 0.075 + across * wander,
            tip + down * edge + across * wander + outward * 0.073,
        ]
        tuft(joint, tint(LEAF, uniform(0.65, 1.381)), points, [0.063, 0.093, 0.076, 0.059, 0.002], normal=outward, aspect=0.537, mark=MOSS)
        if index % 2:
            tuft(
                joint,
                tint("758344", uniform(0.713, 1.156)),
                [points[1], points[2] + outward * 0.053, points[3] + across * 0.023 + outward * 0.044, points[-1] + across * 0.031 + down * 0.064],
                [0.005, 0.046, 0.026, 0.001],
                normal=outward,
                mark=MOSS,
            )


def mantle(body):
    body.form(
        PELT,
        [
            (1.153, 1.041, 0.782),
            (1.489, 1.273, 0.948, -0.024),
            (1.996, 1.427, 1.054, -0.031),
            (2.221, 1.312, 0.981, -0.102),
            (2.518, 0.863, 0.769, -0.209),
            (2.714, 0.469, 0.558, -0.26),
            (2.798, 0.01, 0.01, -0.36),
        ],
        20,
        2,
        FUR,
        shape=0.739,
    )
    for row, count in enumerate((33, 27, 22, 18)):
        for index in range(count):
            angle = (index + 0.433 * row + uniform(-0.19, 0.175)) * tau / count
            side, front = sin(angle), cos(angle)
            across = np.array([front, 0, -side])
            outward = np.array([side, 0, front])
            shade = tint(("25232e", "33303a", "3f3b3d", "49423a")[row], uniform(0.676, 1.287))
            top = 2.74 + uniform(0.013, 0.146)
            shoulder = 1.818 + row * 0.188 + uniform(-0.081, 0.066) + 0.172 * abs(front)
            hem = 0.815 + 0.311 * row + 0.326 * front + 0.169 * abs(side) + uniform(-0.283, 0.165)
            if front > 0.33:
                hem += 0.142
            width = 1.695 + 0.047 * row - 0.389 * max(0, row - 2) - 0.112 * front
            depth = 1.249 + 0.015 * row - 0.151 * max(0, row - 2)
            roll = uniform(-0.124, 0.197)
            points = np.array(
                [
                    (0.163 * side, top, 0.248 * front - 0.362),
                    (0.652 * side, top - 0.136, 0.653 * front - 0.25),
                    (width * 0.74 * side, shoulder * 0.571 + top * 0.429, depth * 0.739 * front - 0.128),
                    (width * 0.952 * side, shoulder, depth * 0.969 * front - 0.053),
                    (width * side, shoulder * 0.533 + hem * 0.467, depth * front - 0.14),
                    ((width + uniform(-0.117, 0.104)) * side, hem, (depth + 0.069) * front - 0.256),
                ]
            )
            points += across * np.linspace(0, roll, len(points))[:, None]
            scale = uniform(0.78, 1.177)
            tuft(body, shade, points, np.array([0.146, 0.212, 0.274, 0.257, 0.174, 0.001]) * scale, normal=outward, aspect=0.302)
            if index % 2 == row % 2:
                tuft(
                    body,
                    tint(shade, 1.08),
                    [points[2], points[3] + outward * 0.064, points[4] + across * 0.12 + outward * 0.085, points[-1] + across * 0.221 + [0, 0.174, 0]],
                    [0.118, 0.168, 0.1, 0.001],
                    normal=outward,
                    aspect=0.32,
                )
    for angle, width, base, height, length in (
        (1.281, 0.71, 1.55, 2.278, 0.435),
        (1.889, 0.643, 1.548, 2.173, 0.462),
        (2.297, 0.483, 1.513, 2.074, 0.656),
        (2.804, 0.333, 1.19, 2.513, 0.418),
        (3.487, 0.79, 1.216, 2.416, 0.696),
        (3.94, 0.496, 1.424, 2.174, 0.581),
        (4.847, 0.916, 1.627, 2.228, 0.564),
        (5.329, 0.499, 1.443, 2.127, 0.371),
        (0.705, 0.417, 1.276, 2.364, 0.217),
    ):
        across = np.array([cos(angle), 0, -sin(angle)])
        outward = np.array([sin(angle), 0, cos(angle)])
        lichen(body, outward * base + [0, height, -0.134], across, outward, length, width, 8)
    for side in (-1, 1):
        base = np.array([side * 0.691, 2.237, -0.638])
        for index in range(3):
            color = tint(OLD_OAK, uniform(0.76, 1.32))
            edge = np.array([side * uniform(0.347, 0.769), uniform(0.377, 0.794), uniform(-0.51, -0.115)])
            elbow = base + edge * 0.77 + [0, -0.071, 0.036]
            points = [base, base + edge * 0.45, elbow, base + edge, base + edge + [side * 0.092, 0.118, -0.048]]
            body.path(color, points, [0.223, 0.191, 0.157, 0.111, 0.051], 7, 1, BARK, shape=0.746)
            body.path(color, [elbow, elbow + [side * 0.182, 0.044, 0.032], elbow + [side * 0.29, 0.16, -0.106]], [0.11, 0.064, 0.011], 7, 1, BARK)
            base += np.array([-side * 0.239, 0.078, -0.027])
    body.path(
        "524131",
        [(0.461, 2.118, -1.018), (0.633, 2.397, -1.218), (0.769, 2.702, -1.346), (0.682, 2.955, -1.368), (0.744, 3.126, -1.354)],
        [0.146, 0.117, 0.091, 0.063, 0.001],
        7,
        1,
        BARK,
    )
    body.path("594132", [(0.714, 2.59, -1.278), (0.989, 2.72, -1.343), (1.217, 2.704, -1.354), (1.359, 2.844, -1.317)], [0.099, 0.056, 0.034, 0.001], 6, 1, BARK)
    body.rope("886443", [(0.468, 2.398, -1.053), (0.72, 2.432, -1.196), (0.901, 2.491, -1.03), (0.721, 2.511, -0.915), (0.59, 2.408, -1.036)], 0.052, 6, loop=True)
    body.path(
        WORN_HIDE,
        [(-0.687, 2.632, -0.933), (-0.767, 2.114, -1.22), (-0.709, 1.717, -1.371), (-0.583, 1.319, -1.332), (-0.487, 0.917, -0.811)],
        [0.119, 0.155, 0.163, 0.158, 0.107],
        9,
        2,
        LEATHER,
        aspect=0.427,
        shape=0.47,
    )
    body.hoop(TARNISH, (-0.704, 1.572, -1.398), (0.141, 0.174), 0.026, METAL, "xy", 18)
