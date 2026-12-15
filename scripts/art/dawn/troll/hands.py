from math import cos, sin, tau

import numpy as np
from kin import PLANS
from palette import BOG, CRAG, ELDER, NAIL, SKIN, SKIN_TONE
from sculpt import Joint, rgb, rounded, unit


def nail(hand, center, axis, outward, radius, length):
    lateral = unit(np.cross(outward, axis))
    phase = np.arange(12)[:, None] * tau / 12
    cross = rounded(np.cos(phase), 0.48) * lateral * radius * 0.796 + rounded(np.sin(phase), 0.49) * axis * length
    plate = np.array([center + cross * scale + outward * radius * depth for scale, depth in ((0.93, 0.558), (1, 0.91), (0.93, 1.009), (0.81, 1.068), (0.03, 1.101))])
    hand.strips(plate, "ae9a77", NAIL)
    colors = hand.parts[-1][2].reshape((-1, 12, 4))
    colors[:2, :, :3] *= 0.648
    colors[2:4, 2:5, :3] = rgb("c3ad89")


def thumb(hand, side, grip, carrying):
    turn = grip / 3
    points = np.array(
        [
            (-0.114, -0.065, 0.01),
            (-0.236, -0.141, -0.026),
            (-0.324, -0.214, -0.089),
            (-0.415 + 0.087 * turn, -0.265, -0.164),
            (-0.476 + 0.176 * turn, -0.341, -0.221),
            (-0.504 + 0.253 * turn, -0.418, -0.237),
            (-0.502 + 0.308 * turn, -0.465, -0.24),
            (-0.481 + 0.392 * turn, -0.527, -0.238),
            (-0.452 + 0.428 * turn, -0.562, -0.229),
            (-0.424 + 0.447 * turn, -0.578, -0.218),
        ]
    )
    if carrying:
        points[3:] = [
            (-0.388, -0.212, -0.213),
            (-0.352, -0.201, -0.312),
            (-0.29, -0.224, -0.384),
            (-0.201, -0.198, -0.412),
            (-0.12, -0.156, -0.431),
            (-0.058, -0.155, -0.435),
            (-0.02, -0.166, -0.442),
        ]
    points[:, 0] *= side
    width = np.array([0.136, 0.174, 0.159, 0.119, 0.122, 0.103, 0.112, 0.101, 0.082, 0.021])
    axis = unit(np.gradient(points, axis=0))
    normal_hint = np.array([-side, 0.08, 0.23 - 0.8 * turn])
    lateral = unit(np.cross(normal_hint, axis))
    normals = unit(np.cross(axis, lateral))
    phase = np.arange(10)[None, :, None] * tau / 10
    section = lateral[:, None, :] * rounded(np.cos(phase), 0.777) + normals[:, None, :] * rounded(np.sin(phase), 0.698)
    hand.strips(points[:, None, :] + section * width[:, None, None], SKIN_TONE, SKIN, reverse=True, shade=np.array([0.7, 0.86, 1, 0.91, 1, 0.91, 1.1, 0.98, 0.89, 0.73])[:, None])
    nail(hand, points[7], axis[7], normals[7], 0.102, 0.079)


def hand_scale(kind):
    return np.prod([PLANS[kind][joint] for joint in ("Body", "Arm", "Fore", "Hand")], axis=0)


def fingers(hand, side, grip, kind):
    knotted = kind != BOG
    carrying = knotted and side < 0 and grip == 2
    if carrying:
        scale = hand_scale(kind)
    sections = np.array(
        [
            (0.247, 0.016, 0.018, -0.003),
            (0.19, 0.168, 0.143, -0.016),
            (0.094, 0.242, 0.212, -0.016),
            (0.012, 0.25, 0.219, -0.013),
            (-0.119, 0.303, 0.181, -0.011),
            (-0.238, 0.371, 0.181, 0.001),
            (-0.331, 0.404, 0.159, 0.014),
            (-0.393, 0.401, 0.143, 0.018),
        ]
    )
    phase = np.arange(32) * tau / 32
    palm = []
    for level, width, depth, forward in sections:
        edge = rounded(np.cos(phase), 0.742)
        ridge = np.maximum(np.sin(phase), 0) ** 0.31 * np.sin(phase * 4) ** 2
        knuckles = ridge * max(0.0, -0.073 * (level + 0.068))
        palm.append(np.stack([width * edge * side, level + 0.049 * edge**2, forward + depth * rounded(np.sin(phase), 0.78) + knuckles], axis=1))
    columns = np.arange(17) / 16
    lanes = columns * 2 - 1
    web = []
    for index in range(32):
        column = abs(16 - index)
        lane = lanes[column]
        height = -0.466 + 0.056 * lane * lane + 0.016 * lane + 0.022 * cos(column * tau / 4)
        depth = (0.048 + 0.088 * abs(sin(column * tau / 8))) if column not in (0, 16) else 0.0
        forward = 0.023 + 0.031 * lane * lane + depth * (1 if index <= 16 else -1)
        web.append([0.404 * side * lane, height, forward])
    web = np.array(web)
    if carrying and kind == CRAG:
        for index, bend in enumerate((0.23, 0.62, 1)):
            edge = palm[index - 3]
            edge[:, 0] *= 1 - 0.194 * bend
            edge[:, 1] += 0.062 * bend
            edge[:, 2] -= 0.093 * bend
        web[:, 0] *= 0.333 / (0.404 * scale[0])
        web[:, 1] = -0.371 / scale[1] + (web[:, 1] + 0.458) * 0.34
        web[:, 2] = -0.118 / scale[2] + (web[:, 2] - 0.033) * 0.64
    palm.append(web)
    hand.strips(np.array(palm), SKIN_TONE, SKIN, reverse=side > 0)
    for digit in range(4):
        start = digit * 4
        center = web[start + 2].copy()
        center[2] = (web[start + 2, 2] + web[-start - 2, 2]) * 0.5
        right = (web[start] + web[-start]) * 0.5
        left = (web[start + 4] + web[-start - 4]) * 0.5
        root = np.array([right, *web[start : start + 5], left, *web[(-(start + np.arange(5)[::-1])) % 32]])
        width = (0.088, 0.103, 0.104, 0.099)[digit]
        length = (0.428, 0.535, 0.593, 0.556)[digit]
        bend = (1.174, 1.08, 1.00, 0.904)[digit]
        curl = np.array([(-0.25, 0.04, 0.37), (0.17, 0.655, 1.014), (0.589, 1.506, 2.284), (1.095, 2.46, 3.396)][grip]) * bend
        splay = (1.5 - digit) * (0.179, 0.072, 0.012, -0.017)[grip]
        phase = np.arange(12)[:, None] * tau / 12
        rows = [root]
        angles = (curl[0] * 0.59, curl[0], curl[0], curl[0], (curl[0] + curl[1]) * 0.5, curl[1], curl[1], (curl[1] + curl[2]) * 0.5, curl[2], curl[2], curl[2], curl[2])
        sizes = (1.096, 1.009, 0.877, 0.937, 1.026, 0.941, 0.804, 0.84, 0.824, 0.781, 0.614, 0.071)
        last = 0
        for index, progress in enumerate((0.051, 0.15, 0.325, 0.396, 0.489, 0.576, 0.676, 0.745, 0.815, 0.929, 0.984, 1.018)):
            radius = width * sizes[index]
            if carrying:
                angle = (-0.08, 0.34, 0.78, 1.24, 1.7, 2.19, 2.71, 3.19, 3.67, 4.12, 4.54, 4.82)[index]
                angle += (-0.13, 0.07, -0.24, -0.61)[digit] * progress
                normal = np.array([0, -sin(angle), cos(angle)]) / scale
                axis = np.array([0, -cos(angle), -sin(angle)]) / scale
                center = np.array([(digit - 1.5) * 0.166, -0.461, -0.267]) / scale + normal * (0.067 + radius)
                lateral = np.array([side, 0, 0])
            else:
                angle = angles[index]
                lateral = np.array([side * cos(splay), sin(splay), 0])
                down = np.array([side * sin(splay), -cos(splay), 0])
                axis = down * cos(angle) - np.array([0, 0, sin(angle)])
                normal = down * sin(angle) + np.array([0, 0, cos(angle)])
                center += axis * length * (progress - last)
            ring = lateral * rounded(np.cos(phase), 0.71) * 0.931 + normal * rounded(np.sin(phase), 0.685)
            rows.append(center + ring * radius)
            last = progress
            if carrying and index == 9:
                nail(hand, center, axis, normal, radius * 1.085, length * 0.127)
            elif not carrying and index == 8:
                nail(hand, center + axis * length * 0.012, axis, normal, radius, length * 0.145)
            if knotted and not (carrying and index >= 8):
                ridge = np.maximum(0, np.sin(phase)) ** 3
                swelling = 0.27 if index in (1, 5) else 0.07
                rows[-1] += normal * radius * ridge * (swelling + 0.06 * np.sin(phase * 5 + digit + side))
        hand.strips(np.array(rows), SKIN_TONE, SKIN, reverse=side > 0, shade=np.array([1.0, 1, 0.96, 0.89, 0.961, 1.086, 0.99, 0.943, 1.0, 0.946, 0.91, 0.9, 0.893])[:, None])
        tone = hand.parts[-1][2].reshape((-1, 12, 4))
        tone[1, 2:5, :3] *= 1.16
        tone[4, 2:5, :3] *= 0.786
        tone[5, 2:5, :3] *= 1.148
        tone[7, 2:5, :3] *= 0.8
    thumb(hand, side, grip, carrying)
    if carrying:
        for vertices, _, _ in hand.parts[-2:]:
            vertices *= hand_scale(ELDER) / scale


def sculpt_hand(tag, forearm, side, kind):
    hand = Joint("Hand" + tag, forearm, (0, -0.959, 0))
    fingers(hand, side, 1, kind)
    for grip, label in ((0, "Open"), (2, "Hook"), (3, "Fist")):
        hand.pose(label, fingers, side, grip, kind)
