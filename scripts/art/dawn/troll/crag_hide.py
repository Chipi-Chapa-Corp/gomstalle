from math import cos, pi, sin, tau

import numpy as np
from elder import grain
from embreex.mesh_construction import TriangleMesh
from embreex.rtcore_scene import EmbreeScene
from palette import APRON, BONE, BRONZE, COIL, CORD, FANG, HEMP, LEAD, LEATHER, METAL, SKIN, TARNISH
from sculpt import tint, unit


def surface(joint):
    vertices, triangles, _ = joint.parts[0]
    scene = EmbreeScene()
    TriangleMesh(scene, vertices.astype("f"), triangles.astype("i"))

    def fit(points, normal):
        direction = np.broadcast_to(normal, points.shape).reshape(-1, 3).astype("f")
        origin = points.reshape(-1, 3) + direction * 2
        distance = scene.run(origin.astype("f"), -direction, query="DISTANCE")
        assert np.all((distance > 0) & (distance < 4))
        return (origin - direction * distance[:, None]).reshape(points.shape)

    return fit


def radial(fit, angle, height):
    angle, height = np.broadcast_arrays(angle, height)
    normal = np.stack((np.sin(angle), np.zeros_like(angle), np.cos(angle)), axis=-1)
    return fit(height[..., None] * [0, 1, 0], normal), normal


def hide(joint, front, normal, color, depth=0.052, mark=LEATHER):
    back = front - normal * depth
    rolled = front - normal * 0.012
    vertices = np.concatenate((front, rolled[:, -1:], back[:, ::-1], rolled[:, :1]), axis=1)
    shade = np.ones(vertices.shape[:2])
    shade[:, front.shape[1] :] = 0.56
    shade[:, [0, front.shape[1] - 1]] = 1.36
    shade[-1] *= 1.17
    joint.strips(vertices, color, mark, shade=shade, caps=(0, -1))


def fasten(joint, point, normal, size):
    line = point + np.outer([-1.9, -0.22, 0.24, 0.55, 0.61], normal * size)
    grain(joint, TARNISH, line, np.array([0.38, 0.49, 1, 0.84, 0.29]) * size, (0, 1, 0), 0.98, METAL, 10)


def cape(body, fit):
    t = np.linspace(0, 1, 21)[:, None]
    u = np.linspace(-1, 1, 9)
    for i in range(-3, 4):
        angle = pi + 0.289 * i + u * (0.157 + 0.007 * np.cos(i)) + 0.037 * np.sin(t * 4 + i)
        height = 2.367 - t * (1.916 + 0.053 * np.sin(i * 5) + 0.029 * u + 0.051 * np.cos(u * 3 + i))
        base, normal = radial(fit, angle, height)
        billow = 0.061 + 0.028 * u + 0.019 * np.cos(3 * u + t * 5 + i) - 0.096 * np.exp(-t * 15) - 0.041 * t**9
        hide(body, base + normal * billow[..., None], normal, tint("70412d", 0.96 + 0.117 * sin(i * 2.9)))


def skirts(thigh, side):
    fit = surface(thigh)
    t = np.linspace(0, 1, 13)[:, None]
    u = np.linspace(-1, 1, 9)
    for i, center in enumerate((0.07, 1.39, 2.78)):
        angle = center * side + u * (0.674 - 0.063 * t) + 0.027 * np.sin(t * 4 + i * side)
        height = -0.037 - t * (0.784 + 0.03 * np.cos(i + side * u * 3) + 0.027 * side * u)
        base, normal = radial(fit, angle, height)
        sweep = 0.11 + 0.08 * t**2 - 0.155 * np.exp(-t * 13) + 0.021 * np.sin(u * 4 - t + side * i)
        panel = base + normal * sweep[..., None]
        panel[:, :, 1] -= t**4 * (0.071 + 0.032 * np.cos(2 * u))
        if i == 0:
            panel[:, :, 0] += 0.087 * side * t * np.maximum(0, -side * u)
        hide(thigh, panel, normal, tint("6f402e", 0.94 + 0.14 * sin(i * 3 + side)))
        for column in (1, 7):
            fasten(thigh, panel[2, column], normal[2, column], 0.034)


def apron(body):
    t = np.linspace(0, 1, 21)[:, None]
    u = np.linspace(-1, 1, 11)
    for side in (-1, 1):
        x = side * (u * (0.256 - 0.071 * t + 0.016 * np.sin(6 * t)) + 0.017 * np.sin(4 * t + side))
        y = 0.326 - t * (1.121 + 0.032 * np.sin(3 * u - side) - 0.038 * u**4)
        if side < 0:
            x -= 0.299 + 0.138 * np.sin(t * 2.67)
            depth = 0.681 + 0.147 * np.sin(t * 2.33) - 0.044 * u
        else:
            depth = 0.973 + 0.085 * (1 - np.exp(-18 * t)) - 0.167 * t**4
        depth = depth + 0.013 * np.sin(u * 6 + t * 1.3 + side)
        normal = np.array([0, 0, side])
        panel = np.stack((x, y, depth * side), axis=-1)
        hide(body, panel, normal, "73402e" if side > 0 else "593124", mark=APRON if side > 0 else LEATHER)
        if side < 0:
            for column in (1, 9):
                fasten(body, panel[5, column], normal, 0.033)


def braces(body, fit):
    u = np.linspace(-1, 1, 7)
    t = np.linspace(0, 1, 41)[:, None]
    for side in (-1, 1):
        x = side * (0.823 - 1.565 * t) + u * 0.086
        y = 2.225 - 1.919 * t - side * 0.061 * u
        line = np.stack((x, y, np.zeros_like(x)), axis=-1)
        plane = np.array([0, 0, 1])
        bow = 0.049 + 0.013 * (1 - u**2) - 0.075 * (np.exp(-t * 31) + np.exp((t - 1) * 32))
        if side > 0:
            bow += 0.064 * np.exp(-(((t - 0.528) / 0.125) ** 4))
        leather = fit(line, plane) + bow[..., None] * plane
        hide(body, leather, plane, "75422d" if side > 0 else "593226")
        fasten(body, leather[-10, 3], plane, 0.042)
    x = np.linspace(-0.997, 0.997, 57)
    y = 0.953 + 0.473 * x**2 + 0.039 * x
    line = fit(np.column_stack((x, y, x * 0)), [0, 0, 1])
    line[:, 2] += 0.169 - 0.148 * x**12
    body.path("53291d", line, 0.049, 10, 1, LEATHER, aspect=0.74)
    for end in (0, -1):
        fasten(body, line[end], plane, 0.062)
    for index in (3, 7, 11, 45, 49, 53):
        root = line[index]
        sign = np.sign(root[0])
        length = 0.293 + 0.055 * sin(index * 2)
        axis = np.array([0.37 * sign, -1, 0.328])
        tooth = root + np.outer([-0.052, 0.012, 0.099, length * 0.77, length], axis)
        tooth[-2:, 0] += sign * np.array([0.019, 0.062])
        tooth[-1, 2] -= 0.05
        grain(body, tint(FANG, 1 + 0.07 * cos(index)), tooth, [0.038, 0.084, 0.091, 0.054, 0.003], (0, 0, 1), 0.61, BONE, 11)
        tangent = unit(line[index + 1] - line[index - 1])
        turn = np.linspace(0, tau * 2.25, 30)
        winding = root + np.outer(np.cos(turn) * 0.092, tangent) + np.outer(np.sin(turn) * 0.087, [0, 0, 1])
        winding += np.outer(np.linspace(-0.014, 0.052, len(turn)), axis)
        body.path("603a28", winding, 0.014, 6, 1, HEMP, up=axis)


def waist(body, fit):
    a = np.arange(72) * tau / 72
    y = 0.307 + 0.017 * np.sin(a * 3)
    level, offset = np.array([(0.302, -0.024), (0.184, 0.031), (0.124, 0.072), (0.107, 0.078), (-0.093, 0.082), (-0.139, 0.071), (-0.151, -0.043)]).T
    base, normal = radial(fit, a, y + level[:, None])
    back = np.clip(-np.cos(a) * 2.4, 0, 1)
    base += normal * (back * np.array([0, 0.047, 0.022, 0.015, 0, 0, 0])[:, None])[..., None]
    ease = np.maximum(0, np.cos(a) + 0.17) ** 0.5 * (0.166 + 0.13 * np.sin(2 * a) ** 2)
    ease += 0.086 * np.exp(-((np.cos(a) - 0.484) / 0.237) ** 2)
    base += normal * (ease * np.array([0, 0.42, 0.82, 0.91, 1.06, 1.11, 0.71])[:, None])[..., None]
    belt = base + normal * offset[:, None, None]
    body.strips(belt, "472724", LEATHER, shade=np.array([0.48, 0.69, 1.29, 0.82, 0.79, 1.36, 0.42])[:, None])
    line, direction = radial(fit, a, y)
    line += direction * (0.116 + ease[:, None])
    body.rope(CORD, line, 0.048, 22, (0, 1, 0), True)
    frame = [
        (-0.21, 0.192, 0.867),
        (-0.254, 0.24, 0.867),
        (-0.252, 0.394, 0.873),
        (-0.193, 0.431, 0.878),
        (0.136, 0.438, 0.894),
        (0.199, 0.389, 0.892),
        (0.187, 0.229, 0.887),
        (0.149, 0.185, 0.887),
    ]
    body.path(TARNISH, np.array(frame) + [0, 0.056, 0.207], 0.034, 9, 3, METAL, True, shape=0.71)
    body.path(BRONZE, [(0.188, 0.355, 1.09), (0.094, 0.33, 1.107), (-0.093, 0.28, 1.138), (-0.24, 0.252, 1.113)], [0.035, 0.028, 0.024, 0.013], 9, 3, METAL)
    for loop in range(2):
        fall = -0.352 + 0.155 * loop
        body.rope(
            "c18c54",
            [
                (0.539, 0.406, 0.986),
                (0.432, 0.259, 1.044 + 0.014 * loop),
                (0.413, fall, 1.093),
                (0.678, fall + 0.042, 1.07),
                (0.771, 0.197, 1.033 + 0.018 * loop),
                (0.722, 0.387, 0.941),
                (0.609, 0.369, 0.966),
            ],
            0.04,
            12,
            loop=True,
        )
        for _, _, colors in body.parts[-3:]:
            colors[:, 3] = COIL
    strap = [(0.567, 0.49, 0.842), (0.619, 0.431, 1.069), (0.641, 0.343, 1.116), (0.644, 0.272, 1.049), (0.575, 0.263, 0.909)]
    body.path("77412b", strap, 0.083, 10, 4, LEATHER, up=(0.6, 0, 0.8), aspect=0.39, shape=0.48)
    fasten(body, np.array(strap[2]), np.array([0.6, 0, 0.8]), 0.047)
    hitch = [(0.509, 0.432, -0.662), (0.523, 0.421, -0.832), (0.538, 0.301, -0.903), (0.548, 0.169, -0.809), (0.491, 0.164, -0.657)]
    body.path("633727", hitch, 0.067, 10, 4, LEATHER, up=(0.5, 0, -1), aspect=0.49, shape=0.54)
    body.hoop(BRONZE, (0.536, 0.398, -0.881), (0.098, 0.069), 0.022, METAL, "xz", 19)
    lead = [
        (0.526, 0.467, -0.804), (0.532, 0.396, -0.816), (0.54, 0.304, -0.785), (0.536, 0.256, -0.802),
        (0.538, 0.239, -0.841), (0.541, 0.263, -0.908), (0.535, 0.335, -0.922), (0.529, 0.413, -0.908), (0.52, 0.43, -0.857),
    ]
    body.path("a05e38", lead, 0.048, 10, 4, LEAD, up=(1, 0, 0), aspect=0.83, shape=0.59)


def dress(body):
    fit = surface(body)
    cape(body, fit)
    apron(body)
    braces(body, fit)
    waist(body, fit)


def guard(fore, side):
    fit = surface(fore)
    a = np.arange(48) * tau / 48
    slope = 0.032 * np.sin(2 * a + side)
    height, offset = np.array(
        [(-0.385, -0.032), (-0.402, 0.045), (-0.427, 0.073), (-0.485, 0.063), (-0.507, 0.043), (-0.689, 0.044), (-0.812, 0.039), (-0.853, 0.067), (-0.899, 0.062), (-0.919, -0.031)]
    ).T
    base, normal = radial(fit, a, height[:, None] + slope)
    wrap = base + offset[:, None, None] * normal
    fore.strips(wrap, "392424", LEATHER, shade=np.array([0.42, 0.8, 1.34, 1.16, 0.71, 1, 0.81, 1.32, 1.03, 0.38])[:, None])
    for row in (2, 7):
        fore.path("635047", wrap[row], 0.033, 8, 1, METAL, True, (0, 1, 0), shape=0.66)
    t = np.linspace(-1, 1, 15)[:, None]
    u = np.linspace(-1, 1, 13)
    center = side * 0.55
    chip = 0.112 * np.exp(-((t - side * 0.59) / 0.17) ** 2)
    angle = center + u * (0.514 - 0.125 * t**6) + 0.069 * t + chip * np.maximum(0, -u)
    height = -0.647 - t * (0.293 - 0.036 * u**4) + 0.022 * np.sin(4 * u + side)
    seat, outer = radial(fit, angle, height)
    relief = 0.142 - 0.048 * (u**6 + t**6) + 0.009 * np.cos(u * 7 - t * 5 + side)
    hide(fore, seat + outer * relief[..., None], outer, "777b80", 0.108, SKIN)
    a = np.arange(72) * tau / 72
    line, outward = radial(fit, a, -0.641 + 0.016 * np.sin(2 * a + side))
    distance = np.arccos(np.cos(a - center))
    binding = 0.073 + 0.103 * np.clip((0.744 - distance) / 0.318, 0, 1)
    fore.rope(CORD, line + binding[:, None] * outward, 0.037, 15, (0, 1, 0), True)


def instep(foot, side):
    strap = np.array(
        [
            (-0.372, -0.112, 0.254),
            (-0.362, 0.091, 0.269),
            (-0.247, 0.197, 0.322),
            (-0.108, 0.232, 0.378),
            (0.119, 0.202, 0.417),
            (0.314, 0.113, 0.425),
            (0.434, -0.047, 0.396),
            (0.416, -0.138, 0.369),
        ]
    )
    strap[:, 0] *= side
    strap[:, 2] += side * 0.014
    foot.path("855034", strap, 0.054, 10, 3, LEATHER, up=(0, 0, 1), aspect=1.79, shape=0.48)
    shield = [
        (0.131, 0.122, 0.069, 0.283),
        (0.17, 0.212, 0.083, 0.315),
        (0.284, 0.209, 0.066, 0.328),
        (0.365, 0.179, 0.058, 0.308),
        (0.412, 0.126, 0.047, 0.278),
        (0.419, 0.091, 0.031, 0.252),
    ]
    foot.form("715038", shield, 17, 2, METAL, shape=0.58, caps=(0, -1))
    plate = foot.parts[-1][0]
    plate[:, 2] += side * plate[:, 0] * 0.105
    fasten(foot, np.array([0.006 * side, 0.337, 0.375]), np.array([0, 0, 1]), 0.032)
