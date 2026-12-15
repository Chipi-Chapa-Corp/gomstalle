from math import pi, tau
from pathlib import Path

import numpy as np
from numpy import cos, exp, sin

from .troll.sculpt import Joint, export, path_axes, rgb, sample


def blend(a, b, weight):
    a = rgb(a) if isinstance(a, str) else a
    b = rgb(b) if isinstance(b, str) else b
    return a + (b - a) * np.clip(weight, 0, 1)[..., None]


def skin(node, points, colors, style, u, v, reverse=False):
    node.strips(points, "ffffff", style, reverse=reverse, caps=(0, -1))
    node.parts[-1][2][:, :3] = np.broadcast_to(colors, points.shape).reshape(-1, 3)
    node.uv.append(np.stack(np.broadcast_arrays(u, v), -1).reshape(-1, 2))


def wood(node, path, split, phase, faces, trunk=False):
    stations = sample(path, 5, False)
    center = stations[:, :3]
    radius = stations[:, 3:4]
    if trunk:
        right, normal = np.eye(3)[[0, 2]]
    else:
        right, normal = path_axes(center, False, (0, 0, 1))
        right, normal = right[:, None], normal[:, None]
    length = np.r_[0, np.cumsum(np.linalg.norm(np.diff(center, axis=0), axis=1))][:, None]
    angle = np.arange(faces)[None] * tau / faces
    twist = angle + phase + 0.34 * sin(4.4 * length + phase) + 0.11 * sin(9 * length - 2 * angle)
    flutes = 13 if trunk else 7
    seam = (0.5 + 0.5 * cos(flutes * twist + sin(3 * twist))) ** 4
    furrow = 0.068 * sin(5 * twist) + 0.03 * sin(8 * twist - length * 6) - 0.105 * seam
    strength = np.ones_like(radius)
    if trunk:
        y = center[:, 1:2]
        for heading, spread, reach, sweep in [(1.26, .24, .38, .56), (.18, .32, .32, -.3), (-1.47, .36, .41, .4), (3.45, .26, .46, -.27), (2.43, .22, .29, -.48)]:
            root = exp((cos(angle - heading - sweep * y) - 1) / (spread + .15 * y) ** 2)
            radius = radius + reach * root * exp(-np.maximum(y + .035, 0) * (5.8 + sweep * 3))
    elif phase == 0:
        strength = np.clip((abs(center[:, :1]) - .105) / .09, 0, 1)
    radial = right * cos(angle)[..., None] + normal * sin(angle)[..., None]
    size = radius * (1 + strength * furrow)
    shell = center[:, None] + size[..., None] * radial
    tear = (.51 + .49 * sin(3 * angle + phase + sin(5 * angle))) ** 3 + .32 * sin(angle + phase)
    axis = (center[-1] - center[-2]) / np.linalg.norm(center[-1] - center[-2])
    shell += (split * tear * np.clip(1 - (length[-1] - length) / (split * 1.65), 0, 1) ** 2)[..., None] * axis
    pigment = blend("49313a", "996143", .51 + .28 * sin(5 * twist + .4) + .21 * cos(2 * twist + length * 4))
    pigment *= (1 - .41 * seam + .076 * sin(twist * (flutes * 3) + length * 2))[..., None]
    if trunk:
        pigment *= (.64 + .36 * np.clip(y * 2.7, 0, 1))[..., None]
    grain = center[-1] + radial[-1] * size[-1:, :, None] * np.array([.89, .78, .67, .42, .25, .02])[:, None, None]
    grain += axis * split * (tear * np.array([.97, .67, .25, .12, .04, 0])[:, None] - np.array([.015, .07, .16, .19, .23, .22])[:, None])[..., None]
    end = np.array([rgb(c) for c in ["b47647", "f7c37a", "c58149", "a35b36", "804132", "573132"]])[:, None]
    end = end * (1 + .14 * sin(17 * angle + phase))[..., None]
    skin(node, np.vstack((shell, grain)), np.vstack((pigment, end)), .5, angle / tau, np.vstack((length, length[-1] + np.arange(1, 7)[:, None] * .012)))


def rowan(node):
    wood(node, [
        (-.18,-.116,-.06,.27),(-.18,-.024,-.06,.255),(-.19,.10,-.05,.23),
        (-.16,.41,-.04,.195),(-.195,.70,-.01,.167),(-.275,1.02,.015,.183),
        (-.30,1.22,.023,.161),(-.272,1.5,-.018,.14),(-.297,1.76,-.022,.162),
        (-.35,1.926,-.018,.146),(-.425,2.035,-.028,.116),(-.47,2.105,-.043,.108)
    ], .122, 1.92, 96, True)
    wood(node, [
        (-.338,1.812,-.018,.122),(-.245,1.884,-.009,.111),(-.161,1.928,-.002,.077),
        (-.105,1.94,0,.06),(-.045,1.94,0,.06),(.045,1.94,0,.06),(.105,1.94,0,.06),
        (.17,1.944,.004,.064),(.292,1.962,.023,.049),(.382,2.025,.016,.034)
    ], .063, 0, 48)
    wood(node, [(-.266,.954,.012,.104),(-.126,1.098,.023,.088),(-.004,1.136,.045,.064),(.102,1.163,.057,.058),(.175,1.27,.032,.039)], .056, 2.35, 40)
    wood(node, [(-.30,1.41,-.026,.092),(-.438,1.443,-.062,.085),(-.554,1.518,-.128,.054),(-.597,1.653,-.134,.031)], .042, 4.6, 32)


def build():
    root = Joint("Sentinel")
    tree = Joint("Rowan", root)
    rowan(tree)
    export(Path("modeling/owl/study.glb"), separate=True, reach=.055)


if __name__ == "__main__":
    build()
