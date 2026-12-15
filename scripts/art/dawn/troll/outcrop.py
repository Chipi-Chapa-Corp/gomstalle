from math import cos, sin, tau
from random import uniform

import numpy as np
from elder import grain
from palette import BARK, BRONZE, CORD, CRYSTAL, EMBER, LEATHER, METAL, SKIN
from sculpt import path_axes, rgb, sample, tint, unit


def cleavage(joint, base, vector, breadth, depth, crystal=False):
    root = np.array(base)
    axis = np.array(vector)
    tangent = unit(axis)
    across = unit(np.cross(tangent, [0.17, 0.06, 1]))
    outward = np.cross(across, tangent)
    angle = np.array([0.14, 0.92, 1.76, 2.98, 3.73, 4.24, 5.19, 5.84])
    angle += uniform(-0.31, 0.31) + np.array([uniform(-0.09, 0.09) for _ in angle])
    radius = np.array([uniform(0.82, 1.16) for _ in angle])
    rim = np.outer(np.cos(angle) * radius * breadth, across) + np.outer(np.sin(angle) * radius * depth, outward)
    rim = np.stack((rim * 0.947 + np.roll(rim, 1, axis=0) * 0.053, rim * 0.947 + np.roll(rim, -1, axis=0) * 0.053), axis=1).reshape(-1, 3)
    slant = (rim @ across) / breadth * uniform(-0.23, 0.23) + (rim @ outward) / depth * uniform(-0.15, 0.18)
    if crystal:
        sections = [
            (-0.27, 0.61, 0.25),
            (0.08, 0.932, 0.4),
            (0.18, 1, 0.65),
            (0.224, 0.97, 0.81),
            (0.244, 0.96, 0.66),
            (0.74, 0.854, 0.99),
            (0.77, 0.826, 1.29),
            (1, uniform(0.09, 0.34), 1.5),
        ]
    else:
        sections = [
            (-0.56, 0.68, 0.49),
            (0.07, 0.96, 0.64),
            (0.21, 1, 1.06),
            (0.32, 0.92, 0.67),
            (0.35, 0.954, 0.91),
            (0.77, 0.86, 0.79),
            (0.93, 0.78, 1.29),
            (1, 0.64, 1.03),
        ]
    rings = [root + np.outer(level + slant * size, axis) + rim * size for level, size, _ in sections]
    tone = np.array([shade for _, _, shade in sections])
    glint = np.repeat([uniform(0.73, 1.12) for _ in angle], 2)
    joint.strips(np.array(rings), "62d3e6" if crystal else "484b63", CRYSTAL if crystal else SKIN, shade=np.outer(tone, glint), caps=(0, -1))
    if crystal:
        color = joint.parts[-1][2].reshape(len(rings), -1, 4)
        color[:3, :, :3] *= [0.41, 0.72, 1.13]
        color[-1, :, :3] = rgb("c7f7ff")


def crest(head):
    for index in range(39):
        angle = (index + uniform(-0.24, 0.24)) * tau / 39
        x, z = sin(angle), cos(angle)
        fall = (1 - max(z, 0) ** 2) * uniform(0.69, 1.08)
        points = [
            (0.235 * x, 0.682, 0.238 * z - 0.051),
            (0.447 * x, 0.731, 0.456 * z - 0.034),
            (0.643 * x, 0.577, 0.623 * z),
            (0.736 * x, 0.437 - 0.36 * fall, 0.687 * z),
            (x * uniform(0.734, 0.878) + 0.106, 0.351 - fall + uniform(-0.094, 0.086), 0.709 * z - 0.331 * fall),
        ]
        grain(head, tint(("292338", "3e3442", "373141")[index % 3], uniform(0.8, 1.27)), points, [0.059, 0.144, 0.157, 0.108, 0.002], (x, 0.47, z), 0.57)
    for side in (-1, 1):
        for i in range(11):
            x = side * (0.37 + 0.025 * i)
            drop = uniform(0.48, 0.79)
            flow = [
                (x, -0.084, 0.405),
                (x + side * 0.111, -0.154, 0.561 - i * 0.017),
                (x + side * 0.17, -0.309, 0.566 - i * 0.012),
                (x + side * 0.126, -drop, 0.35 - i * 0.013),
            ]
            grain(head, tint("363042", uniform(0.75, 1.42)), flow, [0.044, 0.089, 0.072, 0.003], (side, 0, 0.87), 0.71)
    cleavage(head, (0, 0.691, 0.015), (-0.041, 0.239, -0.023), 0.354, 0.453)
    for x, z, height, lean in [
        (-0.164, 0.12, 0.32, -0.14),
        (0.015, 0.074, 0.531, -0.036),
        (0.178, 0.016, 0.283, 0.149),
        (-0.023, -0.19, 0.401, 0.1),
        (0.039, 0.251, 0.198, 0.033),
    ]:
        cleavage(head, (x, 0.847, z), (lean, height, -0.109 + z * 0.52), 0.057 + height * 0.102, 0.107, True)


def mantle(body):
    for index in range(52):
        angle = (index + uniform(-0.29, 0.29)) * tau / 52
        x, z = sin(angle), cos(angle)
        fall = uniform(0.51, 0.96) * (1.0 - 0.4 * abs(x))
        ridge = [
            (0.088 * x, 2.655, 0.068 * z - 0.4),
            (0.361 * x, 2.85 + uniform(-0.044, 0.069), 0.276 * z - 0.378),
            (0.711 * x, 2.688, 0.58 * z - 0.422),
            (0.86 * x, 2.494 - 0.27 * fall, 0.716 * z - 0.413),
            (x + uniform(-0.086, 0.091), 2.46 - fall, 0.826 * z - 0.37),
        ]
        grain(body, tint(("352938", "282435", "4b3944")[index % 3], uniform(0.71, 1.3)), ridge, [0.06, 0.149, 0.184, 0.128, 0.002], (x, 0.53, z), 0.74)
    for index in range(25):
        x = (index - 12) / 15
        sway = uniform(-0.19, 0.156)
        height = 3.014 - 0.591 * x**2 + uniform(-0.04, 0.051)
        ridge = [
            (x * 0.61, height - 0.53, -0.02),
            (x * 0.78, height - 0.105, -0.19),
            (x + 0.086, height, -0.478),
            (x + sway, height - 0.114, -0.864 + 0.2 * x**2),
            (x - 0.068, height - 0.42, -1.181 + 0.283 * x**2),
            (x + sway, height - uniform(0.68, 1.06), -1.241 + 0.292 * x**2),
        ]
        grain(body, tint("3d3040", uniform(0.78, 1.29)), ridge, [0.049, 0.096, 0.122, 0.104, 0.077, 0.002], (x, 1, -0.7), 0.76)
    for side in (-1, 1):
        for layer in range(3):
            center = (side * (1.146 - 0.105 * layer), 2.083 + 0.149 * layer, -0.059 + layer * 0.065)
            cleavage(body, center, (side * 0.143, 0.287 - 0.023 * layer, -0.049), 0.448 - layer * 0.069, 0.672 - layer * 0.097)
        for offset, z, reach, height, width in [
            (0, 0.079, 0.317, 0.716, 0.165),
            (0.239, -0.064, 0.467, 0.34, 0.136),
            (-0.158, -0.192, 0.094, 0.465, 0.127),
            (0.038, 0.324, 0.213, 0.372, 0.119),
            (0.194, 0.206, 0.287, 0.169, 0.078),
            (0.125, -0.311, 0.242, 0.277, 0.106),
        ]:
            axis = (side * reach, height * uniform(0.85, 1.13), z * 0.65 - 0.096)
            cleavage(body, ((1.021 + offset) * side, 2.434 - abs(offset) * 0.67, z), axis, width, width * 0.937, True)


def splints(fore, wrap, side):
    for i, column in enumerate((2, 5, 12, 15)):
        base = wrap[6 + (i % 2), column]
        radial = unit(base * [1, 0, 1])
        axis = radial * 0.119 + [side * 0.018, 0.044, 0]
        start = len(fore.parts)
        cleavage(fore, base - radial * 0.038, axis, 0.149, 0.239)
        cap = base + axis * 0.78
        grain(fore, BRONZE, [base - radial * 0.08, cap, cap + radial * 0.031, cap + radial * 0.043], [0.019, 0.042, 0.034, 0.006], (0, 1, 0), 0.86, METAL, 10)
        for points, _, _ in fore.parts[start:]:
            delta = points - base
            width = delta @ np.cross(radial, [0, 1, 0])
            points += np.outer(0.36 * delta[:, 1] - 0.91 * width**2, radial)


def lantern_tree(body):
    branch = [
        (0.332, 0.687, -1.032),
        (0.286, 1.001, -1.078),
        (0.162, 1.419, -1.186),
        (0.052, 1.867, -1.301),
        (-0.052, 2.385, -1.389),
        (-0.119, 2.921, -1.42),
        (-0.179, 3.507, -1.301),
        (-0.451, 3.814, -1.152),
        (-0.662, 3.811, -0.994),
        (-0.739, 3.677, -0.873),
    ]
    grain(body, "67412b", branch, [0.091, 0.097, 0.083, 0.107, 0.087, 0.078, 0.081, 0.094, 0.068, 0.044], (0, 0, 1), 0.87, BARK, 16)
    shoe = [(0.335, 0.58, -0.865), (0.321, 0.622, -0.975), (0.308, 0.717, -0.991), (0.288, 0.939, -1.027), (0.253, 1.054, -1.044)]
    grain(body, "743e2b", shoe, [0.082, 0.129, 0.185, 0.174, 0.163], (0, 0, 1), 1.09, LEATHER, 16)
    for index, depth in [(1, 0.31), (3, 0.413)]:
        pivot = np.array(branch[index])
        toward = unit(np.subtract(branch[index + 1], branch[index - 1]))
        for side in (-1, 1):
            anchor = pivot + [0.174 * side, 0, depth - 0.093]
            pad = [
                anchor - toward * 0.264 + [0, 0, 0.115],
                anchor - toward * 0.139,
                pivot + [side * 0.128, 0, 0.083],
                anchor + toward * 0.158,
                anchor + toward * 0.268 + [0, 0, 0.081],
            ]
            grain(body, "572e27", pad, [0.087, 0.126, 0.089, 0.111, 0.063], (0, 0, -1), 0.64, LEATHER, 12)
            for step in (1, 3):
                edge = pad[step]
                pull = side * 0.009 * (step - 2) * index
                body.path(
                    CORD,
                    [edge + [0.061, 0, 0.064], edge + [0.053, pull, -0.067], edge + [-0.054, -pull, -0.087], edge + [-0.071, 0.004 * step, 0.049]],
                    0.014,
                    7,
                    3,
                    LEATHER,
                )
        for loop in range(2):
            center = pivot + toward * (loop * 0.073 - 0.032)
            anchor = center + [0, 0, depth]
            body.path(
                "78472d",
                [anchor, center + [0.178, 0, 0.133], center + [0.117, 0, -0.08], center + [0, 0, -0.135], center + [-0.143, 0, -0.063], center + [-0.157, 0, 0.129]],
                0.043 - 0.005 * loop,
                9,
                3,
                LEATHER,
                True,
                toward,
                0.92,
                shape=0.56,
            )
    curve = sample(branch, 5, False)
    across, outward = path_axes(curve, False, (0, 0, 1))
    for index in (20, 33, 42):
        angle = np.linspace(0, 4.7 * tau, 64)
        center = curve[index] + np.outer(np.linspace(-0.092, 0.089, len(angle)), unit(curve[index + 1] - curve[index - 1]))
        wind = center + np.outer(np.sin(angle), across[index] * 0.087) + np.outer(np.cos(angle), outward[index] * 0.079)
        body.path(CORD, wind, 0.021, 7, 1, LEATHER)
    pin = np.array(branch[-1])
    grain(body, BRONZE, [pin + [0, 0.05, 0], pin, pin + [0, -0.084, 0], pin + [0, -0.151, 0]], [0.019, 0.041, 0.034, 0.078], (0, 0, 1), 0.88, METAL)
    for y, sign in ((-0.151, 1), (-0.535, -1)):
        center = pin + [0, y, 0]
        grain(
            body,
            "965a2d",
            [center + [0, sign * 0.061, 0], center, center - [0, sign * 0.072, 0], center - [0, sign * 0.081, 0]],
            [0.023, 0.094, 0.176, 0.145],
            (0, 0, 1),
            0.91,
            METAL,
            14,
        )
    for index in range(6):
        angle = tau * index / 6
        direction = np.array([cos(angle), 0, sin(angle)])
        points = [pin + [0, y, 0] + direction * r for y, r in [(-0.189, 0.107), (-0.231, 0.142), (-0.385, 0.159), (-0.484, 0.106)]]
        grain(body, "463337", points, [0.017, 0.014, 0.018, 0.021], direction, 0.86, METAL)
    grain(body, "ffad43", pin + [[0, -0.189, 0], [0, -0.287, 0], [0, -0.391, 0], [0, -0.493, 0]], [0.074, 0.102, 0.124, 0.078], (0, 0, 1), 0.94, EMBER, 12)
