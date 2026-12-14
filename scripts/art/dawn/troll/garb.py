from math import cos, pi, sin, tau
from random import uniform

import numpy as np

from palette import BARK, BONE, BRONZE, CORD, FANG, HEMP, LEATHER, METAL, SKIN, SKIN_TONE, TARNISH, WORN_HIDE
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


def fur_skirt(body):
    for ring in range(2):
        for index in range(22):
            theta = (index + ring * 0.5) * tau / 22
            front, side = cos(theta), sin(theta)
            fall = uniform(0.319, 0.616) - ring * 0.165
            shade = tint("402b28" if ring else "342529", uniform(0.788, 1.263))
            bulge = 1 + ring * 0.066
            points = [
                (side * 0.907, 0.34, front * 0.723),
                (side * 0.935 * bulge, 0.128, front * 0.753 * bulge),
                (side * 0.994 * bulge, -0.095, front * 0.803 * bulge),
                (side * 1.071 * bulge, -fall + 0.161, front * 0.849 * bulge),
                (side * 1.168 * bulge - 0.061, -fall, front * 0.91 * bulge),
            ]
            tuft(body, shade, points, [0.14, 0.229, 0.203, 0.125, 0.001], normal=(side, 0, front), aspect=0.26, mark=LEATHER)


def charms(body):
    for angle, drop in ((-0.95, 0.52), (-0.5, 0.38), (0.42, 0.46), (0.88, 0.34), (2.6, 0.44), (-2.5, 0.5)):
        knot = surface(0.32, angle, 0.07)
        hang = knot + outward(angle) * 0.05 + (0, -drop, 0)
        body.path(CORD, [knot, knot + outward(angle) * 0.04 + (0, -drop * 0.5, 0), hang], 0.013, 5, 2, HEMP)
        wood = tint("7a5a3e", uniform(0.85, 1.15))
        body.oval(wood, hang + (0, -0.12, 0), (0.085, 0.13, 0.03), 10, 6, mark=BARK, shape=0.55, yaw=angle)
        face = hang + (0, -0.12, 0) + outward(angle) * 0.03
        across = np.array((cos(angle), 0.0, -sin(angle)))
        body.path("2e2119", [face + across * 0.04 + (0, 0.06, 0), face + (0, -0.02, 0), face - across * 0.04 + (0, 0.06, 0)], 0.011, 5, 1, BARK)
        body.path("2e2119", [face + (0, -0.05, 0), face + (0, -0.09, 0)], 0.01, 5, 1, BARK)


def hide_skirt(body):
    for index in range(9):
        angle = (index + uniform(-0.15, 0.15)) * tau / 9
        normal = outward(angle)
        length = uniform(0.7, 0.95) - 0.15 * max(0.0, cos(angle))
        points = [surface(0.36, angle, 0.04), surface(0.1, angle, 0.1), surface(-0.1, angle, 0.14) + (0, -length * 0.3, 0), surface(-0.1, angle, 0.18) + (0, -length, 0)]
        tuft(body, tint(WORN_HIDE, uniform(0.8, 1.15)), points, [0.26, 0.31, 0.3, 0.22], normal=normal, aspect=0.12, mark=LEATHER)
        for level in (0.2, 0.55):
            stud = points[1] * (1 - level) + points[3] * level + normal * 0.035
            body.oval(TARNISH, stud, (0.035, 0.035, 0.022), 7, 4, mark=METAL, yaw=angle)


def reed_skirt(body):
    for index in range(54):
        angle = (index + uniform(-0.3, 0.3)) * tau / 54
        normal = outward(angle)
        fall = uniform(0.85, 1.25) - 0.25 * max(0.0, cos(angle))
        top = surface(0.34, angle, 0.06)
        points = [top, top + normal * 0.1 + (0, -0.2, 0), top + normal * 0.2 + (0, -fall * 0.6, 0), top + normal * (0.24 + uniform(0, 0.08)) + (uniform(-0.05, 0.05), -fall, 0)]
        tuft(body, tint(REED[index % 4], uniform(0.8, 1.2)), points, [0.035, 0.05, 0.042, 0.004], normal=normal, aspect=0.3, mark=HEMP)
    body.rope("6b5f44", [surface(0.3, angle, 0.09) for angle in np.arange(24) * tau / 24], 0.04, 14, up=(0, 1, 0), loop=True)


def cape(body):
    for index in range(7):
        angle = pi + (index - 3) * 0.33 + uniform(-0.05, 0.05)
        normal = outward(angle)
        hem = uniform(0.25, 0.55)
        points = [surface(2.42, angle, 0.05), surface(2.1, angle, 0.12), surface(1.5, angle, 0.14), surface(0.9, angle, 0.16), surface(hem, angle, 0.2)]
        tuft(body, tint(WORN_HIDE, uniform(0.78, 1.18)), points, [0.26, 0.36, 0.38, 0.36, 0.3], normal=normal, aspect=0.1, mark=LEATHER)
        body.path("2a1d18", [point + normal * 0.03 for point in points[1:4]], 0.012, 5, 2, HEMP)
    for index in range(30):
        angle = (index + uniform(-0.3, 0.3)) * tau / 30
        if cos(angle) > 0.55:
            continue
        normal = outward(angle)
        root = surface(2.4, angle, 0.06)
        points = [root, root + normal * 0.16 + (0, 0.04, 0), root + normal * 0.3 + (0, -0.12, 0), root + normal * 0.34 + (0, -uniform(0.28, 0.42), 0)]
        tuft(body, tint("9a9384", uniform(0.75, 1.15)), points, [0.08, 0.13, 0.11, 0.002], normal=normal, aspect=0.4)


def pauldrons(body):
    for side in (-1, 1):
        for layer in range(3):
            center = (side * (0.98 + 0.13 * layer), 2.36 - 0.13 * layer, 0.02 - 0.03 * layer)
            body.oval(tint(SLATE, uniform(0.85, 1.12)), center, (0.44 - 0.05 * layer, 0.085, 0.5 - 0.06 * layer), 12, 6, tilt=-side * (0.32 + 0.16 * layer), mark=BARK, shape=0.42)
        body.rope(CORD, [(side * 0.86, 2.47, 0.42), (side * 1.06, 2.36, 0.52), (side * 1.24, 2.16, 0.46)], 0.035, 6)
        body.rope(CORD, [(side * 0.86, 2.47, -0.42), (side * 1.06, 2.36, -0.5), (side * 1.24, 2.16, -0.44)], 0.035, 6)
    for side in (-1, 1):
        body.path(
            WORN_HIDE,
            [surface(2.3, side * 0.55, 0.06), surface(1.6, side * 0.1, 0.1), surface(0.9, -side * 0.45, 0.09), surface(0.5, -side * 0.85, 0.08)],
            0.11,
            8,
            3,
            LEATHER,
            up=(0, 0, 1),
            aspect=0.3,
        )


def scrap_plates(body):
    for height, angle, size in ((1.72, -0.32, (0.3, 0.26)), (1.66, 0.3, (0.27, 0.3)), (1.25, -0.1, (0.34, 0.24)), (1.2, 0.48, (0.24, 0.26)), (0.95, -0.55, (0.26, 0.2))):
        center = surface(height, angle, 0.07)
        body.oval(
            tint(TARNISH if angle > 0 else "4a4440", uniform(0.85, 1.15)), center, (size[0], size[1], 0.05), 12, 6, tilt=uniform(-0.2, 0.2), mark=METAL, shape=0.35, yaw=angle
        )
        across = np.array((cos(angle), 0.0, -sin(angle)))
        for corner in ((-1, -1), (-1, 1), (1, -1), (1, 1)):
            rivet = center + across * corner[0] * size[0] * 0.75 + (0, corner[1] * size[1] * 0.7, 0) + outward(angle) * 0.045
            body.oval(BRONZE, rivet, (0.028, 0.028, 0.02), 7, 4, mark=METAL, yaw=angle)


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


def crag_garb(body):
    cape(body)
    pauldrons(body)
    scrap_plates(body)
    hide_skirt(body)


def bog_garb(body):
    potbelly(body)
    reed_shawl(body)
    net(body)
    bone_necklace(body)
    reed_skirt(body)
