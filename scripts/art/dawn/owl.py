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
    twist = angle + phase + 0.18 * sin(3.1 * length + phase) + 0.07 * sin(6.5 * length - 2 * angle)

    flutes = 10 if trunk else 6
    interrupt = 0.45 + 0.55 * sin(length * 3.8 + 2.0 * angle + phase) * cos(length * 1.9 - angle + 0.5)
    ridge = np.abs(sin(0.5 * flutes * twist + 0.45 * sin(2 * twist)))
    seam = ((1.0 - ridge) ** 2.6) * (0.40 + 0.60 * interrupt)
    furrow = (
        0.032 * sin(4 * twist + 0.5) * interrupt
        + 0.020 * sin(7 * twist - length * 4.8)
        - 0.095 * seam
        + 0.014 * sin(17 * angle + 0.8 * sin(length * 9 + sin(angle * 3)) + length * 2.2)
    )

    strength = np.ones_like(radius)
    if trunk:
        y = center[:, 1:2]
        taper_in = 1.0 - 0.07 * np.clip((-0.04 - y) / 0.08, 0.0, 1.0) ** 1.5
        # 4 strongly asymmetric curving buttress roots with broad organic webbing (no 5-spoke starfish)
        roots = [
            (2.08, 0.42, 0.42, -0.62),
            (0.32, 0.46, 0.36, 0.46),
            (-2.18, 0.44, 0.48, 0.54),
            (-0.78, 0.50, 0.22, -0.38),
        ]
        root_sum = np.zeros((len(center), faces))
        for heading, spread, reach, sweep in roots:
            w_ang = spread * (0.62 + 0.48 * np.clip(y + 0.02, 0.0, 0.7))
            lobe = exp((cos(angle - heading - sweep * np.maximum(y, -0.02)) - 1.0) / np.maximum(w_ang, 0.18) ** 2)
            spine = 0.18 * (lobe ** 2.4)
            height_env = exp(-np.maximum(y + 0.035, 0.0) * (3.9 + abs(sweep) * 1.6))
            arch = 1.0 - 0.18 * np.clip((-0.03 - y) / 0.09, 0.0, 1.0) ** 1.4
            root_sum += reach * (lobe + spine) * height_env * arch
        radius = radius * taper_in + root_sum
        strength = 0.72 + 0.28 * np.clip((y + 0.04) / 0.28, 0.0, 1.0)
    else:
        if phase == 0:
            strength = np.clip((abs(center[:, :1]) - 0.095) / 0.10, 0.22, 1.0)
        if flare > 0.0:
            near = exp(-np.maximum(length - trim_len, 0.0) / 0.14)
            radial_unit = right * cos(angle)[..., None] + normal * sin(angle)[..., None]
            down = np.clip(-radial_unit[..., 1], 0.0, 1.0) ** 1.2
            radius = radius * (1.0 + flare * near * (0.20 + 1.35 * down))

    radial = right * cos(angle)[..., None] + normal * sin(angle)[..., None]
    size = radius * (1.0 + strength * furrow)
    shell = center[:, None] + size[..., None] * radial

    tear = break_fn(angle)
    axis = (center[-1] - center[-2]) / np.linalg.norm(center[-1] - center[-2])
    tip_blend = np.clip(1.0 - (length[-1] - length) / max(split * 2.2, 0.08), 0.0, 1.0) ** 2
    shell = shell + (split * tear * tip_blend)[..., None] * axis

    pigment = blend("432e36", "8d593e", 0.48 + 0.25 * sin(5 * twist + 0.4) + 0.20 * cos(2 * twist + length * 3.8))
    pigment *= (1.0 - 0.36 * seam + 0.06 * sin(twist * (flutes * 2) + length * 2.2))[..., None]
    if trunk:
        pigment *= (0.64 + 0.36 * np.clip((y + 0.02) * 2.4, 0.0, 1.0))[..., None]
    else:
        pigment *= (0.91 + 0.09 * np.clip(length / 0.25, 0.0, 1.0))[..., None]

    # Crisp bark-rimmed flat-stepped oblique wood shear cap (closed to clean single center vertex in graft)
    peak_idx = int(np.argmax(tear[0]))
    peak_ang = float(angle[0, peak_idx])
    shard_dir = right[-1] * cos(peak_ang) + normal[-1] * sin(peak_ang)
    proj_s = np.sum(radial[-1] * shard_dir, axis=-1)
    t_min = float(np.min(tear[0]))
    t_mid = float(np.percentile(tear[0], 78))
    plane_h = t_min + (t_mid - t_min) * 0.5 * (proj_s + 1.0)

    scales = np.array([0.965, 0.92, 0.66, 0.36, 0.14])
    edge_w = np.array([0.98, 0.82, 0.24, 0.06, 0.0])
    drop = np.array([0.002, 0.016, 0.024, 0.026, 0.027])

    cap_rings = []
    for sc, ew, dp in zip(scales, edge_w, drop):
        pt_ring = center[-1] + radial[-1] * (size[-1, :, None] * sc)
        h_val = tear[0] * ew + plane_h * (1.0 - ew)
        step = 0.035 * np.tanh(3.0 * sin(proj_s * 9.0 + phase)) * (1.0 - ew) * sc
        pt_ring = pt_ring + axis * (split * (h_val - dp + step))[:, None]
        cap_rings.append(pt_ring)
    grain = np.stack(cap_rings, axis=0)

    end_palette = ["6c4432", "e0a962", "c8874b", "a36139", "83492f"]
    end_colors = np.array([rgb(c) for c in end_palette])[:, None]
    end_colors = end_colors * (0.95 + 0.07 * sin(11 * angle + phase))[..., None]

    limb_u = 0.0 if trunk else 1.0
    u_shell = np.full((len(center), faces), limb_u)
    v_shell = np.zeros((len(center), faces))
    u_cap = np.full((len(scales), faces), limb_u)
    v_cap = np.array([0.28, 0.92, 1.0, 1.0, 1.0])[:, None] * np.ones((1, faces))

    all_pts = np.vstack((shell, grain))
    all_cols = np.vstack((pigment, end_colors))
    all_u = np.vstack((u_shell, u_cap))
    all_v = np.vstack((v_shell, v_cap))
    skin(node, all_pts, all_cols, 0.5, all_u, all_v, caps=(0,))


def close_top_ring(points, faces, colors, uv, ring_ids):
    center_idx = len(points)
    center_pt = points[ring_ids].mean(axis=0)
    center_col = colors[ring_ids].mean(axis=0)
    center_uv = uv[ring_ids].mean(axis=0)
    cap = np.column_stack((ring_ids, np.full(len(ring_ids), center_idx), np.roll(ring_ids, -1)))
    points = np.vstack((points, center_pt))
    colors = np.vstack((colors, center_col))
    uv = np.vstack((uv, center_uv))
    faces = np.vstack((faces, cap))
    return points, faces, colors, uv


def graft(node):
    trunk, *arms = node.parts
    points, faces, colors = trunk
    uv = node.uv[0]

    # Close trunk bottom cleanly with center fan
    base = np.arange(96)
    center_base = np.array([points[:96, 0].mean(), -0.118, points[:96, 2].mean()])
    cap = np.column_stack((base, np.roll(base, -1), np.full(96, len(points))))
    faces = np.vstack((faces[~(faces < 96).all(axis=1)], cap))
    points = np.vstack((points, center_base))
    colors = np.vstack((colors, colors[:96].mean(axis=0)))
    uv = np.vstack((uv, [0.0, 0.0]))

    # Close trunk top fracture cap cleanly with single center vertex
    trunk_top_ring = np.arange(len(points) - 1 - 96, len(points) - 1)
    points, faces, colors, uv = close_top_ring(points, faces, colors, uv, trunk_top_ring)

    configs = [
        (41, 2, 6, 6, 1, 9),
        (25, 11, 2, 8, 1, 7),
        (33, 55, 2, 6, -1, 7),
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

        # Close branch tip fracture cap cleanly with single center vertex
        tip_ring = np.arange(len(points) - perimeter, len(points))
        points, faces, colors, uv = close_top_ring(points, faces, colors, uv, tip_ring)

        edges = np.vstack([np.roll(faces, k, axis=1)[:, :2] for k in range(3)])
        ring1 = np.unique(edges[np.isin(edges[:, 0], rim), 1])
        smooth_pos = np.unique(np.r_[rim, ring1, end, end + perimeter, end + 2 * perimeter])
        smooth_uv = np.unique(np.r_[rim, ring1, end, end + perimeter, end + 2 * perimeter, end + 3 * perimeter])

        for subset, passes, weight in ((smooth_pos, 9, 0.56), (smooth_uv, 10, 0.6)):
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
        primary = 1.25 * exp((cos(a - 2.95) - 1.0) / 0.13)
        secondary = 0.68 * exp((cos(a - 1.80) - 1.0) / 0.11)
        spur = 0.42 * exp((cos(a - 4.10) - 1.0) / 0.09)
        slope = 0.24 * cos(a - 2.65) + 0.07 * sin(5 * a + 0.6)
        return np.clip(primary + secondary + spur + slope + 0.04, -0.14, 1.48)

    def p_break(a):
        shard = 1.05 * exp((cos(a + 0.45) - 1.0) / 0.22)
        secondary = 0.36 * exp((cos(a - 0.95) - 1.0) / 0.14)
        slope = 0.26 * cos(a + 0.35) + 0.06 * sin(4 * a - 0.7)
        return np.clip(shard + secondary + slope + 0.03, -0.14, 1.30)

    def s_break(a):
        shard = 0.95 * exp((cos(a - 1.10) - 1.0) / 0.24)
        slope = 0.26 * cos(a - 1.05) + 0.07 * sin(3 * a + 1.3)
        return np.clip(shard + slope + 0.03, -0.12, 1.20)

    def k_break(a):
        shard = 1.02 * exp((cos(a + 1.85) - 1.0) / 0.19)
        slope = 0.28 * cos(a + 1.8) + 0.07 * sin(4 * a - 0.5)
        return np.clip(shard + slope + 0.03, -0.12, 1.24)

    # Monotonic upward taper and gentle 3D S-curve in X and Z (no straight vertical wall or lower waist)
    wood(node, [
        (-0.18, -0.115, -0.055, 0.262),
        (-0.18, -0.025, -0.052, 0.258),
        (-0.17, 0.12, -0.032, 0.232),
        (-0.155, 0.42, 0.022, 0.196),
        (-0.195, 0.72, 0.052, 0.176),
        (-0.255, 1.02, 0.045, 0.165),
        (-0.285, 1.25, 0.022, 0.155),
        (-0.285, 1.50, -0.008, 0.146),
        (-0.302, 1.74, -0.022, 0.138),
        (-0.338, 1.92, -0.024, 0.126),
        (-0.382, 2.04, -0.030, 0.110),
        (-0.415, 2.12, -0.038, 0.098),
    ], r6_break, 0.145, 1.92, 96, trunk=True)

    # Perch P with sweeping lower gusset collar, exact y=2.00 seat at x in [-0.085, 0.085], forward 3D tip sweep
    wood(node, [
        (-0.315, 1.66, -0.020, 0.138),
        (-0.225, 1.815, -0.012, 0.112),
        (-0.148, 1.908, -0.004, 0.078),
        (-0.088, 1.94, 0.0, 0.060),
        (-0.040, 1.94, 0.0, 0.060),
        (0.040, 1.94, 0.0, 0.060),
        (0.088, 1.94, 0.0, 0.060),
        (0.175, 1.948, 0.014, 0.058),
        (0.305, 1.982, 0.046, 0.042),
        (0.420, 2.042, 0.042, 0.026),
    ], p_break, 0.052, 0.0, 48, flare=0.42, trim_len=0.14)

    # Lower east-front sweeping limb S (stronger forward +Z 3D presence)
    wood(node, [
        (-0.255, 0.94, 0.040, 0.104),
        (-0.125, 1.06, 0.085, 0.082),
        (-0.005, 1.125, 0.142, 0.060),
        (0.105, 1.185, 0.205, 0.046),
        (0.195, 1.265, 0.245, 0.032),
    ], s_break, 0.040, 2.35, 40, flare=0.22, trim_len=0.12)

    # Shorter, thinner back-west opposing snag K (stronger -Z depth, distinct scale from S)
    wood(node, [
        (-0.295, 1.40, -0.015, 0.078),
        (-0.395, 1.475, -0.085, 0.062),
        (-0.475, 1.565, -0.165, 0.042),
        (-0.525, 1.655, -0.225, 0.028),
    ], k_break, 0.038, 4.6, 32, flare=0.16, trim_len=0.10)

    graft(node)


def build():
    root = Joint("Sentinel")
    tree = Joint("Rowan", root)
    rowan(tree)
    export(Path("modeling/owl/study.glb"), separate=True, reach=0.055)


if __name__ == "__main__":
    build()
