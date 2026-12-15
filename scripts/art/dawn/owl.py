from math import pi, tau
from pathlib import Path

import numpy as np
from numpy import cos, exp, sin

from .troll.sculpt import Joint, export, path_axes, rgb, sample


def blend(a, b, weight):
    a = rgb(a) if isinstance(a, str) else a
    b = rgb(b) if isinstance(b, str) else b
    return a + (b - a) * np.clip(weight, 0, 1)[..., None]


def skin(node, points, colors, style, u, v, reverse=False, caps=(0, -1)):
    node.strips(points, "ffffff", style, reverse=reverse, caps=caps)
    node.parts[-1][2][:, :3] = np.broadcast_to(colors, points.shape).reshape(-1, 3)
    node.uv.append(np.stack(np.broadcast_arrays(u, v), -1).reshape(-1, 2))


def wood(node, path, break_fn, split, phase, faces, trunk=False, flare=0.0, trim_len=0.0):
    stations = sample(path, 5, False)
    center = stations[:, :3]
    radius = stations[:, 3:4]
    if trunk:
        right = np.broadcast_to(np.array([1.0, 0.0, 0.0]), center.shape)[:, None]
        normal = np.broadcast_to(np.array([0.0, 0.0, 1.0]), center.shape)[:, None]
    else:
        right, normal = path_axes(center, False, (0, 0, 1))
        right, normal = right[:, None], normal[:, None]

    length = np.r_[0, np.cumsum(np.linalg.norm(np.diff(center, axis=0), axis=1))][:, None]
    angle = np.arange(faces)[None] * tau / faces
    twist = angle + phase + 0.20 * sin(3.5 * length + phase) + 0.08 * sin(7.0 * length - 2 * angle)

    flutes = 11 if trunk else 7
    interrupt = 0.55 + 0.45 * sin(length * 4.2 + 2.0 * angle + phase) * cos(length * 2.1 - angle)
    seam = ((0.5 + 0.5 * cos(flutes * twist + 0.8 * sin(3 * twist))) ** 3) * (0.45 + 0.55 * interrupt)
    furrow = (
        0.044 * sin(5 * twist) * interrupt
        + 0.025 * sin(8 * twist - length * 5.2)
        - 0.115 * seam
        + 0.018 * sin(19 * angle + 0.9 * sin(length * 11 + sin(angle * 3)) + length * 2.5)
    )

    strength = np.ones_like(radius)
    if trunk:
        y = center[:, 1:2]
        taper_in = 1.0 - 0.10 * np.clip((-0.035 - y) / 0.085, 0.0, 1.0) ** 1.6
        roots = [
            (1.18, 0.25, 0.42, 0.52),
            (0.14, 0.30, 0.34, -0.26),
            (-1.52, 0.34, 0.46, 0.36),
            (3.38, 0.26, 0.50, -0.24),
            (2.34, 0.21, 0.31, -0.44),
        ]
        root_sum = np.zeros((len(center), faces))
        for heading, spread, reach, sweep in roots:
            w_ang = spread * (0.58 + 0.52 * np.clip(y + 0.02, 0.0, 0.7))
            lobe = exp((cos(angle - heading - sweep * np.maximum(y, -0.02)) - 1.0) / np.maximum(w_ang, 0.14) ** 2)
            height_env = exp(-np.maximum(y + 0.03, 0.0) * (4.6 + abs(sweep) * 2.2))
            arch = 1.0 - 0.24 * np.clip((-0.025 - y) / 0.095, 0.0, 1.0) ** 1.5
            root_sum += reach * lobe * height_env * arch
        radius = radius * taper_in + root_sum
        strength = 0.65 + 0.35 * np.clip((y + 0.04) / 0.32, 0.0, 1.0)
    else:
        if phase == 0:
            strength = np.clip((abs(center[:, :1]) - 0.095) / 0.10, 0.18, 1.0)
        if flare > 0.0:
            near = exp(-np.maximum(length - trim_len, 0.0) / 0.14)
            # For path_axes with up=(0,0,1), right points downward (-Y) for +X limbs
            down = np.clip(-np.sum((right * cos(angle)[..., None] + normal * sin(angle)[..., None]) * np.array([0.0, 1.0, 0.0]), axis=-1), 0.0, 1.0) ** 1.3
            radius = radius * (1.0 + flare * near * (0.22 + 1.15 * down))

    radial = right * cos(angle)[..., None] + normal * sin(angle)[..., None]
    size = radius * (1.0 + strength * furrow)
    shell = center[:, None] + size[..., None] * radial

    tear = break_fn(angle)
    axis = (center[-1] - center[-2]) / np.linalg.norm(center[-1] - center[-2])
    tip_blend = np.clip(1.0 - (length[-1] - length) / max(split * 2.2, 0.08), 0.0, 1.0) ** 2
    shell = shell + (split * tear * tip_blend)[..., None] * axis

    pigment = blend("452f37", "8d5a40", 0.48 + 0.27 * sin(5 * twist + 0.4) + 0.21 * cos(2 * twist + length * 3.8))
    pigment *= (1.0 - 0.39 * seam + 0.065 * sin(twist * (flutes * 2) + length * 2.2))[..., None]
    if trunk:
        pigment *= (0.62 + 0.38 * np.clip((y + 0.02) * 2.4, 0.0, 1.0))[..., None]
    else:
        pigment *= (0.90 + 0.10 * np.clip(length / 0.25, 0.0, 1.0))[..., None]

    # Crisp stepped oblique fracture face (flat-stepped wood shear, no funnel dip)
    # Find dominant shard direction from break_fn to orient the shear plane
    peak_idx = int(np.argmax(tear[0]))
    peak_ang = float(angle[0, peak_idx])
    shard_dir = right[-1] * cos(peak_ang) + normal[-1] * sin(peak_ang)
    cross_dir = -right[-1] * sin(peak_ang) + normal[-1] * cos(peak_ang)
    proj_s = np.sum(radial[-1] * shard_dir, axis=-1)
    proj_x = np.sum(radial[-1] * cross_dir, axis=-1)
    mean_r = float(np.mean(size[-1]))

    t_max = float(np.max(tear[0]))
    t_min = float(np.min(tear[0]))
    plane_h = t_min + (t_max - t_min) * 0.5 * (proj_s + 1.0)

    scales = np.array([0.96, 0.78, 0.52, 0.26, 0.04])
    chord_pull = np.array([0.0, 0.08, 0.24, 0.52, 0.88])
    edge_weight = np.array([0.98, 0.55, 0.25, 0.10, 0.02])
    step_drop = np.array([0.004, 0.022, 0.032, 0.036, 0.038])

    cap_rings = []
    for sc, cp, ew, sd in zip(scales, chord_pull, edge_weight, step_drop):
        ring_vec = radial[-1] * (size[-1, :, None] * sc)
        chord_vec = shard_dir * (proj_s[:, None] * mean_r * 0.35) + cross_dir * (proj_x[:, None] * mean_r * 0.04)
        pt_ring = center[-1] + ring_vec * (1.0 - cp) + chord_vec * cp
        # Stepped fibrous shelves along shear slope
        h_val = tear[0] * ew + plane_h * (1.0 - ew)
        step = 0.055 * np.tanh(3.5 * sin(proj_s * 8.5 + phase)) * (1.0 - ew)
        pt_ring = pt_ring + axis * (split * (h_val - sd + step))[:, None]
        cap_rings.append(pt_ring)
    grain = np.stack(cap_rings, axis=0)

    end_palette = ["8a593d", "e8b46d", "cf8a4e", "a6613a", "7d452f"]
    end_colors = np.array([rgb(c) for c in end_palette])[:, None]
    end_colors = end_colors * (0.94 + 0.08 * sin(13 * angle + phase))[..., None]

    limb_u = 0.0 if trunk else 1.0
    u_shell = np.full((len(center), faces), limb_u)
    v_shell = np.zeros((len(center), faces))
    v_shell[-1] = 0.15
    u_cap = np.full((len(scales), faces), limb_u)
    v_cap = np.array([0.65, 0.98, 1.0, 1.0, 1.0])[:, None] * np.ones((1, faces))

    all_pts = np.vstack((shell, grain))
    all_cols = np.vstack((pigment, end_colors))
    all_u = np.vstack((u_shell, u_cap))
    all_v = np.vstack((v_shell, v_cap))
    skin(node, all_pts, all_cols, 0.5, all_u, all_v, caps=(0, -1))


def graft(node):
    trunk, *arms = node.parts
    points, faces, colors = trunk
    uv = node.uv[0]

    base = np.arange(96)
    center_base = np.array([points[:96, 0].mean(), -0.118, points[:96, 2].mean()])
    cap = np.column_stack((base, np.roll(base, -1), np.full(96, len(points))))
    faces = np.vstack((faces[~(faces < 96).all(axis=1)], cap))
    points = np.vstack((points, center_base))
    colors = np.vstack((colors, colors[:96].mean(axis=0)))
    uv = np.vstack((uv, [0.0, 0.0]))

    configs = [
        (42, 2, 5, 7, 1, 10),
        (25, 1, 2, 8, 1, 7),
        (33, 52, 2, 6, -1, 7),
    ]
    for (branch, triangles, tint), coords, (row, col, h, w, sign, trim) in zip(
        arms, node.uv[1:], configs, strict=True
    ):
        perimeter = 4 * (w + h)
        i = np.arange(perimeter)
        x = np.interp(i, [0, w, w + 2 * h, 3 * w + 2 * h, 3 * w + 4 * h, perimeter], [0, w, w, -w, -w, 0])
        y = np.interp(i, [0, w, w + 2 * h, 3 * w + 2 * h, 3 * w + 4 * h, perimeter], [-h, -h, h, h, -h, -h])
        rim = ((row + y * sign) * 96 + (col + x * sign) % 96).astype(int)
        inside = (abs(faces // 96 - row) < h) & (abs((faces - col + 48) % 96 - 48) < w)
        faces = faces[~inside.any(axis=1)]
        corners = np.where((abs(x) == w) & (abs(y) == h))[0]
        for corner in corners:
            a, b, c = rim[corner - 1 : corner + 2]
            faces = faces[~(np.isin(faces, [a, b, c]).all(axis=1))]

        start = trim * perimeter
        end = len(points) + i
        bridge = np.column_stack((rim, end, np.roll(rim, -1), np.roll(rim, -1), end, np.roll(end, -1)))
        faces = np.vstack((faces, bridge.reshape(-1, 3), triangles[(triangles >= start).all(axis=1)] + len(points) - start))
        points = np.vstack((points, branch[start:]))
        colors = np.vstack((colors, tint[start:]))
        uv = np.vstack((uv, coords[start:]))

        edges = np.vstack([np.roll(faces, k, axis=1)[:, :2] for k in range(3)])
        ring1 = np.unique(edges[np.isin(edges[:, 0], rim), 1])
        smooth_pos = np.unique(np.r_[rim, ring1, end, end + perimeter, end + 2 * perimeter])
        smooth_uv = np.unique(np.r_[rim, ring1, end, end + perimeter, end + 2 * perimeter, end + 3 * perimeter])

        for subset, passes, weight in ((smooth_pos, 8, 0.55), (smooth_uv, 10, 0.6)):
            a, b = edges[np.isin(edges[:, 0], subset)].T
            deg = np.bincount(a, minlength=len(points))
            targets = (points, colors) if subset is smooth_pos else (uv,)
            for values in targets:
                for _ in range(passes):
                    sums = np.zeros_like(values)
                    np.add.at(sums, a, values[b])
                    values[subset] = (1.0 - weight) * values[subset] + weight * sums[subset] / deg[subset, None]

    used, remap = np.unique(faces.ravel(), return_inverse=True)
    node.parts = [(points[used], remap.reshape(-1, 3), colors[used])]
    node.uv = [uv[used]]


def rowan(node):
    def r6_break(a):
        primary = 1.25 * exp((cos(a - 2.95) - 1.0) / 0.14)
        secondary = 0.72 * exp((cos(a - 1.85) - 1.0) / 0.11)
        spur = 0.45 * exp((cos(a - 4.05) - 1.0) / 0.10)
        slope = 0.25 * cos(a - 2.65) + 0.08 * sin(5 * a + 0.6)
        return np.clip(primary + secondary + spur + slope + 0.05, -0.14, 1.48)

    def p_break(a):
        shard = 1.15 * exp((cos(a + 0.40) - 1.0) / 0.22)
        secondary = 0.42 * exp((cos(a - 0.95) - 1.0) / 0.14)
        slope = 0.30 * cos(a + 0.35) + 0.08 * sin(4 * a - 0.7)
        return np.clip(shard + secondary + slope + 0.04, -0.16, 1.35)

    def s_break(a):
        shard = 1.02 * exp((cos(a - 1.15) - 1.0) / 0.24)
        slope = 0.30 * cos(a - 1.1) + 0.09 * sin(3 * a + 1.4)
        return np.clip(shard + slope + 0.03, -0.14, 1.25)

    def k_break(a):
        shard = 1.08 * exp((cos(a + 1.85) - 1.0) / 0.20)
        slope = 0.32 * cos(a + 1.8) + 0.09 * sin(4 * a - 0.5)
        return np.clip(shard + slope + 0.04, -0.14, 1.30)

    wood(node, [
        (-0.18, -0.115, -0.06, 0.255),
        (-0.18, -0.025, -0.06, 0.255),
        (-0.19, 0.11, -0.05, 0.228),
        (-0.16, 0.42, -0.04, 0.192),
        (-0.195, 0.71, -0.01, 0.168),
        (-0.275, 1.02, 0.015, 0.182),
        (-0.30, 1.22, 0.023, 0.161),
        (-0.272, 1.50, -0.018, 0.142),
        (-0.297, 1.75, -0.022, 0.164),
        (-0.34, 1.92, -0.018, 0.144),
        (-0.385, 2.04, -0.024, 0.114),
        (-0.415, 2.115, -0.032, 0.100),
    ], r6_break, 0.145, 1.92, 96, trunk=True)

    wood(node, [
        (-0.34, 1.73, -0.018, 0.134),
        (-0.245, 1.845, -0.010, 0.112),
        (-0.16, 1.92, -0.002, 0.078),
        (-0.10, 1.94, 0.0, 0.06),
        (-0.045, 1.94, 0.0, 0.06),
        (0.045, 1.94, 0.0, 0.06),
        (0.10, 1.94, 0.0, 0.06),
        (0.175, 1.946, 0.005, 0.061),
        (0.30, 1.975, 0.018, 0.045),
        (0.415, 2.035, 0.014, 0.028),
    ], p_break, 0.058, 0.0, 48, flare=0.34, trim_len=0.14)

    wood(node, [
        (-0.265, 0.94, 0.012, 0.105),
        (-0.13, 1.075, 0.024, 0.086),
        (-0.01, 1.135, 0.042, 0.062),
        (0.10, 1.185, 0.068, 0.050),
        (0.18, 1.265, 0.082, 0.036),
    ], s_break, 0.042, 2.35, 40, flare=0.18, trim_len=0.12)

    wood(node, [
        (-0.30, 1.39, -0.024, 0.094),
        (-0.43, 1.445, -0.056, 0.082),
        (-0.52, 1.525, -0.092, 0.056),
        (-0.59, 1.62, -0.125, 0.040),
    ], k_break, 0.046, 4.6, 32, flare=0.18, trim_len=0.12)

    graft(node)


def build():
    root = Joint("Sentinel")
    tree = Joint("Rowan", root)
    rowan(tree)
    export(Path("modeling/owl/study.glb"), separate=True, reach=0.055)


if __name__ == "__main__":
    build()
