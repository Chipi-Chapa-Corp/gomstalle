from math import cos, pi, sin, tau
from random import uniform

import numpy as np

from palette import BONE, CORD, FANG, HEMP, SKIN, SKIN_TONE
from sculpt import rounded, tint
from visage import tuft

TORSO = np.array(
    [
        (-0.203, 0.35, 0.326, 0.0),
        (-0.046, 0.82, 0.657, 0.0),
        (0.444, 0.917, 0.716, 0.0),
        (0.722, 0.939, 0.757, 0.0),
        (0.967, 1.042, 0.863, 0.0),
        (1.45, 1.263, 0.943, 0.037),
        (1.834, 1.299, 0.918, 0.09),
        (2.19, 1.188, 0.811, 0.105),
        (2.436, 0.677, 0.416, 0.134),
        (2.496, 0.01, 0.01, 0.14),
    ]
)
TORSO_SHAPE = 0.779
REED = ("8f8a4e", "a39c5e", "6f7440", "7d6f3f")
SLATE = "5d6470"


def surface(height, angle, lift=0.0):
    width, depth, forward = (np.interp(height, TORSO[:, 0], TORSO[:, column]) for column in (1, 2, 3))
    return np.array((rounded(sin(angle), TORSO_SHAPE) * (width + lift), height, forward + rounded(cos(angle), TORSO_SHAPE) * (depth + lift)))


def outward(angle):
    return np.array((sin(angle), 0.0, cos(angle)))


def reed_skirt(body):
    for index in range(54):
        angle = (index + uniform(-0.3, 0.3)) * tau / 54
        normal = outward(angle)
        fall = uniform(0.85, 1.25) - 0.25 * max(0.0, cos(angle))
        top = surface(0.34, angle, 0.06)
        points = [top, top + normal * 0.1 + (0, -0.2, 0), top + normal * 0.2 + (0, -fall * 0.6, 0), top + normal * (0.24 + uniform(0, 0.08)) + (uniform(-0.05, 0.05), -fall, 0)]
        tuft(body, tint(REED[index % 4], uniform(0.8, 1.2)), points, [0.035, 0.05, 0.042, 0.004], normal=normal, aspect=0.3, mark=HEMP)
    body.rope("6b5f44", [surface(0.3, angle, 0.09) for angle in np.arange(24) * tau / 24], 0.04, 14, up=(0, 1, 0), loop=True)


def potbelly(body):
    body.oval(tint(SKIN_TONE, 1.16), (0, 0.78, 0.36), (0.88, 0.62, 0.56), 18, 10, mark=SKIN)
    body.path(tint(SKIN_TONE, 0.7), [(0, 0.95, 0.9), (0, 0.9, 0.93), (0, 0.86, 0.9)], 0.03, 6, 1, SKIN)


def reed_shawl(body):
    for row, count in enumerate((30, 24)):
        for index in range(count):
            angle = (index + 0.5 * row + uniform(-0.3, 0.3)) * tau / count
            if cos(angle) > 0.45:
                continue
            normal = outward(angle)
            fall = uniform(0.75, 1.15) - 0.25 * row
            shoulder = surface(2.2, angle, 0.16 + 0.06 * row)
            shoulder[0] *= 1.08
            points = [surface(2.45, angle, 0.04), shoulder, shoulder + normal * 0.08 + (0, -fall * 0.5, 0), shoulder + normal * 0.1 + (uniform(-0.05, 0.05), -fall, 0)]
            tuft(body, tint(REED[(index + row) % 4], uniform(0.8, 1.2)), points, [0.04, 0.06, 0.05, 0.004], normal=normal, aspect=0.3, mark=HEMP)
    body.rope("6b5f44", [surface(2.36, angle, 0.07) for angle in np.arange(20) * tau / 20], 0.045, 14, up=(0, 1, 0), loop=True)


def net(body):
    def anchor(along, across):
        return surface(2.2 - 1.75 * along, -0.95 + 1.75 * along + 0.55 * across, 0.07 + 0.05 * sin(pi * along))

    for family in (-1, 1):
        for line in range(-4, 5):
            points = [anchor(step / 10, (line * 0.11 + family * (step / 10 - 0.5) * 0.9)) for step in range(11)]
            points = [point for point, step in zip(points, range(11)) if abs(line * 0.11 + family * (step / 10 - 0.5) * 0.9) < 0.5]
            if len(points) > 2:
                body.path("5e5238", points, 0.012, 5, 2, HEMP)
    for along, across in ((0.22, 0.45), (0.5, -0.42), (0.8, 0.4)):
        float_center = anchor(along, across) + outward(-0.95 + 1.75 * along) * 0.04 + (0, -0.08, 0)
        body.oval("cdbf98", float_center, (0.06, 0.1, 0.06), 9, 6, mark=BONE)


def bone_necklace(body):
    beads = []
    for index in range(11):
        ratio = index / 10 * 2 - 1
        beads.append(surface(2.22 - 0.42 * (1 - ratio * ratio), ratio * 1.25, 0.09))
    body.path(CORD, beads, 0.014, 5, 2, HEMP)
    for index, bead in enumerate(beads[1:-1]):
        length = 0.16 if index == 4 else 0.09
        body.path(tint(FANG, uniform(0.9, 1.1)), [bead, bead + (0, -length * 0.6, 0.03), bead + (0, -length, 0.01)], [0.03, 0.026, 0.004], 6, 2, BONE)


def bog_garb(body):
    potbelly(body)
    reed_shawl(body)
    net(body)
    bone_necklace(body)
    reed_skirt(body)
