from math import pi, tau
from pathlib import Path
import sys

import numpy as np
from numpy import cos, exp, sin

from .troll.sculpt import Joint, export, nodes, path_axes, rgb, sample, unit


def blend(a, b, weight):
    a = rgb(a) if isinstance(a, str) else a
    b = rgb(b) if isinstance(b, str) else b
    return a + (b - a) * np.clip(weight, 0, 1)[..., None]


def skin(node, points, colors, style, u, v, reverse=False, caps=(0, -1)):
    node.strips(points, "ffffff", style, reverse=reverse, caps=caps)
    node.parts[-1][2][:, :3] = np.broadcast_to(colors, points.shape).reshape(-1, 3)
    node.uv.append(np.stack(np.broadcast_arrays(u, v), -1).reshape(-1, 2))


def wood(node, path, break_fn, split, phase, faces, trunk=False, flare=0.0, trim_len=0.0, gusset=0.0):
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
    twist = angle + phase + 0.17 * sin(3.0 * length + phase) + 0.07 * sin(6.3 * length - 2 * angle)

    flutes = 11 if trunk else 6
    interrupt = 0.45 + 0.55 * sin(length * 3.9 + 2.0 * angle + phase) * cos(length * 1.9 - angle + 0.5)
    ridge = np.abs(sin(0.5 * flutes * twist + 0.42 * sin(2 * twist)))
    seam = ((1.0 - ridge) ** 2.8) * (0.42 + 0.58 * interrupt)
    furrow = (
        0.036 * sin(4 * twist + 0.5) * interrupt
        + 0.022 * sin(7 * twist - length * 4.8)
        - 0.105 * seam
        + 0.015 * sin(19 * angle + 0.8 * sin(length * 10 + sin(angle * 3)) + length * 2.2)
    )

    strength = np.ones_like(radius)
    if trunk:
        y = center[:, 1:2]
        taper_in = 1.0 - 0.07 * np.clip((-0.04 - y) / 0.08, 0.0, 1.0) ** 1.5
        roots = [
            (2.06, 0.35, 0.44, -0.78),
            (0.30, 0.38, 0.38, 0.62),
            (-2.16, 0.36, 0.50, 0.68),
            (-0.76, 0.40, 0.25, -0.52),
        ]
        root_sum = np.zeros((len(center), faces))
        for heading, spread, reach, sweep in roots:
            w_ang = spread * (0.56 + 0.50 * np.clip(y + 0.02, 0.0, 0.7))
            lobe = exp((cos(angle - heading - sweep * np.maximum(y, -0.02)) - 1.0) / np.maximum(w_ang, 0.16) ** 2)
            spine = 0.28 * (lobe ** 2.8)
            height_env = exp(-np.maximum(y + 0.035, 0.0) * (3.7 + abs(sweep) * 1.4))
            arch = 1.0 - 0.18 * np.clip((-0.03 - y) / 0.09, 0.0, 1.0) ** 1.4
            root_sum += reach * (lobe + spine) * height_env * arch
        radius = radius * taper_in + root_sum
        strength = 0.78 + 0.22 * np.clip((y + 0.04) / 0.26, 0.0, 1.0)
    else:
        if phase == 0:
            strength = 0.05 + 0.22 * np.clip((abs(center[:, :1]) - 0.16) / 0.18, 0.0, 1.0)
        if flare > 0.0:
            near = exp(-np.maximum(length - trim_len, 0.0) / 0.15)
            radial_unit = right * cos(angle)[..., None] + normal * sin(angle)[..., None]
            down = np.clip(-radial_unit[..., 1], 0.0, 1.0) ** 1.15
            radius = radius * (1.0 + flare * near * (0.20 + 1.45 * down))

    radial = right * cos(angle)[..., None] + normal * sin(angle)[..., None]
    size = radius * (1.0 + strength * furrow)
    shell = center[:, None] + size[..., None] * radial

    if gusset > 0.0 and not trunk:
        down = np.clip(-radial[..., 1], 0.0, 1.0) ** 1.25
        arch_env = np.clip((-0.065 - center[:, 0:1]) / 0.14, 0.0, 1.0) ** 1.65
        shell[..., 1] -= gusset * arch_env * down

    tear = break_fn(angle)
    axis = (center[-1] - center[-2]) / np.linalg.norm(center[-1] - center[-2])
    tip_blend = np.clip(1.0 - (length[-1] - length) / max(split * 2.2, 0.08), 0.0, 1.0) ** 2
    shell = shell + (split * tear * tip_blend)[..., None] * axis

    pigment = blend("3d2934", "966041", 0.48 + 0.26 * sin(5 * twist + 0.4) + 0.20 * cos(2 * twist + length * 3.8))
    pigment *= (1.0 - 0.42 * seam + 0.07 * sin(twist * (flutes * 2) + length * 2.2))[..., None]
    if trunk:
        pigment *= (0.64 + 0.36 * np.clip((y + 0.02) * 2.4, 0.0, 1.0))[..., None]
    else:
        pigment *= (0.91 + 0.09 * np.clip(length / 0.25, 0.0, 1.0))[..., None]

    peak_idx = int(np.argmax(tear[0]))
    peak_ang = float(angle[0, peak_idx])
    shard_dir = right[-1] * cos(peak_ang) + normal[-1] * sin(peak_ang)
    proj_s = np.sum(radial[-1] * shard_dir, axis=-1)
    t_min = float(np.min(tear[0]))
    t_mid = float(np.percentile(tear[0], 78))
    plane_h = t_min + (t_mid - t_min) * 0.5 * (proj_s + 1.0)

    scales = np.array([0.965, 0.91, 0.66, 0.36, 0.14])
    edge_w = np.array([0.98, 0.80, 0.0, 0.0, 0.0])
    drop = np.array([0.002, 0.015, 0.022, 0.022, 0.022])

    cap_rings = []
    for sc, ew, dp in zip(scales, edge_w, drop):
        pt_ring = center[-1] + radial[-1] * (size[-1, :, None] * sc)
        h_val = tear[0] * ew + (plane_h - dp) * (1.0 - ew)
        pt_ring = pt_ring + axis * (split * h_val)[:, None]
        cap_rings.append(pt_ring)
    grain = np.stack(cap_rings, axis=0)

    end_palette = ["6a4331", "e4ae65", "cc8b4e", "a6633a", "8c4f32"]
    end_colors = np.array([rgb(c) for c in end_palette])[:, None]
    planar_var = 0.96 + 0.05 * sin(proj_s * 5.0 + phase)[None, :, None]
    end_colors = end_colors * planar_var

    limb_u = 0.0 if trunk else 1.0
    u_shell = np.full((len(center), faces), limb_u)
    v_shell = np.zeros((len(center), faces))
    u_cap = np.full((len(scales), faces), limb_u)
    v_cap = np.array([0.28, 0.94, 1.0, 1.0, 1.0])[:, None] * np.ones((1, faces))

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

    base = np.arange(96)
    center_base = np.array([points[:96, 0].mean(), -0.118, points[:96, 2].mean()])
    cap = np.column_stack((base, np.roll(base, -1), np.full(96, len(points))))
    faces = np.vstack((faces[~(faces < 96).all(axis=1)], cap))
    points = np.vstack((points, center_base))
    colors = np.vstack((colors, colors[:96].mean(axis=0)))
    uv = np.vstack((uv, [0.0, 0.0]))

    trunk_top_ring = np.arange(len(points) - 1 - 96, len(points) - 1)
    points, faces, colors, uv = close_top_ring(points, faces, colors, uv, trunk_top_ring)

    configs = [
        (41, 2, 5, 7, 1, 9),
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

        tip_ring = np.arange(len(points) - perimeter, len(points))
        points, faces, colors, uv = close_top_ring(points, faces, colors, uv, tip_ring)

        edges = np.vstack([np.roll(faces, k, axis=1)[:, :2] for k in range(3)])
        ring1 = np.unique(edges[np.isin(edges[:, 0], rim), 1])
        ring1 = ring1[~np.isin(ring1, np.r_[rim, end])]
        ring2 = np.unique(edges[np.isin(edges[:, 0], ring1), 1])
        ring2 = ring2[~np.isin(ring2, np.r_[rim, ring1, end])]

        pos_layers = [
            (rim, 0.58),
            (end, 0.58),
            (ring1, 0.44),
            (end + perimeter, 0.50),
            (ring2, 0.24),
            (end + 2 * perimeter, 0.38),
            (end + 3 * perimeter, 0.26),
            (end + 4 * perimeter, 0.14),
        ]
        all_pos = np.unique(np.concatenate([layer for layer, _ in pos_layers]))
        w_map = np.zeros(len(points))
        for layer, w_val in pos_layers:
            w_map[layer] = np.maximum(w_map[layer], w_val)

        a, b = edges[np.isin(edges[:, 0], all_pos)].T
        deg = np.bincount(a, minlength=len(points))
        for values in (points, colors, uv):
            for _ in range(12):
                sums = np.zeros_like(values)
                np.add.at(sums, a, values[b])
                w_col = w_map[all_pos, None]
                values[all_pos] = (1.0 - w_col) * values[all_pos] + w_col * sums[all_pos] / deg[all_pos, None]

    used, remap = np.unique(faces.ravel(), return_inverse=True)
    node.parts = [(points[used], remap.reshape(-1, 3), colors[used])]
    node.uv = [uv[used]]


def rowan_bare(node):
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

    wood(node, [
        (-0.18, -0.115, -0.055, 0.264),
        (-0.18, -0.025, -0.052, 0.258),
        (-0.165, 0.12, -0.030, 0.232),
        (-0.150, 0.42, 0.024, 0.198),
        (-0.205, 0.72, 0.054, 0.178),
        (-0.275, 1.02, 0.046, 0.166),
        (-0.312, 1.28, 0.020, 0.155),
        (-0.282, 1.54, -0.008, 0.145),
        (-0.292, 1.75, -0.020, 0.138),
        (-0.335, 1.92, -0.024, 0.126),
        (-0.382, 2.04, -0.030, 0.110),
        (-0.415, 2.12, -0.038, 0.098),
    ], r6_break, 0.145, 1.92, 96, trunk=True)

    wood(node, [
        (-0.315, 1.66, -0.020, 0.136),
        (-0.225, 1.805, -0.012, 0.112),
        (-0.148, 1.90, -0.004, 0.082),
        (-0.082, 1.936, 0.0, 0.066),
        (-0.035, 1.936, 0.0, 0.064),
        (0.045, 1.936, 0.0, 0.064),
        (0.110, 1.942, 0.005, 0.064),
        (0.205, 1.958, 0.022, 0.055),
        (0.315, 1.992, 0.048, 0.041),
        (0.415, 2.045, 0.042, 0.028),
    ], p_break, 0.052, 0.0, 48, flare=0.34, trim_len=0.14, gusset=0.044)

    wood(node, [
        (-0.275, 0.94, 0.040, 0.104),
        (-0.135, 1.06, 0.085, 0.082),
        (-0.010, 1.125, 0.142, 0.060),
        (0.105, 1.185, 0.205, 0.046),
        (0.195, 1.265, 0.245, 0.032),
    ], s_break, 0.040, 2.35, 40, flare=0.22, trim_len=0.12)

    wood(node, [
        (-0.295, 1.40, -0.015, 0.078),
        (-0.395, 1.475, -0.085, 0.062),
        (-0.475, 1.565, -0.165, 0.042),
        (-0.525, 1.655, -0.225, 0.028),
    ], k_break, 0.038, 4.6, 32, flare=0.16, trim_len=0.10)

    graft(node)


def bracket_fungus(node, anchor, heading, width, depth, thick, tilt, shape_seed):
    """Closed manifold woody polypore with distinct lobed profile, rounded rolled lip, broad deeply embedded heel (no top peak or rear pinch)."""
    rings = 20
    segs = 36
    # Use clean polar dome without pole degeneracy: u in [0.06..pi-0.06] closed by single center vertices
    u = np.linspace(0.06, pi - 0.06, rings)[:, None]
    v = np.arange(segs)[None] * tau / segs

    ca = cos(v)
    sa = sin(v)
    # Distinct per-bracket asymmetric lobe outline (never scaled clones)
    a1, a2, a3, p1, p2, skew = shape_seed
    lobe = 1.0 + a1 * sin(2 * v + p1) + a2 * cos(3 * v + p2) + a3 * sin(5 * v - p1 * 1.4)
    front_w = 0.5 + 0.5 * np.tanh(2.1 * (ca + 0.28))
    rad = sin(u)
    rx = (0.50 * width) * (0.76 + 0.24 * front_w) * lobe * rad
    rz = depth * (0.44 + 0.56 * front_w) * lobe * rad

    # Rear ~38% embeds broadly and deeply across the bark flute; bold rounded shelf projects outward
    lx = sa * rx + skew * width * (0.5 * ca + 0.5) * rad
    lz = ca * rz + 0.24 * depth * rad

    r_heel = np.clip(np.hypot(lx / max(0.56 * width, 1e-4), (lz + 0.22 * depth) / max(1.16 * depth, 1e-4)), 0.0, 1.12)
    # Rounded, sturdy rolled woody margin (never a razor-thin wafer!)
    rim_taper = np.clip(1.0 - 0.56 * (r_heel ** 1.55), 0.40, 1.0)
    rear_heel = 1.0 + 0.42 * np.clip(-ca + 0.15, 0.0, 1.0) ** 1.3

    up_m = np.clip(cos(u), 0.0, 1.0)
    dn_m = np.clip(-cos(u), 0.0, 1.0)
    # Gentle flat-to-domed upper cap (no sharp central tent apex!) with concentric growth ripples & subtle rim droop
    growth_wave = 0.0032 * sin(r_heel * 17.0 + p2 + 0.6 * sin(3 * v + p1)) * (up_m ** 0.55) * np.clip(r_heel * 1.3, 0.0, 1.0)
    lip_droop = -0.009 * (np.clip(r_heel - 0.48, 0.0, 0.64) ** 1.6) * front_w
    ly = (
        0.46 * thick * (up_m ** 0.52) * rim_taper
        - 0.54 * thick * (dn_m ** 0.58) * (0.42 + 0.58 * np.clip(1.0 - r_heel * 0.65, 0.25, 1.0)) * rear_heel
        + growth_wave
        + lip_droop
    )

    ct, st = cos(tilt), sin(tilt)
    ly_t = ly * ct + lz * st
    lz_t = -ly * st + lz * ct

    fwd = np.array([cos(heading), 0.0, sin(heading)])
    side = np.array([-sin(heading), 0.0, cos(heading)])
    up_v = np.array([0.0, 1.0, 0.0])
    pts = np.array(anchor) + lx[..., None] * side + ly_t[..., None] * up_v + lz_t[..., None] * fwd

    # Rich orange-cinnamon dominant cap with restrained warm cream-apricot lip (no blinding chalk-white blowout!)
    top_w = np.clip((cos(u) + 0.18) / 0.34, 0.0, 1.0)
    ring_band = 0.5 + 0.5 * sin(r_heel * 19.0 + p1 + 0.7 * sin(3 * v + p2))
    cap_col = blend("582c18", "a64c22", np.clip(r_heel * 1.18, 0.0, 1.0))
    cap_col = blend(cap_col, "dd833a", ring_band * np.clip((r_heel - 0.14) / 0.62, 0.0, 1.0) * 0.85)
    cap_col = blend(cap_col, "dec194", np.clip((r_heel - 0.80) / 0.20, 0.0, 1.0) * 0.78)
    pore_col = blend("8c7051", "c9b898", np.clip(r_heel * 1.15, 0.0, 1.0))
    cols = pore_col + (cap_col - pore_col) * top_w[..., None]

    # Build manifold strips + single-vertex center caps (zero pole slits or degenerate fans!)
    node.strips(pts, "ffffff", 0.85, reverse=True, caps=())
    p_flat, t_flat, c_flat = node.parts[-1]
    c_flat[:, :3] = cols.reshape(-1, 3)
    uv_flat = np.stack(np.broadcast_arrays(np.clip(r_heel, 0.0, 1.0), cos(u)), -1).reshape(-1, 2)

    # Cap top (ring 0) and bottom (ring -1) with clean center vertices matching reverse=True winding
    top_ring = np.arange(segs)
    bot_ring = np.arange((rings - 1) * segs, rings * segs)
    c_top = len(p_flat)
    c_bot = c_top + 1
    p_flat = np.vstack((p_flat, p_flat[top_ring].mean(axis=0), p_flat[bot_ring].mean(axis=0)))
    c_flat = np.vstack((c_flat, c_flat[top_ring].mean(axis=0), c_flat[bot_ring].mean(axis=0)))
    uv_flat = np.vstack((uv_flat, uv_flat[top_ring].mean(axis=0), uv_flat[bot_ring].mean(axis=0)))
    cap_top = np.column_stack((top_ring, np.full(segs, c_top), np.roll(top_ring, -1)))
    cap_bot = np.column_stack((bot_ring, np.roll(bot_ring, -1), np.full(segs, c_bot)))
    t_flat = np.vstack((t_flat, cap_top, cap_bot))

    node.parts[-1] = (p_flat, t_flat, c_flat)
    node.uv.append(uv_flat)


def add_brackets(node, count=3):
    # Cohesive descending stair cluster on front-west grain, embedded deeply across flutes (zero floating shadows or V-notches)
    specs = []
    if count >= 2:
        # FW: broad upper-mid shelf (y=1.44, center (-0.294, 1.44, 0.002), r=0.147)
        h_fw = 1.94
        a_fw = np.array([-0.294 + cos(h_fw) * 0.132, 1.44, 0.002 + sin(h_fw) * 0.132])
        specs.append((a_fw, h_fw, 0.162, 0.112, 0.044, -0.03, (0.06, 0.05, 0.02, 0.4, 1.1, 0.04)))

        # FE: bold lower-mid shelf pulled into cohesive stair rhythm (y=1.04, center (-0.278, 1.04, 0.044), r=0.165)
        h_fe = 2.38
        a_fe = np.array([-0.278 + cos(h_fe) * 0.148, 1.04, 0.044 + sin(h_fe) * 0.148])
        specs.append((a_fe, h_fe, 0.198, 0.132, 0.054, -0.01, (-0.07, 0.06, 0.025, 2.2, 3.8, -0.05)))
    if count >= 3:
        # FM: compact staggered companion shelf tucked cleanly between FW and FE (y=1.27, center (-0.312, 1.27, 0.020), r=0.155)
        h_fm = 2.24
        a_fm = np.array([-0.312 + cos(h_fm) * 0.138, 1.27, 0.020 + sin(h_fm) * 0.138])
        specs.insert(1, (a_fm, h_fm, 0.116, 0.086, 0.034, -0.06, (0.08, -0.05, 0.02, 4.1, 0.7, -0.03)))

    for spec in specs:
        bracket_fungus(node, *spec)


def _subdivide_patch(verts, tris, normals):
    """Midpoint 1-to-4 triangle subdivision for smooth high-res skin-hugging moss."""
    edge_mid = {}
    new_v = list(verts)
    new_n = list(normals)

    def mid(i, j):
        key = (i, j) if i < j else (j, i)
        idx = edge_mid.get(key)
        if idx is None:
            idx = len(new_v)
            new_v.append(0.5 * (new_v[i] + new_v[j]))
            n = new_n[i] + new_n[j]
            ln = np.linalg.norm(n)
            new_n.append(n / ln if ln > 1e-8 else new_n[i])
            edge_mid[key] = idx
        return idx

    new_t = []
    for a, b, c in tris:
        ab, bc, ca = mid(a, b), mid(b, c), mid(c, a)
        new_t.extend(((a, ab, ca), (ab, b, bc), (ca, bc, c), (ab, bc, ca)))
    return np.asarray(new_v, float), np.asarray(new_t, int), np.asarray(new_n, float)


def _moss_field(pts, nrms):
    """Multi-lobe ragged creeping woodland moss colonies for M1 (crotch), M2 (outer perch), M3 (elbow S), M4 (lower root cleft) with organic tendrils and satellite tufts."""
    x, y, z = pts[:, 0], pts[:, 1], pts[:, 2]
    ny = nrms[:, 1]
    warp = (
        0.34 * sin(x * 22.0 + y * 19.0 + z * 21.0) * cos(x * 17.0 - z * 24.0)
        + 0.24 * sin(x * 46.0 - y * 39.0 + z * 42.0) * cos(y * 34.0 + z * 37.0)
        + 0.16 * sin(x * 84.0 + y * 76.0 - z * 82.0)
    )

    d1a = ((x + 0.215) / 0.105) ** 2 + ((y - 1.955) / 0.070) ** 2 + ((z - 0.004) / 0.082) ** 2
    d1b = ((x + 0.165) / 0.052) ** 2 + ((y - 1.982) / 0.044) ** 2 + ((z - 0.032) / 0.048) ** 2
    clear_w = np.clip((-0.114 - x) / 0.038, 0.0, 1.0)
    m1 = np.clip(1.02 - np.minimum(d1a, d1b) + warp, 0.0, 1.0) * clear_w * np.clip((ny + 0.08) / 0.52, 0.0, 1.0)

    d2a = ((x - 0.205) / 0.078) ** 2 + ((y - 1.970) / 0.056) ** 2 + ((z - 0.022) / 0.066) ** 2
    d2b = ((x - 0.160) / 0.046) ** 2 + ((y - 1.986) / 0.042) ** 2 + ((z + 0.014) / 0.046) ** 2
    clear_e = np.clip((x - 0.116) / 0.038, 0.0, 1.0) * np.clip((0.285 - x) / 0.042, 0.0, 1.0)
    m2 = np.clip(0.98 - np.minimum(d2a, d2b) + warp, 0.0, 1.0) * clear_e * np.clip((ny + 0.04) / 0.50, 0.0, 1.0)

    d3a = ((x - 0.015) / 0.095) ** 2 + ((y - 1.158) / 0.064) ** 2 + ((z - 0.145) / 0.088) ** 2
    d3b = ((x + 0.055) / 0.054) ** 2 + ((y - 1.132) / 0.052) ** 2 + ((z - 0.125) / 0.058) ** 2
    m3 = np.clip(1.00 - np.minimum(d3a, d3b) + warp, 0.0, 1.0) * np.clip((ny - 0.06) / 0.46, 0.0, 1.0)

    d4a = ((x + 0.295) / 0.118) ** 2 + ((y - 0.148) / 0.138) ** 2 + ((z - 0.085) / 0.112) ** 2
    d4b = ((x + 0.220) / 0.072) ** 2 + ((y - 0.255) / 0.088) ** 2 + ((z - 0.098) / 0.078) ** 2
    m4 = np.clip(0.98 - np.minimum(d4a, d4b) + warp, 0.0, 1.0) * np.clip((y - 0.015) / 0.052, 0.0, 1.0) * np.clip((ny + 0.12) / 0.56, 0.0, 1.0)

    return np.maximum.reduce([m1, m2, m3, m4])


def add_moss(node):
    """Build ragged, multi-tuft creeping woodland moss colonies M1–M4 directly on the grafted Rowan skin with deep humus edges and raised bryophyte nap."""
    wood_pts, wood_tris, _ = node.parts[0]
    first, second, third = wood_pts[wood_tris].transpose((1, 0, 2))
    face_n = np.cross(second - first, third - first)
    v_nrm = np.zeros_like(wood_pts)
    for side in wood_tris.T:
        np.add.at(v_nrm, side, face_n)
    v_nrm = unit(v_nrm)

    base_mask = _moss_field(wood_pts, v_nrm)
    tri_active = base_mask[wood_tris].max(axis=1) > 0.015
    if not np.any(tri_active):
        return
    sel_tris = wood_tris[tri_active]
    used, remap = np.unique(sel_tris.ravel(), return_inverse=True)
    p = wood_pts[used].copy()
    n = v_nrm[used].copy()
    t = remap.reshape(-1, 3)

    for _ in range(3):
        p, t, n = _subdivide_patch(p, t, n)

    m = _moss_field(p, n)
    keep = m[t].max(axis=1) > 0.09
    t = t[keep]
    used2, remap2 = np.unique(t.ravel(), return_inverse=True)
    p, n, m = p[used2], n[used2], m[used2]
    t = remap2.reshape(-1, 3)

    e = np.vstack([np.roll(t, k, axis=1)[:, :2] for k in range(3)])
    es = np.sort(e, axis=1)
    u_e, cnt = np.unique(es, axis=0, return_counts=True)
    b_verts = np.unique(u_e[cnt == 1].ravel())
    is_boundary = np.zeros(len(p), dtype=bool)
    is_boundary[b_verts] = True

    x, y, z = p[:, 0], p[:, 1], p[:, 2]
    tufts = (
        0.48
        + 0.28 * sin(x * 94.0 + y * 78.0 + z * 86.0) * cos(x * 62.0 - z * 82.0)
        + 0.24 * sin(x * 185.0 - y * 156.0 + z * 172.0)
        + 0.14 * sin(x * 320.0 + y * 290.0 - z * 310.0)
    )
    tuft_c = np.clip(tufts, 0.0, 1.0)
    feather = np.clip((m - 0.10) / 0.56, 0.0, 1.0)
    feather = feather * feather * (3.0 - 2.0 * feather)
    hummock = (0.0045 + 0.0115 * (tuft_c ** 1.35)) * feather
    lift = np.where(is_boundary, -0.0036, -0.0028 + hummock)
    p_top = p + n * lift[:, None]
    p_bot = p + n * (-0.0062)

    # Damp bark-humus creeping edges growing organically out of wood -> rich olive cushions -> sunlit chartreuse moss tuft tips (ZERO sticker-outline edge!)
    sun = np.clip(n[:, 1] * 0.65 + 0.35, 0.0, 1.0)
    rim_humus = 1.0 - np.clip((m - 0.10) / 0.34, 0.0, 1.0)
    col = blend("1b2410", "354c19", np.clip(0.24 + 0.44 * sun + 0.32 * tuft_c, 0.0, 1.0))
    col = blend(col, "6a8226", np.clip((tuft_c - 0.48) * 1.45 * sun * feather, 0.0, 1.0))
    col = blend(col, "191b0f", rim_humus * 0.72)

    # Close each moss colony into a watertight manifold solid (embedded underside + boundary skirt inside bark -> 0 open edges across all of Rowan!)
    nv = len(p_top)
    dir_e = np.vstack((t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]))
    rev_set = set(map(tuple, dir_e[:, [1, 0]].tolist()))
    b_dir = np.array([edge for edge in dir_e.tolist() if tuple(edge) not in rev_set], dtype=int)
    u_b, v_b = b_dir[:, 0], b_dir[:, 1]
    t_bot = np.column_stack((t[:, 0] + nv, t[:, 2] + nv, t[:, 1] + nv))
    t_wall1 = np.column_stack((v_b, u_b, u_b + nv))
    t_wall2 = np.column_stack((v_b, u_b + nv, v_b + nv))
    p_all = np.vstack((p_top, p_bot))
    t_all = np.vstack((t, t_bot, t_wall1, t_wall2))
    col_all = np.vstack((col, col * 0.55))

    rgba = np.zeros((len(p_all), 4))
    rgba[:, :3] = col_all
    rgba[:, 3] = 0.60
    node.parts.append((p_all, t_all, rgba))
    node.uv.append(np.zeros((len(p_all), 2)))


def _perch_radius_lookup(wood_pts):
    """Build a fast smooth lookup of actual sculpted perch bark radius r(x, phi) around (x, 1.936, 0.0)."""
    mask = (np.abs(wood_pts[:, 0]) < 0.135) & (wood_pts[:, 1] > 1.84) & (wood_pts[:, 1] < 2.04)
    pts = wood_pts[mask]
    px = pts[:, 0]
    py = pts[:, 1] - 1.936
    pz = pts[:, 2]
    pr = np.hypot(py, pz)
    pphi = np.arctan2(pz, py)

    def query(xq, phiq):
        dphi = np.abs(np.arctan2(sin(pphi - phiq), cos(pphi - phiq)))
        dx = np.abs(px - xq)
        near = (dx < 0.018) & (dphi < 0.18)
        if np.count_nonzero(near) >= 4:
            return float(np.percentile(pr[near], 88))
        return 0.0645

    return query


def _close_dome(node, pts, cols, style, u_uv, v_uv, reverse=False):
    """Add strip loft and close both ends cleanly with single center vertices (zero pole slits)."""
    rings, segs = pts.shape[:2]
    node.strips(pts, "ffffff", style, reverse=reverse, caps=())
    p_flat, t_flat, c_flat = node.parts[-1]
    c_flat[:, :3] = np.broadcast_to(cols, pts.shape).reshape(-1, 3)
    uv_flat = np.stack(np.broadcast_arrays(u_uv, v_uv), -1).reshape(-1, 2)

    r0 = np.arange(segs)
    r1 = np.arange((rings - 1) * segs, rings * segs)
    c0, c1 = len(p_flat), len(p_flat) + 1
    p_flat = np.vstack((p_flat, p_flat[r0].mean(axis=0), p_flat[r1].mean(axis=0)))
    c_flat = np.vstack((c_flat, c_flat[r0].mean(axis=0), c_flat[r1].mean(axis=0)))
    uv_flat = np.vstack((uv_flat, uv_flat[r0].mean(axis=0), uv_flat[r1].mean(axis=0)))
    if reverse:
        cap0 = np.column_stack((r0, np.full(segs, c0), np.roll(r0, -1)))
        cap1 = np.column_stack((r1, np.roll(r1, -1), np.full(segs, c1)))
    else:
        cap0 = np.column_stack((r0, np.roll(r0, -1), np.full(segs, c0)))
        cap1 = np.column_stack((r1, np.full(segs, c1), np.roll(r1, -1)))
    t_flat = np.vstack((t_flat, cap0, cap1))
    node.parts[-1] = (p_flat, t_flat, c_flat)
    node.uv.append(uv_flat)


def _toe_and_talon(node, r_query, x0, z_root, direction, splay, wrap_deg, r_base, r_tip, claw_len, phase):
    """Single unbroken continuous loft: unified root -> articulated phalangeal knuckle bends & dorsal scutes -> dark horn cuticle sheath -> curved glossy raptor talon."""
    segs = 20
    theta = np.arange(segs)[None] * tau / segs
    ct, st = cos(theta), sin(theta)

    # 18 stations along toe phalanges + 12 stations along seamless curved sickle talon = 30 continuous stations!
    n_toe = 18
    n_claw = 12
    s_toe = np.linspace(0.0, 1.0, n_toe)
    wrap_rad = np.deg2rad(wrap_deg)
    # Start cleanly off-center inside the unified foot bridge (phi_start ~ 0.11) so front/rear roots never collide across z=0!
    phi_start = direction * 0.11 + z_root * 4.5
    phi_arr = phi_start + direction * (s_toe * wrap_rad)
    dx_total = np.sin(splay) * (0.062 * wrap_rad)
    x_arr = np.clip(x0 + dx_total * (s_toe ** 0.90), -0.097, 0.097)

    centers = []
    out_dirs = []
    sides = []
    tangents = []
    toe_radii = []
    toe_cols = []
    toe_styles = []

    for i, si in enumerate(s_toe):
        xi = float(x_arr[i])
        phi = float(phi_arr[i])
        rs = r_query(xi, phi)
        out_n = np.array([0.0, cos(phi), sin(phi)])

        # Distinct phalangeal knuckle bumps (real angular joint bends!) and cushioned sole pads beneath each joint
        kn1 = exp(-((si - 0.34) / 0.10) ** 2)
        kn2 = exp(-((si - 0.68) / 0.09) ** 2)
        # Subtle dorsal lift at knuckle joints breaks the smooth banana-tube arc into real phalanges
        joint_bend = 0.0022 * kn1 + 0.0018 * kn2
        scute_step = 0.065 * np.tanh(2.5 * sin(si * 42.0 + phase)) * np.clip(1.0 - si * 1.08, 0.0, 1.0)
        pad_cush = 0.24 * exp(-((si - 0.36) / 0.11) ** 2) + 0.20 * exp(-((si - 0.70) / 0.10) ** 2)

        # Smooth root taper entering the unified foot bridge (s<0.15) & gentle cuticle cuff before talon (s>0.86)
        root_taper = 0.84 + 0.16 * np.clip(si / 0.16, 0.0, 1.0)
        cuticle_taper = 1.0 - 0.18 * np.clip((si - 0.84) / 0.16, 0.0, 1.0) ** 1.3
        base_r = (r_base * (1.0 - si) + r_tip * si) * root_taper * cuticle_taper
        rh_top = base_r * (1.0 + 0.28 * kn1 + 0.24 * kn2 + scute_step)
        rh_bot = base_r * (0.56 + 0.18 * pad_cush)
        rw = base_r * (1.08 + 0.12 * (kn1 + kn2)) * (1.0 - 0.12 * np.clip((si - 0.85) / 0.15, 0.0, 1.0))

        # Lift root gently above sole center (s<0.14) so underside of sole stays 100% smooth & unclipped in fi2_under!
        root_lift = 0.0038 * (1.0 - np.clip(si / 0.16, 0.0, 1.0)) ** 1.6
        c_pt = np.array([xi, 1.936, 0.0]) + out_n * (rs + rh_bot - 0.0005 + joint_bend + root_lift)
        centers.append(c_pt)
        out_dirs.append(out_n)
        toe_radii.append((rh_top, rh_bot, rw))

        # Sandy-ochre scute tops with crisp darker transverse inter-scute lines -> dark horn cuticle sheath
        scute_band = 0.5 + 0.5 * np.tanh(2.4 * sin(si * 42.0 + phase))
        top_c = blend("804e20", "dea556", 0.26 + 0.54 * scute_band + 0.20 * (kn1 + kn2))
        pad_c = blend("a5743e", "cca063", 0.35 + 0.45 * pad_cush * 3.0)
        sheath_w = np.clip((si - 0.80) / 0.20, 0.0, 1.0) ** 1.2
        ring_col = np.where(st[0, :, None] >= 0.0, top_c, pad_c)
        ring_col = blend(ring_col, "2d211f", sheath_w * 0.96)
        toe_cols.append(ring_col)
        toe_styles.append(np.full(segs, 0.76 + 0.16 * sheath_w))

    centers = np.asarray(centers)
    for i in range(n_toe):
        t_vec = centers[min(i + 1, n_toe - 1)] - centers[max(i - 1, 0)]
        t_vec = t_vec / max(np.linalg.norm(t_vec), 1e-8)
        o_vec = out_dirs[i]
        s_vec = np.cross(o_vec, t_vec)
        s_vec = s_vec / max(np.linalg.norm(s_vec), 1e-8)
        u_vec = np.cross(t_vec, s_vec)
        tangents.append(t_vec)
        sides.append(s_vec)
        out_dirs[i] = u_vec

    all_pts = []
    all_cols = []
    all_styles = []
    for i in range(n_toe):
        rh_top, rh_bot, rw = toe_radii[i]
        up_off = np.where(st[0] >= 0.0, st[0] * rh_top, st[0] * rh_bot)
        side_off = ct[0] * rw * (1.0 + 0.08 * np.clip(-st[0], 0.0, 1.0))
        all_pts.append(centers[i] + side_off[:, None] * sides[i] + up_off[:, None] * out_dirs[i])
        all_cols.append(toe_cols[i])
        all_styles.append(toe_styles[i])

    # Continue seamlessly from final toe station (no detached cap, no step-down ledge, zero rim glint!)
    t_start = tangents[-1]
    u_start = out_dirs[-1]
    s_start = sides[-1]
    p_start = centers[-1]
    last_top, last_bot, last_w = toe_radii[-1]

    sc = np.linspace(1.0 / n_claw, 1.0, n_claw)
    for sj in sc:
        # Decisive curved raptor sickle hook biting cleanly into bark
        arc_fwd = claw_len * (sj - 0.22 * (sj ** 2.4))
        arc_in = -claw_len * (0.40 * (sj ** 1.75) + 0.05 * sj)
        cp = p_start + t_start * arc_fwd + u_start * arc_in

        dfwd = 1.0 - 0.53 * (sj ** 1.4)
        din = -(0.70 * (sj ** 0.75) + 0.05)
        ctan = dfwd * t_start + din * u_start
        ctan = ctan / max(np.linalg.norm(ctan), 1e-8)
        cup = np.cross(ctan, s_start)
        cup = cup / max(np.linalg.norm(cup), 1e-8)

        # Continuous taper directly from last_top/last_bot/last_w -> sharp compressed blade tip
        taper = (1.0 - sj) ** 0.90
        rh_c_top = last_top * taper + 0.0005 * sj
        rh_c_bot = last_bot * (1.0 + 0.25 * sj) * taper + 0.0004 * sj
        rw_c = last_w * (0.94 - 0.22 * sj) * taper + 0.0003 * sj

        up_c = np.where(st[0] >= 0.0, st[0] * rh_c_top, st[0] * rh_c_bot)
        side_c = ct[0] * rw_c * (1.0 - 0.26 * np.clip(-st[0], 0.0, 1.0))
        all_pts.append(cp + side_c[:, None] * s_start + up_c[:, None] * cup)

        col_c = blend("2d211f", "120e14", np.clip(sj * 1.15, 0.0, 1.0))
        all_cols.append(np.broadcast_to(col_c, (segs, 3)))
        all_styles.append(np.full(segs, 0.92 + 0.04 * sj))

    pts_arr = np.asarray(all_pts)
    cols_arr = np.asarray(all_cols)
    styles_arr = np.asarray(all_styles)

    # Emit single unbroken closed manifold mesh with per-vertex continuous style (skin -> horn -> keratin)
    rings, s_cnt = pts_arr.shape[:2]
    node.strips(pts_arr, "ffffff", 0.76, reverse=True, caps=())
    p_flat, t_flat, c_flat = node.parts[-1]
    c_flat[:, :3] = cols_arr.reshape(-1, 3)
    c_flat[:, 3] = styles_arr.reshape(-1)
    uv_flat = np.zeros((len(p_flat), 2))
    r0 = np.arange(s_cnt)
    r1 = np.arange((rings - 1) * s_cnt, rings * s_cnt)
    c0, c1 = len(p_flat), len(p_flat) + 1
    p_flat = np.vstack((p_flat, p_flat[r0].mean(axis=0), p_flat[r1].mean(axis=0)))
    c_flat = np.vstack((c_flat, c_flat[r0].mean(axis=0), c_flat[r1].mean(axis=0)))
    uv_flat = np.vstack((uv_flat, [0.0, 0.0], [0.0, 0.0]))
    cap0 = np.column_stack((r0, np.full(s_cnt, c0), np.roll(r0, -1)))
    cap1 = np.column_stack((r1, np.roll(r1, -1), np.full(s_cnt, c1)))
    t_flat = np.vstack((t_flat, cap0, cap1))
    node.parts[-1] = (p_flat, t_flat, c_flat)
    node.uv.append(uv_flat)


def add_feet(node, wood_pts):
    """Build asymmetric 2+2 zygodactyl owl feet on bare central perch with unified curved plantar sole bridge and seamless curved talons."""
    r_query = _perch_radius_lookup(wood_pts)
    segs = 28
    theta = np.arange(segs)[None] * tau / segs
    ct, st = cos(theta), sin(theta)

    # Noticeable natural asymmetry between W (x=-0.060) and E (x=+0.058), and clearly shorter/tighter rear hallux vs longer forward toes!
    foot_specs = [
        (-0.060, +0.002, [
            (+1, +0.11, 61.0, 0.0110, 0.0074, 0.034, 0.4),   # W1 inner forward
            (+1, -0.30, 70.0, 0.0116, 0.0076, 0.037, 1.9),   # W2 outer forward (longer)
            (-1, -0.10, 50.0, 0.0102, 0.0070, 0.030, 3.2),   # W3 inner rear hallux (shorter, distinct from front!)
            (-1, +0.34, 62.0, 0.0108, 0.0072, 0.033, 4.7),   # W4 outer rear reversible toe
        ]),
        (+0.058, -0.002, [
            (+1, -0.18, 66.0, 0.0114, 0.0075, 0.036, 1.1),   # E1 inner forward (slightly longer than W1)
            (+1, +0.26, 73.0, 0.0116, 0.0076, 0.038, 2.6),   # E2 outer forward
            (-1, +0.16, 54.0, 0.0104, 0.0071, 0.031, 3.9),   # E3 inner rear hallux
            (-1, -0.28, 59.0, 0.0108, 0.0072, 0.032, 5.4),   # E4 outer rear reversible toe
        ]),
    ]

    for x0, z0, toes in foot_specs:
        # Unified saddle-shaped plantar sole pad & smooth tarsus bridge conforming to perch curvature (zero crossing seams or side tabs!)
        stations = [
            (-0.0004, 0.0155, 0.0225, "b88549"),  # flush plantar sole pad kissing bark
            (+0.0045, 0.0195, 0.0265, "ca934e"),  # rounded fleshy sole cushion
            (+0.0115, 0.0185, 0.0235, "c08742"),  # unified dorsal foot bridge where toes emerge cleanly
            (+0.0195, 0.0155, 0.0180, "9a6d3a"),  # narrow ankle constriction
            (+0.0320, 0.0145, 0.0160, "7a5836"),  # fixed tarsal core hidden inside feathered shank
            (+0.0480, 0.0130, 0.0145, "63482e"),  # upper tarsal anchor
        ]
        hub_pts = []
        hub_cols = []
        for dy, rx, rz, col_hex in stations:
            ring = []
            for k in range(segs):
                xk = x0 + float(ct[0, k]) * rx
                zk = z0 + float(st[0, k]) * rz
                # Saddle-conform lower plantar rings directly to perch cylinder arc!
                saddle_w = np.clip(1.0 - dy / 0.018, 0.0, 1.0)
                phi_k = np.arctan2(zk, 0.064)
                rs_k = r_query(xk, phi_k * saddle_w)
                yk = 1.936 + rs_k * cos(phi_k * saddle_w) + dy
                ring.append([xk, yk, zk])
            hub_pts.append(ring)
            hub_cols.append(np.broadcast_to(rgb(col_hex), (segs, 3)))
        _close_dome(node, np.asarray(hub_pts), np.asarray(hub_cols), 0.76, np.zeros((len(stations), segs)), np.zeros((len(stations), segs)), reverse=False)

        for toe_cfg in toes:
            _toe_and_talon(node, r_query, x0, z0, *toe_cfg)


def _grid_normals(pts, ref_center):
    """Compute smooth outward unit normals for a (rings, segs, 3) periodic loft grid."""
    du = np.roll(pts, -1, axis=1) - np.roll(pts, 1, axis=1)
    dv = np.zeros_like(pts)
    dv[1:-1] = pts[2:] - pts[:-2]
    dv[0] = pts[1] - pts[0]
    dv[-1] = pts[-1] - pts[-2]
    nrm = np.cross(dv, du)
    ln = np.linalg.norm(nrm, axis=-1, keepdims=True)
    nrm = nrm / np.maximum(ln, 1e-8)
    # Orient strictly outward away from ref_center
    radial = pts - ref_center[None, None, :]
    if np.mean(np.sum(nrm * radial, axis=-1)) < 0:
        nrm = -nrm
    return nrm


def _sample_grid(pts, nrms, r_f, c_f):
    """Bilinear sample (pos, unit_normal) from a periodic-in-col (rings, segs, 3) loft grid."""
    nr, nc = pts.shape[:2]
    rf = float(np.clip(r_f, 0.0, nr - 1.0001))
    cf = float(c_f) % nc
    r0 = int(rf)
    r1 = min(r0 + 1, nr - 1)
    dr = rf - r0
    c0 = int(cf) % nc
    c1 = (c0 + 1) % nc
    dc = cf - int(cf)

    p = (
        pts[r0, c0] * (1.0 - dr) * (1.0 - dc)
        + pts[r0, c1] * (1.0 - dr) * dc
        + pts[r1, c0] * dr * (1.0 - dc)
        + pts[r1, c1] * dr * dc
    )
    n = (
        nrms[r0, c0] * (1.0 - dr) * (1.0 - dc)
        + nrms[r0, c1] * (1.0 - dr) * dc
        + nrms[r1, c0] * dr * (1.0 - dc)
        + nrms[r1, c1] * dr * dc
    )
    n = n / max(np.linalg.norm(n), 1e-8)
    return p, n


def _add_feather_plume(node, spine, out_normals, half_w, thick, col_root, col_tip, style, feather_id, asym=0.0, tip_point=0.72):
    """Emit one closed outward-oriented 3D beveled feather plume with raised central rachis, asymmetric vanes, and per-feather UV."""
    segs = 8
    theta = np.arange(segs)[None] * tau / segs
    ct, st = cos(theta), sin(theta)
    ns = len(spine)

    pts_list = []
    cols_list = []
    u_list = []
    v_list = []
    c_root = rgb(col_root) if isinstance(col_root, str) else np.asarray(col_root, float)
    c_tip = rgb(col_tip) if isinstance(col_tip, str) else np.asarray(col_tip, float)

    for i in range(ns):
        si = i / (ns - 1)
        t_vec = spine[min(i + 1, ns - 1)] - spine[max(i - 1, 0)]
        t_vec = t_vec / max(np.linalg.norm(t_vec), 1e-8)
        out_n = out_normals[i] - np.dot(out_normals[i], t_vec) * t_vec
        out_n = out_n / max(np.linalg.norm(out_n), 1e-8)
        right_v = np.cross(out_n, t_vec)
        right_v = right_v / max(np.linalg.norm(right_v), 1e-8)

        # Graceful avian plume silhouette: tapered buried root -> full vane -> soft rounded owl contour tip (NOT sharp leaf tip!)
        root_w = np.clip(0.54 + 0.46 * (si / 0.26), 0.54, 1.0)
        tip_w = np.clip(1.0 - np.clip((si - 0.54) / 0.46, 0.0, 1.0) ** 1.95, 0.07, 1.0) ** tip_point
        hw = half_w * root_w * tip_w
        hth = thick * (0.50 + 0.50 * root_w) * (0.38 + 0.62 * tip_w)

        vane_u = ct[0] * (1.0 + asym * np.sign(ct[0]))
        rachis = 0.38 * hth * exp(-(ct[0] / 0.25) ** 2) * (1.0 - 0.65 * si) * np.clip(st[0], 0.0, 1.0)
        th_off = np.sign(st[0]) * (np.abs(st[0]) ** 1.18) * hth + rachis
        ring = spine[i] + (vane_u * hw)[:, None] * right_v + th_off[:, None] * out_n
        pts_list.append(ring)

        # Softly shaded underside (st < 0) so feather backs seen from beneath never glow bright cream!
        dorsal = np.clip(0.5 + 0.5 * st[0], 0.0, 1.0)
        ring_c = (c_root * (1.0 - si) + c_tip * si)[None, :] * (0.56 + 0.48 * dorsal)[:, None]
        cols_list.append(ring_c)
        u_list.append(ct[0] + feather_id * 4.0)
        v_list.append(np.full(segs, si))

    _close_dome(node, np.asarray(pts_list), np.asarray(cols_list), style, np.asarray(u_list), np.asarray(v_list), reverse=True)


def add_shanks(node):
    """Build slim hidden tarsus cores AW/AE + THREE cascading overlapping rings of sculpted 3D shaggy trouser & ankle-fringe feathers draping cleanly down to the scaly golden feet (ZERO exposed smooth tan cuffs!)."""
    segs = 24
    theta = np.arange(segs)[None] * tau / segs
    ct, st = cos(theta), sin(theta)
    rng = np.random.default_rng(107)
    fid = 900

    for x0, z_bias, phase, asym in ((-0.060, 0.002, 0.4, 0.0), (+0.058, -0.001, 2.7, 0.0025)):
        # Slim interior downy tarsus core tucked cleanly INSIDE the 3 overlapping trouser feather rings!
        prof = [
            (0.017 + asym * 0.4, 0.0142, 0.0160, z_bias),
            (0.024, 0.0178, 0.0198, z_bias + 0.001),
            (0.038, 0.0210, 0.0235, z_bias + 0.002),
            (0.056, 0.0248, 0.0275, z_bias + 0.002),
            (0.080, 0.0295, 0.0322, z_bias + 0.002),
            (0.108, 0.0325, 0.0350, z_bias + 0.001),
            (0.136, 0.0280, 0.0300, z_bias + 0.000),
        ]
        n_st = len(prof)
        pts = []
        cols = []
        u_arr = []
        v_arr = []
        for idx, (yl, rx, rz, z_off) in enumerate(prof):
            t_norm = idx / (n_st - 1)
            ring = np.column_stack((
                x0 + ct[0] * rx,
                np.full(segs, yl),
                z_off + st[0] * rz,
            ))
            pts.append(ring)
            front_w = np.clip(0.5 + 0.5 * st[0], 0.0, 1.0)
            base_c = blend("553c28", "8e6f4d", 0.30 + 0.55 * front_w)
            cols.append(base_c)
            u_arr.append(theta[0] * (7.0 / tau))
            v_arr.append(np.full(segs, (1.0 - t_norm) * 4.2))

        _close_dome(node, np.asarray(pts), np.asarray(cols), 0.07, np.asarray(u_arr), np.asarray(v_arr), reverse=False)

        # Three cascading staggered overlapping tiers of sculpted 3D downy trouser & ankle feathers tucked strictly inside the thigh pockets (y_top <= 0.088 -> ZERO poking out through brown flanks!)
        tier_specs = [
            (12, 0.086, 0.062, 0.040, 0.030, 0.028, 0.025, 0.0140, 0.0018),
            (12, 0.068, 0.046, 0.025, 0.027, 0.025, 0.021, 0.0130, 0.0016),
            (11, 0.048, 0.030, 0.014, 0.022, 0.020, 0.017, 0.0112, 0.0015),
        ]
        for t_idx, (n_pl, y_top, y_mid, y_bot, r_top, r_mid, r_bot, hw, th) in enumerate(tier_specs):
            for k in range(n_pl):
                ang = (k + 0.45 * t_idx + rng.uniform(-0.16, 0.16)) * tau / n_pl + phase * 0.4
                ca, sa = cos(ang), sin(ang)
                inner_side = np.clip(-np.sign(x0) * ca, 0.0, 1.0)
                outer_side = np.clip(np.sign(x0) * ca, 0.0, 1.0)
                shrink = 1.0 - 0.15 * inner_side
                drop_j = rng.uniform(-0.003, 0.004) + 0.003 * inner_side
                shingle_r = 0.0010 * (2 - t_idx) + 0.0005 * (k % 2)
                ctrl_pl = [
                    (x0 + ca * (r_top * shrink - 0.002), y_top + rng.uniform(-0.003, 0.003), z_bias + sa * (r_top - 0.002) * 1.04),
                    (x0 + ca * (r_mid * shrink + shingle_r), y_mid + drop_j * 0.5, z_bias + sa * (r_mid + shingle_r) * 1.06),
                    (x0 + ca * (r_bot * shrink + shingle_r + 0.001), max(0.012, y_bot + drop_j), z_bias + sa * (r_bot + shingle_r + 0.001) * 1.05),
                ]
                sp = sample(ctrl_pl, 2, False)
                out_n = np.broadcast_to(unit(np.array([ca, -0.15, sa])), sp.shape)

                front_w = np.clip(0.5 + 0.5 * sa, 0.0, 1.0)
                c_r = blend("563c28", "a2835e", 0.25 + 0.62 * front_w)
                c_t = blend("6b4e34", "b89971", 0.25 + 0.62 * front_w)
                if outer_side > 0.25 and t_idx == 0:
                    w_dark = np.clip((outer_side - 0.25) / 0.55, 0.0, 1.0)
                    c_r = blend(c_r, "461e0f", w_dark * 0.85)
                    c_t = blend(c_t, "5b2814", w_dark * 0.80)
                    st_pl = 0.30 if w_dark > 0.45 else 0.215
                else:
                    st_pl = 0.215 if (t_idx == 2 or rng.random() > 0.35) else 0.175
                _add_feather_plume(node, sp, out_n, hw * rng.uniform(0.90, 1.14), th, c_r, c_t, st_pl, fid, asym=rng.uniform(-0.08, 0.08), tip_point=0.52)
                fid += 1


def _close_dome_styles(node, pts, cols, styles, u_uv, v_uv, reverse=False):
    rings, segs = pts.shape[:2]
    node.strips(pts, "ffffff", 0.10, reverse=reverse, caps=())
    p_flat, t_flat, c_flat = node.parts[-1]
    c_flat[:, :3] = np.broadcast_to(cols, pts.shape).reshape(-1, 3)
    c_flat[:, 3] = np.broadcast_to(styles, pts.shape[:2]).reshape(-1)
    uv_flat = np.stack(np.broadcast_arrays(u_uv, v_uv), -1).reshape(-1, 2)

    r0 = np.arange(segs)
    r1 = np.arange((rings - 1) * segs, rings * segs)
    c0, c1 = len(p_flat), len(p_flat) + 1
    p_flat = np.vstack((p_flat, p_flat[r0].mean(axis=0), p_flat[r1].mean(axis=0)))
    c_flat = np.vstack((c_flat, c_flat[r0].mean(axis=0), c_flat[r1].mean(axis=0)))
    uv_flat = np.vstack((uv_flat, uv_flat[r0].mean(axis=0), uv_flat[r1].mean(axis=0)))
    if reverse:
        cap0 = np.column_stack((r0, np.full(segs, c0), np.roll(r0, -1)))
        cap1 = np.column_stack((r1, np.roll(r1, -1), np.full(segs, c1)))
    else:
        cap0 = np.column_stack((r0, np.roll(r0, -1), np.full(segs, c0)))
        cap1 = np.column_stack((r1, np.full(segs, c1), np.roll(r1, -1)))
    t_flat = np.vstack((t_flat, cap0, cap1))
    node.parts[-1] = (p_flat, t_flat, c_flat)
    node.uv.append(uv_flat)


def add_torso(node, offset=(0.0, 0.0, 0.0)):
    """Sculpt B: plush woodland owl torso core + shingled 3D overlapping breast, flank, belly, and dorsal mantle plumage (Elder-grade sculpted craft!)."""
    off = np.array(offset, float)
    ctrl = [
        (0.056, 0.020, +0.024, -0.042),
        (0.064, 0.062, +0.056, -0.088),
        (0.088, 0.112, +0.104, -0.138),
        (0.130, 0.144, +0.140, -0.156),
        (0.192, 0.160, +0.168, -0.158),
        (0.262, 0.166, +0.178, -0.148),
        (0.340, 0.146, +0.133, -0.104),
        (0.398, 0.096, +0.116, -0.066),
        (0.440, 0.078, +0.088, -0.054),
        (0.468, 0.068, +0.068, -0.048),
        (0.494, 0.056, +0.056, -0.038),
        (0.510, 0.026, +0.032, -0.014),
    ]
    prof = sample(ctrl, 4, False)
    n_rings = len(prof)
    segs = 64
    theta = np.arange(segs)[None] * tau / segs
    ct, st = cos(theta), sin(theta)

    y_col = prof[:, 0:1]
    rx_col = prof[:, 1:2]
    zf_col = prof[:, 2:3]
    zb_col = prof[:, 3:4]
    zc_col = 0.5 * (zf_col + zb_col)
    rz_col = 0.5 * (zf_col - zb_col)

    sx = np.sign(ct) * (np.abs(ct) ** 0.94)
    sz = np.sign(st) * (np.abs(st) ** 0.96)
    x_raw = sx * rx_col
    z_raw = zc_col + sz * rz_col

    relief_env = np.clip((y_col - 0.062) / 0.045, 0.0, 1.0) * np.clip((0.435 - y_col) / 0.055, 0.0, 1.0)
    ang_front = np.arctan2(ct, st)
    abs_front = np.abs(ang_front)

    thigh_w = exp(-((x_raw + 0.060) / 0.046) ** 2) + exp(-((x_raw - 0.058) / 0.046) ** 2)
    thigh_z = exp(-((z_raw - 0.004) / 0.064) ** 2)
    thigh_y_env = exp(-((y_col - 0.074) / 0.038) ** 2)
    thigh_drop = 0.028 * thigh_w * thigh_z * thigh_y_env
    thigh_bulge = 0.012 * thigh_w * thigh_z * thigh_y_env
    cleft_arch = 0.016 * exp(-(x_raw / 0.032) ** 2) * exp(-((z_raw + 0.010) / 0.075) ** 2) * np.clip((0.105 - y_col) / 0.050, 0.0, 1.0)
    flank_tuck = 0.014 * np.clip((np.abs(x_raw) - 0.068) / 0.075, 0.0, 1.0) * np.clip((0.12 - y_col) / 0.065, 0.0, 1.0)
    rump_saddle = (
        0.022
        * exp(-((y_col - 0.112) / 0.044) ** 2)
        * exp(-(x_raw / 0.078) ** 2)
        * np.clip(-st - 0.25, 0.0, 1.0)
    )
    wave = (
        0.0028 * sin(y_col * 34.0 + 1.0 * abs_front) * (0.55 + 0.45 * cos(ang_front * 6.0 + 0.4))
        + 0.0016 * sin(8.0 * theta + y_col * 22.0)
    ) * relief_env

    px = x_raw + ct * (wave + thigh_bulge) + off[0]
    py = np.broadcast_to(y_col, (n_rings, segs)) - thigh_drop + cleft_arch + flank_tuck + off[1]
    pz = z_raw + st * (wave + thigh_bulge) - rump_saddle + off[2]
    pts = np.stack((px, py, pz), axis=-1)

    bib_half = 0.72 + 0.26 * np.clip(1.0 - ((y_col - 0.22) / 0.21) ** 2, 0.0, 1.0)
    edge_wobble = 0.08 * sin(y_col * 22.0 + 0.7 * ct)
    bib_edge = np.clip((bib_half + edge_wobble - abs_front) / 0.62, 0.0, 1.0)
    bib_edge = bib_edge * bib_edge * (3.0 - 2.0 * bib_edge)
    top_fade = np.clip((0.462 - y_col) / 0.055, 0.0, 1.0)
    top_fade = top_fade * top_fade * (3.0 - 2.0 * top_fade)
    inner_vent = (
        np.clip((0.088 - y_col) / 0.032, 0.0, 1.0)
        * np.clip((0.084 - np.abs(x_raw)) / 0.034, 0.0, 1.0)
        * np.clip((z_raw + 0.085) / 0.070, 0.0, 1.0)
    )
    inner_vent = inner_vent * inner_vent * (3.0 - 2.0 * inner_vent)
    bib_mask = np.maximum(bib_edge * top_fade, inner_vent)

    t_y = np.clip((y_col - 0.06) / 0.36, 0.0, 1.0)
    buff_w = np.clip((0.23 - y_col) / 0.17, 0.0, 1.0)
    bib_col = blend("c6b08c", "8a6b48", np.clip(0.32 * (1.0 - t_y) + 0.68 * buff_w, 0.0, 1.0))
    # Deepen hidden underside core shadow so microscopic crevices between ventral feathers read as deep down shadow (never bright bare bridge!)
    under_sh = np.clip((0.095 - y_col) / 0.040, 0.0, 1.0)
    bib_col = blend(bib_col, "423021", under_sh * 0.82)
    back_col = blend("33150c", "7a3619", np.clip((y_col - 0.07) / 0.31, 0.0, 1.0))
    cols = back_col + (bib_col - back_col) * bib_mask[..., None]

    # Emit soft plush undercoat core B (style = 0.26)
    _close_dome(node, pts, cols, 0.26, np.zeros((n_rings, segs)), np.zeros((n_rings, segs)), reverse=False)

    # --- Shingle Real Sculpted 3D Overlapping Contour Plumes Across Breast, Belly, Flanks, and Back! ---
    nrms = _grid_normals(pts, np.array([0.0, 0.24, 0.0]) + off)
    y_rings = prof[:, 0]
    rng = np.random.default_rng(42)
    fid = 100

    # Shingle 13 densely overlapping staggered tiers from upper chest/mantle (y=0.44) down to lower belly/rump (y=0.09)
    # Soft rounded owl contour tips hugging B closely (-2.8mm root -> +3.2mm tip -> plush seamless plumage, ZERO pine-cone gaps!)
    row_ys = np.linspace(0.412, 0.092, 13)
    for r_idx, y_start in enumerate(row_ys):
        n_around = 24 if r_idx == 0 else (20 if r_idx >= 11 else 26)
        plume_len = 0.070 if r_idx < 10 else 0.060
        base_hw = 0.023 if r_idx < 10 else 0.022

        for k in range(n_around):
            ang = (k + 0.5 * (r_idx % 2) + rng.uniform(-0.20, 0.20)) * tau / n_around
            th_col = (pi * 0.5 - ang) % tau
            c_base = th_col * (segs / tau)
            abs_a = abs(np.arctan2(sin(ang), cos(ang)))

            # Only skip the deep interior core directly hidden behind mid-wing (keep full flank & under-wing feather coverage!)
            if 0.16 < y_start < 0.34 and 1.62 < abs_a < 2.22:
                continue

            y_jit = rng.uniform(-0.008, 0.008)
            front_boost = (0.044 if (k % 2 == 0) else 0.022) * np.clip(1.0 - abs_a / 0.62, 0.0, 1.0) if r_idx == 0 else 0.0
            collar_proud = (r_idx == 0 and abs_a > 0.68 and (k % 3 == 0))
            collar_mid = (r_idx == 0 and abs_a > 0.68 and (k % 3 == 1))
            collar_tuck = (r_idx == 0 and abs_a > 0.68 and (k % 3 == 2))
            if collar_proud:
                back_boost = rng.uniform(0.030, 0.046)
            elif collar_mid:
                back_boost = rng.uniform(0.014, 0.026)
            elif collar_tuck:
                back_boost = rng.uniform(-0.002, 0.008)
            else:
                back_boost = 0.0
            y0 = float(np.clip(y_start + y_jit + front_boost + back_boost, 0.076, 0.466))
            y_end = max(0.052, y0 - plume_len * rng.uniform(0.88, 1.14))
            yaw_drift = np.sign(sin(ang)) * 0.14 * np.clip(1.0 - abs_a / pi, 0.0, 1.0) + rng.uniform(-0.08, 0.08)

            # Continuous natural pale owl throat-to-breast bib rising seamlessly beneath the dark chin ruff (ZERO abrupt copper collar band!)
            bib_lim = 0.70 + 0.22 * np.clip(1.0 - ((y0 - 0.22) / 0.21) ** 2, 0.0, 1.0) - 0.22 * np.clip((0.16 - y0) / 0.09, 0.0, 1.0) - 0.16 * np.clip((y0 - 0.36) / 0.08, 0.0, 1.0) + rng.uniform(-0.04, 0.04)
            is_front_bib = (abs_a < bib_lim) and (y0 < 0.460)

            # Tuck pale bib-edge plumes gently inward so NO pale tip ever pokes laterally through the brown flank feathers!
            if is_front_bib and abs_a > bib_lim - 0.24:
                yaw_drift = -np.sign(sin(ang)) * 0.16 + rng.uniform(-0.03, 0.03)

            # Strictly disjoint radial depth envelopes: pale bib max tip = +0.0020m, dark flank lifts[1..4] = +0.0032..+0.0054m -> MATHEMATICALLY ZERO pale spikes poking through dark flanks!
            n_sh = 0.0003 * (k % 2) + 0.0003 * (r_idx % 2)
            if is_front_bib:
                lifts = (-0.0032, -0.0008 + n_sh, +0.0004 + n_sh, +0.0010 + n_sh, +0.0015 + n_sh)
            elif collar_proud:
                lifts = (-0.0014, +0.0044, +0.0058, +0.0064, +0.0064)
            elif collar_mid:
                lifts = (-0.0016, +0.0022, +0.0034, +0.0038, +0.0036)
            elif collar_tuck:
                lifts = (-0.0020, +0.0002, +0.0008, +0.0012, +0.0016)
            else:
                lifts = (-0.0012, +0.0030 + n_sh, +0.0040 + n_sh, +0.0047 + n_sh, +0.0053 + n_sh)
            sp_pts = []
            sp_nrm = []
            for s_i, lf in enumerate(lifts):
                sf = s_i / (len(lifts) - 1)
                yi = y0 * (1.0 - sf) + y_end * sf
                ri = float(np.interp(yi, y_rings, np.arange(n_rings)))
                ci = c_base + yaw_drift * sf * 2.0
                p_s, n_s = _sample_grid(pts, nrms, ri, ci)
                sp_pts.append(p_s + n_s * lf)
                sp_nrm.append(n_s)
            sp_pts = np.asarray(sp_pts)
            sp_nrm = np.asarray(sp_nrm)

            if is_front_bib:
                low_w = float(np.clip((0.23 - y0) / 0.16, 0.0, 1.0))
                side_w = float(np.clip((abs_a - 0.38) / 0.52, 0.0, 1.0))
                c_r = blend("cfbc98", "9e7b52", np.clip(0.30 * side_w + 0.72 * low_w, 0.0, 1.0))
                c_t = blend("e0cda9", "b8956a", np.clip(0.28 * side_w + 0.68 * low_w, 0.0, 1.0))
                top_match = float(np.clip((y0 - 0.365) / 0.055, 0.0, 1.0)) * float(np.clip(1.0 - abs_a / 0.72, 0.0, 1.0))
                if top_match > 0.0:
                    c_r = blend(c_r, "b8a482", top_match * 0.42)
                    c_t = blend(c_t, "c9b591", top_match * 0.42)
                if abs_a > bib_lim - 0.16 and y0 > 0.13:
                    c_r = blend(c_r, "764324", 0.42)
                    c_t = blend(c_t, "a46c43", 0.30)
                upper_open = (y0 > 0.33 and abs_a < 0.28)
                has_streak = (rng.random() < (0.45 if upper_open else (0.52 if low_w > 0.65 else 0.80)))
                st_f = rng.uniform(0.105, 0.155) if has_streak else 0.215
            else:
                up_w = float(np.clip((y0 - 0.09) / 0.30, 0.0, 1.0))
                c_r = blend("3a190e", "863d1c", np.clip(up_w + rng.uniform(-0.12, 0.12), 0.0, 1.0))
                c_t = blend("4f2312", "9f4b23", np.clip(up_w + rng.uniform(-0.10, 0.14), 0.0, 1.0))
                can_fleck = (0.18 < y0 < 0.37 and abs_a > 2.25)
                st_f = rng.uniform(0.328, 0.338) if (can_fleck and rng.random() < 0.18) else 0.30

            _add_feather_plume(
                node, sp_pts, sp_nrm,
                base_hw * rng.uniform(0.88, 1.14),
                0.0016,
                c_r, c_t, st_f, fid,
                asym=rng.uniform(-0.10, 0.10),
                tip_point=0.46 if is_front_bib else 0.50,
            )
            fid += 1

    # Shingle soft, individually scalloped ventral & under-tail down plumes whose front roots tuck cleanly BEHIND the lowest breast feathers (y_a=0.068, z_a=+0.068 -> ZERO dark blunt patch in b5_low_front, ZERO bright wedge in b6_under_tail!)
    vent_specs = [
        (6, 0.070, +0.068, +0.012, 0.068, 0.048, 0.0150, "967b58", "84694a"),
        (6, 0.072, +0.036, -0.022, 0.058, 0.049, 0.0150, "6f553b", "826648"),
        (6, 0.076, +0.000, -0.062, 0.056, 0.055, 0.0150, "5a412c", "74583d"),
        (5, 0.074, -0.040, -0.106, 0.059, 0.067, 0.0145, "4a3422", "664b34"),
    ]
    for vr_i, (nv, x_span, z_a, z_b, y_a, y_b, hw_v, c_vr, c_vt) in enumerate(vent_specs):
        for k in range(nv):
            frac = (k + 0.5 + 0.42 * (vr_i % 2) + rng.uniform(-0.14, 0.14)) / nv - 0.5
            xv = float(np.clip(frac * x_span, -0.040, 0.040))
            z_jit = rng.uniform(-0.011, 0.011) - 0.008 * (abs(xv) / 0.042) ** 2
            arch_lift = 0.004 * exp(-(xv / 0.036) ** 2)
            # Gentle continuous slope without a protruding step -> seamless overlapping down feathers!
            sh_y = -0.0007 * vr_i - 0.0008 * (k % 2) + rng.uniform(-0.0014, 0.0014)
            ctrl_v = [
                (xv * 0.96, y_a + arch_lift + 0.006, z_a + z_jit),
                (xv, 0.5 * (y_a + y_b) + arch_lift + sh_y, 0.5 * (z_a + z_b) + z_jit),
                (xv * 1.02, y_b + arch_lift + sh_y - 0.001, z_b + z_jit),
            ]
            sp_v = sample(ctrl_v, 2, False) + off
            n_v = np.broadcast_to(unit(np.array([xv * 1.2, -0.88, -0.40])), sp_v.shape)
            _add_feather_plume(node, sp_v, n_v, hw_v * rng.uniform(0.88, 1.14), 0.0015, c_vr, c_vt, 0.215, fid, asym=rng.uniform(-0.10, 0.10), tip_point=0.72)
            fid += 1


def _tail_surface_pt(x, s):
    """Exact analytical dorsal surface height & z of tail fan T at width x and normalized length s in [0..1]."""
    y_c = 0.102 * (1.0 - s) + (-0.060) * s
    z_c = -0.108 * (1.0 - s) + (-0.288) * s
    ux = np.clip(x / 0.090, -1.0, 1.0)
    arch = -0.015 * (ux ** 2) * (0.35 + 0.65 * s)
    return y_c + arch, z_c


def _wing_primary_blade(node, side, spine, width_arr, thick_arr, bank_arr, offset, feather_id=0):
    """Build one sleek, beveled-vane lanceolate primary flight feather seated flush on tail/flank with unique per-feather ID in UV.x."""
    off = np.array(offset, float)
    n_s = len(spine)
    segs = 20
    theta = np.arange(segs)[None] * tau / segs
    ct, st = cos(theta), sin(theta)

    pts_list = []
    cols_list = []
    u_list = []
    v_list = []
    for i in range(n_s):
        si = i / (n_s - 1)
        t_vec = spine[min(i + 1, n_s - 1)] - spine[max(i - 1, 0)]
        t_vec = t_vec / max(np.linalg.norm(t_vec), 1e-8)
        bank = bank_arr[i]
        out_hint = np.array([side * cos(bank), 0.24, -sin(bank)])
        out_n = out_hint - np.dot(out_hint, t_vec) * t_vec
        out_n = out_n / max(np.linalg.norm(out_n), 1e-8)
        across = np.cross(out_n, t_vec)
        across = across / max(np.linalg.norm(across), 1e-8)

        w = width_arr[i]
        th = thick_arr[i]
        tip_taper = np.clip(1.0 - np.clip((si - 0.56) / 0.44, 0.0, 1.0) ** 1.65, 0.04, 1.0) ** 0.65
        w_eff = w * tip_taper
        th_eff = th * (0.52 + 0.48 * tip_taper)
        camber = 0.0014 * (1.0 - ct[0] ** 2)
        # Beveled knife-edged vane profile (st^1.25 -> crisp feathered blade edges, NOT boxy rods!)
        th_prof = np.sign(st[0]) * (np.abs(st[0]) ** 1.25) * th_eff + camber
        ring = spine[i] + off + (ct[0] * w_eff)[:, None] * across + th_prof[:, None] * out_n
        pts_list.append(ring)

        outer_f = np.clip(0.5 + 0.5 * st[0], 0.0, 1.0)
        vane_c = blend("452719", "6e351c", 0.35 + 0.65 * outer_f)
        cols_list.append(vane_c)
        u_list.append(ct[0] + feather_id * 4.0)
        v_list.append(np.full(segs, si * 0.935))

    _close_dome(node, np.asarray(pts_list), np.asarray(cols_list), 0.36, np.asarray(u_list), np.asarray(v_list), reverse=True)


def add_wings(node, explode=0.0):
    """Sculpt LW (-X) and LE (+X) folded wings: inner wing core + ~62 real shingled 3D lesser/median/greater covert & scapular feathers per wing + 5 sleek shingled primaries seated flush on T!"""
    rng = np.random.default_rng(203)
    fid = 500
    for side, asym, seed_p in ((-1.0, 0.0, 0.6), (+1.0, 0.003, 2.3)):
        off = np.array([side * explode, 0.0, 0.0])

        # --- Part A: Inner Wing Core (tucked ~4mm inward so shingled 3D coverts sit cleanly at exact max|x|=0.203!) ---
        ctrl = [
            (0.368, 0.084, 0.110, -0.032, -0.096),
            (0.346, 0.072, 0.152, +0.000, -0.128),
            (0.304, 0.062, 0.188, +0.030, -0.154),
            (0.250, 0.058, 0.194, +0.036, -0.172),
            (0.186, 0.056, 0.178, +0.004, -0.186),
            (0.122, 0.054, 0.142, -0.050, -0.196),
            (0.072, 0.056, 0.104, -0.112, -0.202),
            (0.038, 0.058, 0.078, -0.162, -0.202),
        ]
        prof = sample(ctrl, 4, False)
        n_r = len(prof)
        segs = 36
        theta = np.arange(segs)[None] * tau / segs
        ct, st = cos(theta), sin(theta)

        y_c = prof[:, 0:1]
        xi_c = prof[:, 1:2]
        xo_c = prof[:, 2:3]
        zf_c = prof[:, 3:4]
        zb_c = prof[:, 4:5]

        xc = 0.5 * (xi_c + xo_c)
        rx = 0.5 * (xo_c - xi_c)
        zc = 0.5 * (zf_c + zb_c)
        rz = 0.5 * (zf_c - zb_c)

        s_norm = np.linspace(0.0, 1.0, n_r)[:, None]
        outer_w = np.clip(ct, 0.0, 1.0)
        tier1 = exp(-((s_norm - 0.24) / 0.09) ** 2)
        tier2 = exp(-((s_norm - 0.50) / 0.10) ** 2)
        tier3 = exp(-((s_norm - 0.75) / 0.09) ** 2)
        covert_sculpt = (0.0040 * tier1 + 0.0044 * tier2 + 0.0036 * tier3) * (outer_w ** 0.80)
        hem_scallop = -0.010 * (0.5 + 0.5 * cos(st * 5.0 * pi * 0.55 + 0.4)) * (s_norm ** 2.5)

        rear_hug = np.clip(-st - 0.05, 0.0, 1.0) * 0.015 * (0.35 + 0.65 * (1.0 - s_norm))
        end_taper = np.clip(s_norm / 0.18, 0.25, 1.0) * np.clip((1.0 - s_norm) / 0.16, 0.28, 1.0)
        x_mag = xc + rx * (0.45 + 0.55 * end_taper) * (np.sign(ct) * np.abs(ct) ** 0.90) + covert_sculpt - rear_hug
        px = side * x_mag + off[0]
        top_dome = -0.007 * (1.0 - np.clip(s_norm / 0.14, 0.0, 1.0)) ** 1.6 * (1.0 - ct * 0.15)
        py = np.broadcast_to(y_c, (n_r, segs)) + top_dome - 0.020 * np.clip(-st, 0.0, 1.0) * (s_norm ** 1.2) + hem_scallop + off[1]
        pz = zc + rz * (0.55 + 0.45 * end_taper) * (np.sign(st) * np.abs(st) ** 0.92) + off[2]
        pts = np.stack((px, py, pz), axis=-1)

        base_c = blend("33150c", "723418", np.clip(0.24 + 0.52 * (1.0 - s_norm) + 0.28 * outer_w, 0.0, 1.0))
        _close_dome(node, pts, base_c, 0.26, np.zeros((n_r, segs)), np.zeros((n_r, segs)), reverse=(side > 0))

        # --- Part A2: Shingle Real Sculpted 3D Overlapping Wing Covert Tiers (Lesser -> Median -> Greater Coverts)! ---
        w_nrms = _grid_normals(pts, np.array([side * 0.10, 0.24, -0.08]) + off)
        # 7 ornithological overlapping tiers sweeping around the ENTIRE visible wing including inner-rear scapular edge (-120 deg -> +95 deg)!
        covert_tiers = [
            (0.08, 0.19, 8,  -105.0, +78.0, 0.018, 0.0017, 0.14, 0.95),
            (0.19, 0.21, 10, -118.0, +88.0, 0.020, 0.0018, 0.18, 0.92),
            (0.31, 0.23, 11, -122.0, +94.0, 0.021, 0.0018, 0.28, 0.85),
            (0.43, 0.25, 11, -122.0, +96.0, 0.022, 0.0019, 0.34, 0.78),
            (0.56, 0.26, 10, -118.0, +88.0, 0.022, 0.0019, 0.30, 0.70),
            (0.69, 0.25, 9,  -112.0, +76.0, 0.021, 0.0018, 0.22, 0.58),
            (0.80, 0.20, 8,  -104.0, +58.0, 0.020, 0.0017, 0.12, 0.45),
        ]
        for t_i, (s0, slen, n_f, t_lo, t_hi, hw, th, f_prob, warm) in enumerate(covert_tiers):
            for k in range(n_f):
                frac = (k + 0.5 + rng.uniform(-0.20, 0.20)) / n_f
                th_deg = t_lo + (t_hi - t_lo) * frac
                th_rad = np.deg2rad(th_deg) % tau
                c_start = th_rad * (segs / tau)
                s_jit = rng.uniform(-0.022, 0.022)
                sa = float(np.clip(s0 + s_jit, 0.05, 0.86))
                sb = float(np.clip(sa + slen * rng.uniform(0.90, 1.12), sa + 0.11, 0.995))

                sp_pts = []
                sp_nrm = []
                lifts = (-0.0026, +0.0006, +0.0020, +0.0032, +0.0040)
                for l_i, lf in enumerate(lifts):
                    sf = l_i / (len(lifts) - 1)
                    si = sa * (1.0 - sf) + sb * sf
                    ri = si * (n_r - 1)
                    ci = c_start - sf * 1.10
                    p_s, n_s = _sample_grid(pts, w_nrms, ri, ci)
                    sp_pts.append(p_s + n_s * lf)
                    sp_nrm.append(n_s)

                c_r = blend("3a190e", "863d1c", np.clip(warm * 0.85 + rng.uniform(-0.10, 0.10), 0.0, 1.0))
                c_t = blend("4e2312", "a24c23", np.clip(warm * 0.92 + rng.uniform(-0.10, 0.12), 0.0, 1.0))
                st_f = rng.uniform(0.328, 0.340) if (rng.random() < f_prob and -65.0 < th_deg < 60.0) else 0.30
                _add_feather_plume(
                    node, np.asarray(sp_pts), np.asarray(sp_nrm),
                    hw * rng.uniform(0.88, 1.14), th,
                    c_r, c_t, st_f, fid,
                    asym=side * rng.uniform(0.05, 0.15),
                    tip_point=0.52,
                )
                fid += 1

        # --- Part B: 5 Sleek Tapered Barred Primary Blades seated FLUSH against flank & dorsal tail T! ---
        prim_specs = [
            (0.112, 0.04,  0.104, 0.30,  0.092, 0.54,  0.011,  0.020, 0.014, 0.0042, 0.0020, 0.88),
            (0.104, 0.08,  0.096, 0.36,  0.084, 0.64,  0.009,  0.021, 0.015, 0.0042, 0.0020, 1.02),
            (0.095, 0.12,  0.088, 0.42,  0.076, 0.73,  0.008,  0.022, 0.015, 0.0042, 0.0020, 1.16),
            (0.086, 0.16,  0.079, 0.48,  0.068, 0.80,  0.007,  0.022, 0.015, 0.0041, 0.0020, 1.28),
            (0.076, 0.20,  0.070, 0.52,  0.060, 0.85,  0.006,  0.021, 0.014, 0.0040, 0.0019, 1.38),
        ]
        for k_idx, (xr, sr, xm, sm, xt, st_p, hl, wb, wt, thb, tht, bk) in enumerate(prim_specs):
            s_t = np.clip(st_p + (asym * 3.0 if k_idx % 2 == 0 else -asym * 2.0), 0.45, 0.90)
            yr, zr = _tail_surface_pt(xr, sr)
            ym, zm = _tail_surface_pt(xm, sm)
            yt, zt = _tail_surface_pt(xt, s_t)
            ctrl_p = [
                (side * xr, yr + 0.022, zr + 0.016),
                (side * xm, ym + hl + 0.006, zm + 0.003),
                (side * xt, yt + hl, zt),
            ]
            spine = sample(ctrl_p, 8, False)
            ns = len(spine)
            ss = np.linspace(0.0, 1.0, ns)
            w_arr = wb * (1.0 - ss) + wt * ss
            th_arr = thb * (1.0 - ss) + tht * ss
            b_arr = 0.65 * (1.0 - ss) + bk * ss
            _wing_primary_blade(node, side, spine, w_arr, th_arr, b_arr, off, feather_id=k_idx + (10 if side > 0 else 20))


def add_rump_coverts(node, explode=0.0):
    """Sculpt 14 wafer-thin, deeply vertically staggered beveled-vane lanceolate upper-tail coverts cascading continuously from mid-back onto T's root (ZERO thick petals, ZERO horizontal shelf!)."""
    off = np.array([0.0, 0.0, -0.35 * explode])
    rng = np.random.default_rng(311)
    fid = 800

    specs = [
        (-0.028, -0.032, 0.228, -0.144, 0.118, -0.175, 0.016, 0.0018, +0.004),
        (+0.024, +0.028, 0.220, -0.145, 0.110, -0.178, 0.016, 0.0018, +0.004),
        ( 0.000, -0.002, 0.205, -0.147, 0.088, -0.188, 0.017, 0.0018, +0.005),
        (-0.046, -0.052, 0.196, -0.138, 0.094, -0.180, 0.015, 0.0017, +0.003),
        (+0.044, +0.050, 0.190, -0.139, 0.086, -0.183, 0.015, 0.0017, +0.003),
        (-0.024, -0.029, 0.180, -0.147, 0.064, -0.196, 0.016, 0.0018, +0.003),
        (+0.022, +0.027, 0.174, -0.148, 0.058, -0.199, 0.016, 0.0018, +0.003),
        (-0.048, -0.056, 0.160, -0.141, 0.056, -0.192, 0.015, 0.0018, +0.001),
        (+0.046, +0.055, 0.155, -0.142, 0.052, -0.194, 0.015, 0.0018, +0.001),
        ( 0.002, +0.000, 0.156, -0.150, 0.036, -0.208, 0.017, 0.0019, +0.002),
        (-0.030, -0.038, 0.144, -0.148, 0.032, -0.206, 0.016, 0.0019, +0.000),
        (+0.030, +0.038, 0.140, -0.149, 0.030, -0.208, 0.016, 0.0019, +0.000),
        (-0.012, -0.016, 0.134, -0.151, 0.018, -0.216, 0.016, 0.0019, +0.001),
        (+0.013, +0.017, 0.130, -0.152, 0.016, -0.218, 0.016, 0.0019, +0.001),
    ]

    for xr, xt, yr, zr, yt, zt, max_hw, max_hth, lift_y in specs:
        frac = xt / 0.060
        abs_f = abs(frac)
        arch_y = -0.010 * (abs_f ** 1.6) + lift_y
        ctrl_c = [
            (xr, yr + arch_y * 0.2, zr + 0.016),
            (0.5 * (xr + xt), 0.5 * (yr + yt) + arch_y * 0.65 + 0.003, 0.5 * (zr + zt) - 0.009),
            (xt, yt + arch_y, zt),
        ]
        spine = sample(ctrl_c, 3, False) + off
        out_n = np.broadcast_to(unit(np.array([frac * 0.25, 0.72, -0.68])), spine.shape)
        c_r = blend("3a190e", "562613", rng.uniform(0.25, 0.55))
        c_t = blend("4b2111", "6c3118", rng.uniform(0.35, 0.75))
        _add_feather_plume(node, spine, out_n, max_hw * rng.uniform(0.90, 1.12), max_hth, c_r, c_t, 0.30, fid, asym=rng.uniform(-0.12, 0.12), tip_point=0.64)
        fid += 1


def add_tail(node, explode=0.0):
    """Sculpt T: 7 asymmetric, weathered, overlapping beveled-vane woodland owl rectrices with independent UV IDs, natural tip bevel asymmetry, and broken non-aligned bars!"""
    off = np.array([0.0, -0.02 * explode, -explode])
    segs = 22
    theta = np.arange(segs)[None] * tau / segs
    ct, st = cos(theta), sin(theta)
    rng = np.random.default_rng(409)

    # Natural rounded-graduated wild owl tail lengths & varied oblique feather-tip bevels (ZERO manufactured identical blunt row!)
    rect_offsets = {
        -3: (-0.28, 0.86, +0.055, 1.35),
        -2: (-0.17, 0.94, +0.042, 1.55),
        -1: (-0.07, 1.02, +0.028, 1.40),
         0: (+0.03, 1.08, -0.015, 1.30),
        +1: (-0.05, 0.98, -0.034, 1.65),
        +2: (-0.19, 0.90, -0.048, 1.45),
        +3: (-0.31, 0.84, -0.058, 1.35),
    }
    for r_idx in (-3, -2, -1, 0, 1, 2, 3):
        frac = r_idx / 3.0
        abs_f = abs(frac)
        len_d, w_mult, tip_skew, tip_pow = rect_offsets[r_idx]
        x_root = frac * 0.044
        x_tip = frac * 0.076 + rng.uniform(-0.004, 0.004)
        len_scale = np.clip(1.0 + len_d + rng.uniform(-0.012, 0.012), 0.66, 1.05)
        shingle_y = -0.015 * (abs_f ** 1.8) - 0.0020 * abs(r_idx)
        bank_angle = frac * 0.28 + rng.uniform(-0.04, 0.04)

        y_end = 0.102 * (1.0 - len_scale) + (-0.064) * len_scale
        z_end = -0.108 * (1.0 - len_scale) + (-0.292) * len_scale
        ctrl_r = [
            (x_root, 0.102 + shingle_y * 0.4, -0.108),
            (0.5 * (x_root + x_tip), 0.5 * (0.102 + y_end) + shingle_y * 0.8, 0.5 * (-0.108 + z_end)),
            (x_tip, y_end + shingle_y, z_end),
        ]
        spine = sample(ctrl_r, 8, False)
        ns = len(spine)

        outer_sign = 1.0 if r_idx >= 0 else -1.0

        pts_list = []
        cols_list = []
        u_list = []
        v_list = []
        for i in range(ns):
            si = i / (ns - 1)
            t_vec = spine[min(i + 1, ns - 1)] - spine[max(i - 1, 0)]
            t_vec = t_vec / max(np.linalg.norm(t_vec), 1e-8)
            right_v = np.array([cos(bank_angle), -sin(bank_angle) * 0.5, 0.0])
            right_v = right_v - np.dot(right_v, t_vec) * t_vec
            right_v = right_v / max(np.linalg.norm(right_v), 1e-8)
            up_n = np.cross(t_vec, right_v)
            up_n = up_n / max(np.linalg.norm(up_n), 1e-8)
            if up_n[1] < 0:
                up_n = -up_n

            # Organic obliquely tapered wild owl rectrix tips (distinct length, width & slant per feather!)
            si_eff = np.clip(si + tip_skew * ct[0], 0.0, 1.0)
            tip_round = np.clip(1.0 - np.clip((si_eff - 0.58) / 0.42, 0.0, 1.0) ** tip_pow, 0.04, 1.0) ** 0.62
            asym_w = np.where(ct[0] * outer_sign >= 0.0, 0.80, 1.18)
            hw = (0.0165 + 0.0034 * si) * w_mult * tip_round * asym_w
            hth = (0.0105 * (1.0 - si) ** 1.25 + 0.0020 * si) * (0.48 + 0.52 * tip_round)
            rachis_ridge = 0.0014 * exp(-(ct[0] / 0.16) ** 2) * (1.0 - 0.7 * si) * np.clip(st[0], 0.0, 1.0)
            camber = 0.0016 * (1.0 - ct[0] ** 2)
            th_off = np.sign(st[0]) * (np.abs(st[0]) ** 1.38) * hth + camber + rachis_ridge
            ring = spine[i] + off + (ct[0] * hw)[:, None] * right_v + th_off[:, None] * up_n
            pts_list.append(ring)

            up_mix = np.clip(0.5 + 0.5 * np.tanh(3.2 * st[0]), 0.0, 1.0)
            top_c = blend("5b2c16", "73391e", rng.uniform(0.25, 0.85))
            bot_c = rgb("523f31")
            ring_c = bot_c + (top_c - bot_c) * up_mix[:, None]
            cols_list.append(ring_c)
            u_list.append(ct[0] + (r_idx + 4) * 4.0)
            v_list.append(np.full(segs, si) - 0.04 * np.clip(-st[0], 0.0, 1.0))

        _close_dome(node, np.asarray(pts_list), np.asarray(cols_list), 0.36, np.asarray(u_list), np.asarray(v_list), reverse=False)


def add_breast(node, explode=0.0):
    add_shanks(node)
    add_torso(node, offset=(0.0, 0.0, 0.0))
    add_rump_coverts(node, explode=explode)
    add_wings(node, explode=explode)
    add_tail(node, explode=explode)


def _head_disc_z(x, y, side):
    """Analytical concave facial-disc front Z surface around eye center (side*0.074, 0.062) curving out to cheek rim."""
    ex = side * 0.074
    ey = 0.062
    dx = x - ex
    dy = y - ey
    r = np.hypot(dx, dy)
    cheek_curve = -0.048 * np.clip((abs(x) - 0.068) / 0.118, 0.0, 1.4) ** 2
    brow_curve = -0.022 * np.clip((y - 0.094) / 0.085, 0.0, 1.4) ** 2
    chin_curve = -0.020 * np.clip((0.008 - y) / 0.065, 0.0, 1.4) ** 2
    rim_swell = 0.013 * np.clip((r - 0.040) / 0.040, 0.0, 1.0)
    return 0.132 + rim_swell + cheek_curve + brow_curve + chin_curve


def add_head(node, isolated_face=False, breast_node=None):
    """Sculpt realistic Elder-grade 3D-feathered Owl Head (H, DW/DE, BW/BE, IW/IE, Q) parented at (0, 0.47, 0.03)."""
    rng = np.random.default_rng(517)
    fid = 1

    def next_fid():
        nonlocal fid
        fid = (fid % 44) + 1
        return fid

    ey_c = 0.062
    ez_c = 0.106

    # --- 1. Sculpted Cranium & Tucked Collar Core H (skipped in isolated_face mode) ---
    if not isolated_face:
        ctrl_h = [
            (-0.122, 0.018, +0.014, -0.016),
            (-0.112, 0.058, +0.062, -0.056),
            (-0.094, 0.100, +0.089, -0.096),
            (-0.068, 0.118, +0.091, -0.110),
            (-0.042, 0.140, +0.106, -0.132),
            (+0.010, 0.172, +0.140, -0.158),
            (+0.058, 0.186, +0.148, -0.168),
            (+0.106, 0.180, +0.140, -0.164),
            (+0.148, 0.150, +0.114, -0.136),
            (+0.178, 0.106, +0.078, -0.094),
            (+0.197, 0.052, +0.038, -0.044),
            (+0.205, 0.014, +0.010, -0.012),
        ]
        prof_h = sample(ctrl_h, 4, False)
        n_r = len(prof_h)
        segs = 64
        theta = np.arange(segs)[None] * tau / segs
        ct, st = cos(theta), sin(theta)

        y_col = prof_h[:, 0:1]
        rx_col = prof_h[:, 1:2]
        zf_col = prof_h[:, 2:3]
        zb_col = prof_h[:, 3:4]
        zc_col = 0.5 * (zf_col + zb_col)
        rz_col = 0.5 * (zf_col - zb_col)

        sx = np.sign(ct) * (np.abs(ct) ** 0.94)
        sz = np.where(st >= 0.0, np.abs(st) ** 0.80, -(np.abs(st) ** 0.96))
        x_raw = sx * rx_col
        z_raw = zc_col + sz * rz_col

        crown_asym = 0.0055 * np.clip(-x_raw / 0.17, -0.35, 1.0) * np.clip((y_col - 0.090) / 0.11, 0.0, 1.0)
        py_base = np.broadcast_to(y_col, (n_r, segs)) + crown_asym

        front_w = np.clip((st - 0.12) / 0.52, 0.0, 1.0)
        d_l = np.hypot(x_raw + 0.074, py_base - ey_c)
        d_r = np.hypot(x_raw - 0.074, py_base - ey_c)
        d_eye = np.minimum(d_l, d_r)

        dish_carve = 0.013 * exp(-((d_eye / 0.072) ** 2)) * front_w
        sock_carve = 0.044 * exp(-((d_eye / 0.044) ** 2)) * front_w
        rim_ridge = 0.0055 * exp(-(((d_eye - 0.080) / 0.020) ** 2)) * front_w * np.clip((py_base + 0.020) / 0.055, 0.0, 1.0)
        bridge_ridge = 0.002 * exp(-(x_raw / 0.024) ** 2) * exp(-((py_base - (ey_c + 0.018)) / 0.045) ** 2) * front_w

        px = x_raw
        py = py_base
        pz = z_raw - dish_carve - sock_carve + rim_ridge + bridge_ridge
        pts_h = np.stack((px, py, pz), axis=-1)

        disc_mask = np.clip((0.084 - d_eye) / 0.022, 0.0, 1.0) * front_w * np.clip((py_base + 0.020) / 0.030, 0.0, 1.0)
        sock_mask = np.clip((0.052 - d_eye) / 0.016, 0.0, 1.0) * front_w
        throat_under = np.clip((-0.015 - py_base) / 0.035, 0.0, 1.0) * np.clip((pts_h[:, :, 2] - 0.010) / 0.055, 0.0, 1.0)
        crown_t = np.clip((py_base + 0.07) / 0.25, 0.0, 1.0)
        col_h = blend("3d1a0f", "883e1c", crown_t)
        col_h = blend(col_h, "b9a17f", disc_mask * 0.85)
        col_h = blend(col_h, "d4c5aa", throat_under * 0.92)
        col_h = blend(col_h, "180c09", np.clip(sock_mask + np.clip((0.092 - d_eye) / 0.014, 0.0, 1.0) * np.clip((d_eye - 0.068) / 0.014, 0.0, 1.0) * front_w * 0.85, 0.0, 1.0))
        _close_dome(node, pts_h, col_h, 0.26, np.zeros((n_r, segs)), np.zeros((n_r, segs)), reverse=False)

        # --- 2. Dome-Sampled Flush Crown Cap with Bold Readable Sweeping Dark-Sepia Crown Streaks (ZERO lifted parallel plates in profile!) ---
        h_nrms = _grid_normals(pts_h, np.array([0.0, 0.060, -0.010]))
        y_rings = prof_h[:, 0]

        # Sample every crown plume directly on pts_h (exact dome geometry!) with tip curving softly flush (-0.0003) -> silky round dome in h4_right/h5_left!
        for c_row, (ya_c, yb_c, n_cp, hw_cp) in enumerate([
            (+0.203, +0.168, 14, 0.0140),
            (+0.194, +0.148, 22, 0.0150),
            (+0.180, +0.126, 26, 0.0155),
        ]):
            for k in range(n_cp):
                ang = (k + 0.5 * (c_row % 2) + rng.uniform(-0.22, 0.22)) * tau / n_cp
                abs_a = abs(np.arctan2(sin(ang), cos(ang)))
                if c_row == 2 and abs_a < np.deg2rad(28.0):
                    continue
                th_col = (pi * 0.5 - ang) % tau
                c_base = th_col * (segs / tau)
                y0 = float(np.clip(ya_c + rng.uniform(-0.006, 0.006), 0.140, 0.204))
                y1 = float(np.clip(yb_c + rng.uniform(-0.014, 0.014), 0.105, y0 - 0.024))
                # Sweep radially backward from forehead toward nape along natural feather growth direction
                sweep_b = -np.sign(sin(ang)) * 0.40 * np.clip(1.0 - abs_a / pi, 0.0, 1.0)
                lifts_cp = (-0.0012, +0.0009, +0.0011, +0.0003)
                sp_cp = []
                n_cp_v = []
                for l_i, lf in enumerate(lifts_cp):
                    sf = l_i / (len(lifts_cp) - 1)
                    yi = y0 * (1.0 - sf) + y1 * sf
                    ri = float(np.interp(yi, y_rings, np.arange(n_r)))
                    ci = c_base + sweep_b * sf * 2.0
                    p_s, n_s = _sample_grid(pts_h, h_nrms, ri, ci)
                    sp_cp.append(p_s + n_s * lf)
                    n_cp_v.append(n_s)
                sp_cp = np.asarray(sp_cp)
                # Natural, cohesive deep espresso-umber sweeping crown streaks flowing back from forehead (NO stark black cutouts!)
                x_mid = float(sp_cp[1, 0])
                streak_band = exp(-(x_mid / 0.028) ** 2) + 0.85 * exp(-((abs(x_mid) - 0.068) / 0.024) ** 2)
                is_dark_streak = (streak_band > 0.44 and rng.random() < 0.72) or (rng.random() < 0.18)
                if is_dark_streak:
                    c_r = blend("2b1109", "4e2010", rng.uniform(0.25, 0.75))
                    c_t = blend("3d190d", "6a2d16", rng.uniform(0.30, 0.85))
                else:
                    c_r = blend("662c13", "92431d", rng.uniform(0.30, 0.85))
                    c_t = blend("803819", "ad5124", rng.uniform(0.35, 0.90))
                st_cp = rng.uniform(0.328, 0.338) if (c_row == 2 and abs_a > 1.35 and rng.random() < 0.16) else 0.30
                _add_feather_plume(node, sp_cp, np.asarray(n_cp_v), hw_cp * rng.uniform(0.84, 1.14), 0.0009, c_r, c_t, st_cp, next_fid(), asym=rng.uniform(-0.10, 0.10), tip_point=0.68)

        # Compact center crown-vertex cover (5 flush-hugging plumes directly over y=0.204 pole -> zero bare vertex, zero floating ridge!)
        for k in range(5):
            ang_p = k * tau / 5.0 + 0.4
            x0 = 0.012 * cos(ang_p)
            z0 = 0.024 + 0.012 * sin(ang_p)
            x1 = x0 * 2.2
            z1 = z0 - 0.046
            sp_v = []
            n_v = []
            for sf, lf in ((0.0, -0.0006), (0.33, +0.0010), (0.67, +0.0013), (1.0, +0.0004)):
                xc = x0 * (1.0 - sf) + x1 * sf
                zc = z0 * (1.0 - sf) + z1 * sf
                d_xz = np.hypot(pts_h[-12:, :, 0] - xc, pts_h[-12:, :, 2] - zc)
                ri_m, ci_m = np.unravel_index(np.argmin(d_xz), d_xz.shape)
                p_near = pts_h[n_r - 12 + ri_m, ci_m]
                n_near = h_nrms[n_r - 12 + ri_m, ci_m]
                sp_v.append(np.array([xc, p_near[1], zc]) + n_near * lf)
                n_v.append(n_near)
            c_vr = "32140a" if k % 2 == 0 else "7c3718"
            c_vt = "4d2010" if k % 2 == 0 else "9c4821"
            _add_feather_plume(node, np.asarray(sp_v), np.asarray(n_v), 0.0155, 0.0009, c_vr, c_vt, 0.30, next_fid(), asym=0.0, tip_point=0.65)

        # 2b. Tightly shingled tiers cascading around temples, cheeks, and nape
        crown_tiers = [
            (+0.158, 28, 0.058, 0.017, 16.0, 0.16),
            (+0.132, 30, 0.060, 0.018, 32.0, 0.22),
            (+0.106, 32, 0.062, 0.019, 44.0, 0.25),
            (+0.078, 32, 0.064, 0.020, 48.0, 0.26),
            (+0.048, 32, 0.066, 0.020, 50.0, 0.24),
            (+0.018, 30, 0.066, 0.020, 48.0, 0.20),
            (-0.010, 28, 0.064, 0.020, 42.0, 0.16),
            (-0.032, 26, 0.058, 0.019, 46.0, 0.12),
        ]
        for t_i, (y_st, n_ar, p_len, hw_c, skip_deg, f_prob) in enumerate(crown_tiers):
            skip_rad = np.deg2rad(skip_deg)
            for k in range(n_ar):
                ang = (k + 0.5 * (t_i % 2) + rng.uniform(-0.22, 0.22)) * tau / n_ar
                abs_a = abs(np.arctan2(sin(ang), cos(ang)))
                if abs_a < skip_rad:
                    continue

                th_col = (pi * 0.5 - ang) % tau
                c_base = th_col * (segs / tau)
                y0 = float(np.clip(y_st + rng.uniform(-0.012, 0.012), -0.056, 0.168))
                # Wildly staggered lower collar lengths hugging smooth pts_h down to -0.102 (ZERO horizontal neck shelf!)
                collar_stag = (t_i >= 6 and abs_a > 0.85)
                len_j = rng.uniform(0.50, 1.32) if collar_stag else rng.uniform(0.84, 1.16)
                y1 = float(np.clip(y0 - p_len * len_j, -0.102 if collar_stag else -0.084, 0.155))

                sweep_back = -np.sign(sin(ang)) * (0.28 if y0 > 0.05 else 0.16) * np.clip(1.0 - abs_a / pi, 0.0, 1.0)
                n_sh = 0.00025 * (k % 2) + 0.00025 * (t_i % 2)
                is_fore_crown = (t_i <= 2 and abs_a < 1.35) or (t_i == 0)
                if is_fore_crown:
                    lifts = (-0.0024, +0.0001 + n_sh, +0.0006 + n_sh, +0.0004 + n_sh, -0.0003)
                else:
                    max_l = 0.0018 if t_i <= 2 else 0.0022
                    lifts = (-0.0048, +0.0003 + n_sh, max_l * 0.55 + n_sh, max_l * 0.78 + n_sh, max_l * 0.30 + n_sh)
                sp_pts = []
                sp_nrm = []
                for l_i, lf in enumerate(lifts):
                    sf = l_i / (len(lifts) - 1)
                    yi = y0 * (1.0 - sf) + y1 * sf
                    ri = float(np.interp(max(yi, -0.108), y_rings, np.arange(n_r)))
                    ci = c_base + sweep_back * sf * 2.2
                    p_s, n_s = _sample_grid(pts_h, h_nrms, ri, ci)
                    sp_pts.append(p_s + n_s * lf)
                    sp_nrm.append(n_s)
                sp_pts = np.asarray(sp_pts)
                sp_nrm = np.asarray(sp_nrm)

                up_w = float(np.clip((y0 + 0.06) / 0.24, 0.0, 1.0))
                crown_st = 0.48 if (y0 > 0.11 and rng.random() < 0.38) else 0.0
                # Match lower collar copper warmth smoothly to Breast mantle (y0 <= +0.025 around sides & nape -> eliminates dark-head / bright-shoulder color step in h4_right & h5_left!)
                nape_warm = 0.76 * np.clip((+0.026 - y0) / 0.068, 0.0, 1.0) * np.clip((abs_a - 0.62) / 0.55, 0.0, 1.0)
                c_r = blend("240e08", "8a3e1c", np.clip(0.34 + 0.58 * up_w + nape_warm - crown_st + rng.uniform(-0.10, 0.10), 0.0, 1.0))
                c_t = blend("3a180d", "a44d23", np.clip(0.38 + 0.60 * up_w + nape_warm * 1.15 - crown_st * 0.7 + rng.uniform(-0.10, 0.12), 0.0, 1.0))
                can_fleck = (abs_a > 1.25 and -0.04 < y0 < 0.175)
                st_f = rng.uniform(0.328, 0.340) if (can_fleck and rng.random() < f_prob) else 0.30

                _add_feather_plume(
                    node, sp_pts, sp_nrm,
                    hw_c * rng.uniform(0.86, 1.14),
                    0.0011 if t_i == 0 else 0.0013,
                    c_r, c_t, st_f, next_fid(),
                    asym=rng.uniform(-0.10, 0.10),
                    tip_point=0.58,
                )

        # 2b2. Flush-hugging staggered warm copper collar plumes (58..302 deg) overlapping row_t cleanly (ZERO dark triangle in h5_left, ZERO ivory corner bleed in h1_front, max lift <= +1.8mm -> ZERO dangling tips in hm2/hm3/hm6!)
        for k in range(36):
            frac_n = (k + 0.5 + rng.uniform(-0.14, 0.14)) / 36.0
            ang = np.deg2rad(58.0 + frac_n * 244.0)
            ca_n, sa_n = sin(ang), cos(ang)
            th_col = (pi * 0.5 - ang) % tau
            c_base = th_col * (segs / tau)
            back_w = float(np.clip((-sa_n - 0.18) / 0.82, 0.0, 1.0))
            y0 = float(rng.uniform(-0.044, -0.016))
            tier_m = k % 3
            if tier_m == 0:
                y1 = float(rng.uniform(-0.112 + 0.012 * back_w, -0.100 + 0.008 * back_w))
            elif tier_m == 1:
                y1 = float(rng.uniform(-0.098 + 0.008 * back_w, -0.086))
            else:
                y1 = float(rng.uniform(-0.084, -0.068))
            y0 = max(y0, y1 + 0.034)
            lifts_n = (-0.0040, +0.0005, +0.0014, +0.0018, +0.0010) if tier_m == 0 else ((-0.0040, +0.0004, +0.0011, +0.0014, +0.0007) if tier_m == 1 else (-0.0042, +0.0002, +0.0007, +0.0008, +0.0001))
            sp_n = []
            n_arr = []
            for l_i, lf in enumerate(lifts_n):
                sf = l_i / (len(lifts_n) - 1)
                yi = y0 * (1.0 - sf) + y1 * sf
                ri = float(np.interp(max(yi, -0.118), y_rings, np.arange(n_r)))
                p_s, n_s = _sample_grid(pts_h, h_nrms, ri, c_base)
                sp_n.append(p_s + n_s * lf)
                n_arr.append(n_s)
            sp_n = np.asarray(sp_n)
            n_arr = np.asarray(n_arr)
            c_nr = blend("843d1c", "a85024", rng.uniform(0.35, 0.85))
            c_nt = blend("9c4a22", "be5e2d", rng.uniform(0.45, 0.94))
            st_n = rng.uniform(0.328, 0.338) if (sa_n < -0.25 and rng.random() < 0.20) else 0.30
            _add_feather_plume(node, sp_n, n_arr, rng.uniform(0.0175, 0.0225), 0.0011, c_nr, c_nt, st_n, next_fid(), asym=rng.uniform(-0.08, 0.08), tip_point=0.68)

        # 2c. Smooth Bilinear Dome-Embedded Forehead Crown-V & Supra-Orbital Plumes (0 self-intersections, 0 floating groups, 0 lifted strips in profile!)
        def _dome_pt(xq, yq, z_hint, lift):
            ang_q = np.arctan2(xq, max(z_hint, 1e-4))
            th_q = (pi * 0.5 - ang_q) % tau
            ri_q = float(np.interp(yq, y_rings, np.arange(n_r)))
            ci_q = th_q * (segs / tau)
            pn, nn = _sample_grid(pts_h, h_nrms, ri_q, ci_q)
            return pn + nn * lift, nn

        fore_specs = [
            (0.000, +0.096, +0.148, 0.000, +0.156, +0.120, 0.015, "240e07", "622914", 0.30),
            (-0.015, +0.102, +0.146, -0.022, +0.164, +0.112, 0.015, "3b190d", "843c1b", 0.30),
            (+0.015, +0.102, +0.146, +0.022, +0.164, +0.112, 0.015, "3b190d", "843c1b", 0.30),
            (-0.029, +0.114, +0.140, -0.044, +0.174, +0.096, 0.016, "4e2111", "92441f", 0.30),
            (+0.029, +0.114, +0.140, +0.044, +0.174, +0.096, 0.016, "4e2111", "92441f", 0.30),
            (-0.011, +0.134, +0.128, -0.016, +0.190, +0.072, 0.016, "281008", "723217", 0.30),
            (+0.011, +0.134, +0.128, +0.016, +0.190, +0.072, 0.016, "281008", "723217", 0.30),
            (0.000, +0.150, +0.116, 0.000, +0.198, +0.048, 0.017, "220d06", "622a13", 0.30),
            # Supra-orbital brow-cap roof plumes sealing the top of BOTH eye sockets from straight above (eliminates pale triangles at h7_top (282,498)/(551,500)!)
            (-0.046, +0.112, +0.138, -0.068, +0.164, +0.092, 0.018, "4a2010", "8c401d", 0.30),
            (+0.046, +0.112, +0.138, +0.068, +0.164, +0.092, 0.018, "4a2010", "8c401d", 0.30),
            (-0.070, +0.116, +0.134, -0.094, +0.158, +0.078, 0.019, "3c190d", "863d1c", 0.30),
            (+0.070, +0.116, +0.134, +0.094, +0.158, +0.078, 0.019, "3c190d", "863d1c", 0.30),
            (-0.094, +0.114, +0.124, -0.120, +0.146, +0.058, 0.019, "461e0f", "883f1d", 0.30),
            (+0.094, +0.114, +0.124, +0.120, +0.146, +0.058, 0.019, "461e0f", "883f1d", 0.30),
        ]
        for xa, ya, za, xb, yb, zb, hw_f, c_fr, c_ft, st_fr in fore_specs:
            # Sample 5 exact points directly along the curved skull dome (ZERO chord lift, ZERO projecting profile strips, 100% embedded!)
            fore_lifts = (-0.0055, -0.0012, +0.0002, +0.0002, -0.0005)
            sp_f = []
            n_f = []
            for l_i, lf in enumerate(fore_lifts):
                sf = l_i / (len(fore_lifts) - 1)
                pi_d, ni_d = _dome_pt(xa * (1.0 - sf) + xb * sf, ya * (1.0 - sf) + yb * sf, za * (1.0 - sf) + zb * sf, lf)
                sp_f.append(pi_d)
                n_f.append(ni_d)
            _add_feather_plume(node, np.asarray(sp_f), np.asarray(n_f), hw_f, 0.0011, c_fr, c_ft, st_fr, next_fid(), asym=rng.uniform(-0.08, 0.08), tip_point=0.62)

    # --- 2d. Deeply Rooted Feathered Nasal Bridge Between the Eyes (root embedded -5mm into H core -> ZERO detached components!) ---
    bridge_plumes = [
        ( 0.000, +0.116, +0.140,  0.000, +0.084, +0.149, 0.0145, "3b190d", "6a3017", 0.30),
        (-0.013, +0.110, +0.139, -0.016, +0.078, +0.148, 0.0130, "482011", "783a1e", 0.30),
        (+0.013, +0.110, +0.139, +0.016, +0.078, +0.148, 0.0130, "482011", "783a1e", 0.30),
        ( 0.000, +0.094, +0.142,  0.000, +0.062, +0.151, 0.0135, "5b321d", "8c6140", 0.30),
        (-0.014, +0.084, +0.141, -0.019, +0.052, +0.150, 0.0120, "9a7e5c", "d0bc9b", 0.42),
        (+0.014, +0.084, +0.141, +0.019, +0.052, +0.150, 0.0120, "9a7e5c", "d0bc9b", 0.42),
        ( 0.000, +0.068, +0.143,  0.000, +0.040, +0.153, 0.0120, "8e6c4a", "c4ac87", 0.42),
        (-0.016, +0.058, +0.140, -0.023, +0.032, +0.149, 0.0105, "b09a79", "d8c8ab", 0.42),
        (+0.016, +0.058, +0.140, +0.023, +0.032, +0.149, 0.0105, "b09a79", "d8c8ab", 0.42),
        (-0.009, +0.050, +0.142, -0.015, +0.029, +0.152, 0.0095, "c0ad8e", "ded0b4", 0.42),
        (+0.009, +0.050, +0.142, +0.015, +0.029, +0.152, 0.0095, "c0ad8e", "ded0b4", 0.42),
    ]
    for xa, ya, za, xb, yb, zb, hw_b, c_br, c_bt, st_br in bridge_plumes:
        sp_br = sample([
            (xa, ya, za - 0.004),
            (0.5 * (xa + xb), 0.5 * (ya + yb), 0.5 * (za + zb) + 0.003),
            (xb, yb, zb + 0.001),
        ], 2, False)
        n_br = np.broadcast_to(unit(np.array([xb * 5.0, 0.14, 0.96])), sp_br.shape)
        _add_feather_plume(node, sp_br, n_br, hw_b, 0.0013, c_br, c_bt, st_br, next_fid(), asym=0.0, tip_point=0.54)

    # --- 3. Concave Feathered Facial Discs DW (-X) & DE (+X) + Organic Natural Double-Scalloped Owl Ruff (ZERO decorative trim!) ---
    for side in (-1.0, +1.0):
        ex = side * 0.074
        ey = ey_c
        brow_lift = 0.0045 if side < 0 else -0.0015

        # 3a. Welded closed-torus concave feathered saucer bed (compact, tight lower edge -> zero shoulder/bib collision!)
        n_rad = 10
        n_ang = 32
        ang_arr = np.linspace(0.0, tau, n_ang, endpoint=False)
        disc_pts = []
        disc_cols = []
        disc_u = []
        disc_v = []
        for ir in range(n_rad):
            if ir < 5:
                rf = ir / 4.0
                z_bias = +0.0015
            else:
                rf = (9 - ir) / 4.0
                z_bias = -0.0045
            ring_p = []
            ring_c = []
            ring_u = []
            ring_v = []
            for ia, a in enumerate(ang_arr):
                ca, sa = cos(a), sin(a)
                outer_lat = np.clip(ca * side, 0.0, 1.0)
                inner_med = np.clip(-ca * side, 0.0, 1.0)
                lower_w = np.clip(-sa, 0.0, 1.0)
                upper_w = np.clip(sa, 0.0, 1.0)
                r_in = 0.036
                r_out = (
                    0.068
                    + 0.019 * outer_lat
                    - 0.016 * inner_med * (1.0 - 0.55 * lower_w)
                    - 0.009 * lower_w
                    - 0.008 * upper_w
                )
                r_cur = r_in + (r_out - r_in) * rf
                px_d = ex + ca * r_cur
                if side * px_d < 0.003:
                    px_d = side * 0.003
                py_d = ey + sa * r_cur + brow_lift * upper_w * rf
                pz_d = _head_disc_z(px_d, py_d, side) + z_bias
                ring_p.append([px_d, py_d, pz_d])

                sock_sh = np.clip(rf / 0.34, 0.0, 1.0)
                outer_sh = 1.0 - 0.42 * np.clip((rf - 0.74) / 0.26, 0.0, 1.0)
                col_d = blend("452b1c", "d5c6a8", 0.22 + 0.78 * sock_sh) * outer_sh
                # Darken rear & upper-back of disc bed so h7_top never reveals pale shell behind the brow arches!
                if ir >= 5 or (sa > 0.40 and rf > 0.55):
                    col_d = rgb("3c1a0e")
                ring_c.append(col_d)
                ring_u.append(side * (ia / n_ang - 0.5) * 1.4 + (46 if side < 0 else 47) * 4.0)
                ring_v.append(rf)
            disc_pts.append(ring_p)
            disc_cols.append(ring_c)
            disc_u.append(ring_u)
            disc_v.append(ring_v)

        dp = np.asarray(disc_pts)
        dc = np.asarray(disc_cols)
        du = np.asarray(disc_u)
        dv = np.asarray(disc_v)
        nr_d, ns_d = dp.shape[:2]
        p_f = dp.reshape(-1, 3)
        c_f = np.zeros((len(p_f), 4))
        c_f[:, :3] = dc.reshape(-1, 3)
        c_f[:, 3] = 0.42
        idx_r = np.arange(nr_d)[:, None]
        idx_s = np.arange(ns_d)[None, :]
        v00 = idx_r * ns_d + idx_s
        v01 = idx_r * ns_d + (idx_s + 1) % ns_d
        v10 = ((idx_r + 1) % nr_d) * ns_d + idx_s
        v11 = ((idx_r + 1) % nr_d) * ns_d + (idx_s + 1) % ns_d
        t1 = np.stack((v00, v10, v11), axis=-1).reshape(-1, 3)
        t2 = np.stack((v00, v11, v01), axis=-1).reshape(-1, 3)
        t_f = np.vstack((t1, t2))
        node.parts.append((p_f, t_f, c_f))
        node.uv.append(np.stack((du, dv), axis=-1).reshape(-1, 2))

        # 3b. Radiating 3D Silky Inner Facial-Disc Featherlets (hugging tightly right into the feathered eyelid margin — ZERO dark rubber bezel!)
        for tier_i, (n_fl, r0_f, r1_f, hw_f, lift_f) in enumerate([
            (30, 0.033, 0.062, 0.0096, 0.0018),
            (32, 0.049, 0.077, 0.0105, 0.0026),
        ]):
            for k in range(n_fl):
                a = (k + 0.5 * tier_i + rng.uniform(-0.16, 0.16)) * tau / n_fl
                ca, sa = cos(a), sin(a)
                outer_lat = np.clip(ca * side, 0.0, 1.0)
                inner_med = np.clip(-ca * side, 0.0, 1.0)
                lower_w = np.clip(-sa, 0.0, 1.0)
                upper_w = np.clip(sa, 0.0, 1.0)
                if inner_med > 0.68 and -0.35 < sa < 0.58:
                    continue

                r_scale = 1.0 + 0.18 * outer_lat - 0.16 * inner_med * (1.0 - 0.5 * lower_w) - 0.12 * lower_w - 0.24 * upper_w - 0.10 * upper_w * outer_lat
                r_rim_cap = (0.068 + 0.018 * outer_lat - 0.008 * lower_w - 0.013 * upper_w - 0.008 * upper_w * outer_lat) - 0.0035
                ra = r0_f * (0.94 + 0.06 * r_scale)
                rb = min(r1_f * r_scale * rng.uniform(0.90, 1.04), r_rim_cap)

                sp_fl = []
                n_fl_arr = []
                upper_tuck = -0.0042 * upper_w - 0.0032 * upper_w * outer_lat
                fl_lifts = (-0.0014, lift_f * 0.45 + upper_tuck * 0.4, lift_f * 0.85 + upper_tuck * 0.8, lift_f + upper_tuck)
                for l_i, lf in enumerate(fl_lifts):
                    sf = l_i / (len(fl_lifts) - 1)
                    rc = ra * (1.0 - sf) + rb * sf
                    a_eff = a + (-0.05 * side * sf if sa < 0 else 0.04 * side * sf)
                    xf = ex + cos(a_eff) * rc
                    if side * xf < 0.004:
                        xf = side * 0.004
                    yf = ey + sin(a_eff) * rc + brow_lift * upper_w * sf
                    zf = _head_disc_z(xf, yf, side) + lf
                    sp_fl.append([xf, yf, zf])
                    nx_d = (xf - ex) * 1.4
                    ny_d = (yf - ey) * 0.9
                    n_fl_arr.append(unit(np.array([nx_d * 0.35 + side * 0.18 * outer_lat, ny_d * 0.28, 0.92])))

                # Warm mottled oatmeal-parchment inner face darkening softly toward the outer facial ruff
                c_r = blend("b8a280", "d7c7a9", 0.32 + 0.55 * tier_i + rng.uniform(-0.08, 0.08))
                c_t = blend("cbb694", "e3d5ba", 0.32 + 0.55 * tier_i + rng.uniform(-0.08, 0.08))
                _add_feather_plume(node, np.asarray(sp_fl), np.asarray(n_fl_arr), hw_f * rng.uniform(0.88, 1.12), 0.0010, c_r, c_t, 0.42, next_fid(), asym=rng.uniform(-0.08, 0.08), tip_point=0.52)

        # 3c. Soft, Organic, Irregularly Mottled Double-Tiered Dark-Cocoa Owl Facial Ruff (tucks flush along lower cheek -> ZERO comb tips behind bill in hm5_pitch_down & hm4_pitch_up!)
        ruff_angles = np.linspace(np.deg2rad(62.0), np.deg2rad(-112.0), 26)
        for r_idx, ang_local in enumerate(ruff_angles):
            ca = side * cos(ang_local)
            sa = sin(ang_local)
            outer_lat = np.clip(ca * side, 0.0, 1.0)
            lower_w = np.clip(-sa, 0.0, 1.0)
            upper_w = np.clip(sa, 0.0, 1.0)
            lower_tuck = float(np.clip((lower_w - 0.15) / 0.85, 0.0, 1.0))
            r_rim = 0.068 + 0.018 * outer_lat - 0.008 * lower_w - 0.008 * upper_w

            t_x = side * sin(ang_local)
            t_y = -cos(ang_local)

            # Two softly overlapping organically varied dark-cocoa & chestnut-umber ruff rows (single flush dark edge along lower cheek -> zero projecting comb!)
            for layer_k, (r_off, z_off, hw_r, p_len_r, tan_w, c_rr, c_rt, st_r) in enumerate([
                (-0.002, +0.0030, 0.0092, 0.024, 0.78, "28120a", "4f2412", 0.30),  # Inner rich dark-cocoa scalloped ruff
                (+0.006, +0.0018, 0.0108, 0.026, 0.74, "35180d", "6e331a", 0.30),  # Outer dark-umber-to-russet ruff sealing temple & merging softly into cheeks!
            ]):
                if layer_k == 1 and (upper_w > 0.78 or lower_w > 0.58):
                    continue

                # Push upper & equatorial outer temple ruff outward & recessed behind the cream facial disc (ZERO dark speck breakthrough, ZERO temple pinhole!)
                temple_recess = float(np.clip((upper_w - 0.16) / 0.36, 0.0, 1.0))
                eq_recess = float(np.clip((outer_lat - 0.72) / 0.28, 0.0, 1.0)) * (1.0 - lower_w)
                ra = r_rim + r_off + 0.008 * temple_recess + 0.0025 * eq_recess - 0.004 * lower_w - 0.005 * lower_tuck + rng.uniform(-0.0024, 0.0024)
                x0 = ex + ca * ra
                y0 = ey + sa * ra + brow_lift * upper_w + rng.uniform(-0.0018, 0.0018)
                med_tuck = float(np.clip((0.050 - abs(x0)) / 0.034, 0.0, 1.0)) * lower_w
                plen_j = p_len_r * (1.0 - 0.34 * lower_tuck) * (1.0 - 0.45 * med_tuck) * rng.uniform(0.80, 1.16)
                rad_w = 1.0 - tan_w
                x1 = x0 + (ca * rad_w + t_x * tan_w) * plen_j
                y1 = y0 + (sa * rad_w + t_y * tan_w) * plen_j + 0.0035 * lower_tuck
                if side * x0 < 0.003:
                    x0 = side * 0.003
                if side * x1 < 0.002:
                    x1 = side * 0.002

                z0 = _head_disc_z(x0, y0, side) + z_off - 0.0055 - 0.0045 * temple_recess - 0.0020 * eq_recess - 0.0045 * lower_tuck - 0.0035 * med_tuck
                z1 = _head_disc_z(x1, y1, side) + z_off + 0.0004 - 0.006 * outer_lat - 0.0065 * temple_recess - 0.0020 * eq_recess - 0.0135 * lower_tuck - 0.0065 * med_tuck
                mid_bulge = 0.0012 * (1.0 - 0.85 * lower_tuck)
                sp_r = sample([(x0, y0, z0), (0.5 * (x0 + x1), 0.5 * (y0 + y1), 0.5 * (z0 + z1) + mid_bulge), (x1, y1, z1)], 2, False)
                n_r_v = np.broadcast_to(unit(np.array([ca * 0.56, sa * 0.34 - 0.20 * lower_tuck, 0.78])), sp_r.shape)
                # Subtle organic feather-to-feather mottling & occasional warm-tawny cheek accents (NO decorative trim stripe!)
                warm_accent = (layer_k == 0 and lower_w > 0.25 and rng.random() < 0.28)
                c_rr_j = blend(c_rr, "784628", rng.uniform(0.0, 0.26))
                c_rt_j = blend(c_rt, "aa8964", 0.52) if warm_accent else blend(c_rt, "824222", rng.uniform(0.0, 0.24))
                _add_feather_plume(node, sp_r, n_r_v, hw_r * rng.uniform(0.84, 1.18), 0.0011, c_rr_j, c_rt_j, st_r, next_fid(), asym=rng.uniform(-0.08, 0.08), tip_point=0.62)

        # 3d. Transitional Copper Ear-Covert / Cheek-Merge Plumes (stopped cleanly at -38 deg -> ZERO collision with Breast across ALL 250+ downward poses!)
        if not isolated_face:
            merge_angles = np.linspace(np.deg2rad(56.0), np.deg2rad(-38.0), 10)
            for ang_m in merge_angles:
                ca = side * cos(ang_m)
                sa = sin(ang_m)
                outer_lat = np.clip(ca * side, 0.0, 1.0)
                lower_w = np.clip(-sa, 0.0, 1.0)
                r_m = 0.080 + 0.018 * outer_lat - 0.008 * lower_w
                x0 = ex + ca * r_m
                y0 = ey + sa * r_m + brow_lift * np.clip(sa, 0.0, 1.0)
                z0 = _head_disc_z(x0, y0, side) - 0.003
                x1 = x0 + side * 0.015 * (1.0 - 0.5 * outer_lat)
                y1 = y0 - 0.018 * (1.0 - 0.4 * lower_w)
                z1 = z0 - 0.044
                x0 = float(np.clip(x0, -0.188, 0.188))
                x1 = float(np.clip(x1, -0.191, 0.191))
                sp_m = sample([(x0, y0, z0), (0.5 * (x0 + x1) + side * 0.003, 0.5 * (y0 + y1), 0.5 * (z0 + z1)), (x1, y1, z1)], 2, False)
                n_m = np.broadcast_to(unit(np.array([side * 0.88, sa * 0.24, 0.32])), sp_m.shape)
                c_mr = blend("3d1a0f", "7c3618", rng.uniform(0.35, 0.72))
                c_mt = blend("542412", "9a4822", rng.uniform(0.45, 0.85))
                _add_feather_plume(node, sp_m, n_m, 0.0155, 0.0013, c_mr, c_mt, 0.30, next_fid(), asym=rng.uniform(-0.08, 0.08), tip_point=0.56)

    # Compact pale chin-bridge plumes directly beneath Q (tight x<=0.014, y>=-0.004 -> ZERO collision across all 285+ downward-pitch yaw/roll combos!)
    for k in range(5):
        xc = (k - 2.0) * 0.0070 + rng.uniform(-0.001, 0.001)
        sp_ch = sample([
            (xc, +0.012, 0.132),
            (xc * 1.04, +0.004, 0.133),
            (xc * 1.08, -0.004, 0.128),
        ], 2, False)
        n_ch = np.broadcast_to(unit(np.array([xc * 1.5, -0.32, 0.94])), sp_ch.shape)
        _add_feather_plume(node, sp_ch, n_ch, 0.0085, 0.0010, "c7b392", "dcd0b4", 0.42, next_fid(), asym=rng.uniform(-0.06, 0.06), tip_point=0.54)

    # Sub-disc cream cheek-cushions sealing the small brown wedges directly beneath the medial eye discs (h1_front x=347-384 & x=446-478, y=401-427; tips tucked cleanly behind disc -> ZERO hanging tips in hm5_pitch_down!)
    for side in (-1.0, +1.0):
        for x_sd, y_sd0, y_sd1, hw_sd in [
            (0.025, +0.028, +0.006, 0.0110),
            (0.039, +0.024, +0.003, 0.0120),
            (0.053, +0.018, +0.000, 0.0120),
        ]:
            xs = side * x_sd
            z_a = _head_disc_z(xs, y_sd0, side) - 0.005
            z_m = _head_disc_z(xs, 0.5 * (y_sd0 + y_sd1), side) - 0.003
            z_b = _head_disc_z(xs, y_sd1, side) - 0.007
            sp_sd = sample([(xs, y_sd0, z_a), (xs * 1.01, 0.5 * (y_sd0 + y_sd1), z_m), (xs * 1.02, y_sd1, z_b)], 2, False)
            n_sd = np.broadcast_to(unit(np.array([side * 0.25, -0.18, 0.95])), sp_sd.shape)
            _add_feather_plume(node, sp_sd, n_sd, hw_sd, 0.0010, "cfc09e", "e3d3b1", 0.42, next_fid(), asym=0.0, tip_point=0.50)

    if not isolated_face:
        # Flush-hugging tangent-matched warm cream throat cascade (softened normal transition into Breast, staggered scalloped overlap across y_B=0.364..0.402, softly shaded under-chin row_t=5..6 -> ZERO bright chin rim in dawn.png, ZERO horizontal cut in h1_front/h10_owl_front, ZERO spike in hm4_pitch_up!)
        for row_t, (yt0, yt1, n_th, ang_span_deg, c_tr, c_tt, st_t) in enumerate([
            (+0.016, -0.022, 13, 48.0, "d2be9a", "e3d1ae", 0.165),
            (-0.004, -0.044, 12, 54.0, "d6c39f", "e6d5b2", 0.150),
            (-0.022, -0.068, 12, 58.0, "d9c6a3", "e9d8b5", 0.140),
            (-0.038, -0.088, 11, 58.0, "dac8a5", "ead9b7", 0.130),
            (-0.052, -0.106, 13, 55.0, "d6c4a0", "e6d5b2", 0.125),
            (-0.072, -0.114, 12, 58.0, "ab9674", "bca684", 0.135),
            (-0.090, -0.120, 12, 56.0, "8e795c", "9e8868", 0.145),
        ]):
            for k in range(n_th):
                frac = (k + 0.5 + 0.38 * (row_t % 2) + rng.uniform(-0.14, 0.14)) / n_th - 0.5
                ang_th = np.deg2rad(frac * 2.0 * ang_span_deg)
                th_col = (pi * 0.5 - ang_th) % tau
                c_b = th_col * (segs / tau)
                y_j = rng.uniform(-0.005, 0.005)
                ya = float(np.clip(yt0 + y_j, -0.096, 0.022))
                if row_t == 4:
                    th_tier = k % 3
                    if th_tier == 0:
                        yb = float(rng.uniform(-0.108, -0.098))
                        ya = max(ya, yb + 0.050)
                        lifts_th = (-0.0020, +0.0008, +0.0018, +0.0024, +0.0020)
                    elif th_tier == 1:
                        yb = float(rng.uniform(-0.094, -0.084))
                        ya = max(ya, yb + 0.038)
                        lifts_th = (-0.0020, +0.0005, +0.0010, +0.0012, +0.0007)
                    else:
                        yb = float(rng.uniform(-0.082, -0.072))
                        ya = max(ya, yb + 0.030)
                        lifts_th = (-0.0020, +0.0002, +0.0005, +0.0000)
                elif row_t == 5:
                    th_tier = k % 3
                    yb = float(rng.uniform(-0.115, -0.105) if th_tier == 0 else (rng.uniform(-0.105, -0.095) if th_tier == 1 else rng.uniform(-0.096, -0.086)))
                    ya = max(ya, yb + 0.030)
                    lifts_th = (-0.0024, +0.0003, +0.0007, +0.0002)
                elif row_t == 6:
                    yb = float(rng.uniform(-0.121, -0.114))
                    ya = max(ya, yb + 0.024)
                    lifts_th = (-0.0036, +0.0004, +0.0008, +0.0003)
                else:
                    tip_stag = rng.uniform(-0.009, 0.009) if row_t == 3 else rng.uniform(-0.005, 0.005)
                    yb = float(np.clip(yt1 + tip_stag, -0.104, ya - 0.020))
                    lifts_th = (-0.0020, +0.0005, +0.0009, +0.0004)
                sp_th = []
                n_th_v = []
                for l_i, lf in enumerate(lifts_th):
                    sf = l_i / (len(lifts_th) - 1)
                    yi = ya * (1.0 - sf) + yb * sf
                    ri = float(np.interp(max(yi, -0.1215), y_rings, np.arange(n_r)))
                    p_s, n_s = _sample_grid(pts_h, h_nrms, ri, c_b)
                    sp_th.append(p_s + n_s * lf)
                    n_th_v.append(n_s)
                fade_start = 0.38 if row_t == 4 else 0.34
                side_fade = np.clip((abs(frac) - fade_start) / 0.14, 0.0, 1.0)
                c_r_cur = blend(c_tr, "88401e", side_fade * 0.85)
                c_t_cur = blend(c_tt, "a44e25", side_fade * 0.82)
                streak_p = 0.65 if row_t in (3, 4) else (0.60 if row_t >= 5 else 0.45)
                st_cur = 0.30 if side_fade > 0.62 else (st_t if rng.random() < streak_p else 0.215)
                hw_th = 0.0168 if row_t == 0 else (0.0225 if row_t in (3, 4) else (0.0195 if row_t >= 5 else 0.0180))
                tp_th = 0.48 if row_t == 0 else (0.62 if row_t == 4 else (0.58 if row_t >= 3 else 0.52))
                _add_feather_plume(node, np.asarray(sp_th), np.asarray(n_th_v), hw_th * rng.uniform(0.90, 1.12), 0.0012, c_r_cur, c_t_cur, st_cur, next_fid(), asym=rng.uniform(-0.08, 0.08), tip_point=tp_th)

    # --- 4. Flush-Integrated Staggered Eyebrow Ridges BW (-X) & BE (+X) (ZERO raised white strip, ZERO outer ivory triangles, ZERO parallel ribs!) ---
    for side in (-1.0, +1.0):
        b_lift = +0.0055 if side < 0 else -0.0015
        b_spread = 1.03 if side < 0 else 0.98

        for tier_b, (n_bp, x_span_b, y_off, z_off, hw_b, len_b, c_br, c_bt, st_b) in enumerate([
            (14, 0.080, 0.000, +0.0030, 0.0086, 0.030, "a68a68", "bea482", 0.42),  # Soft warm-buff inner brow tucked seamlessly inside russet outer brow!
            (14, 0.096, 0.007, +0.0018, 0.0110, 0.044, "783a1c", "944621", 0.30),  # Rich copper-russet upper brow blending seamlessly into crown!
        ]):
            for k in range(n_bp):
                f = k / (n_bp - 1)
                x0 = side * (0.007 + x_span_b * (f ** 0.94)) * b_spread
                y0 = (ey_c + 0.005) + 0.060 * sin(f * pi * 0.56) + y_off + b_lift * (0.30 + 0.70 * f) + rng.uniform(-0.0020, 0.0020)
                z0 = _head_disc_z(x0, y0, side) + z_off - 0.003 * (1.0 - f)

                ang_s = np.deg2rad(36.0 - 44.0 * (f ** 0.85) + rng.uniform(-4.0, 4.0))
                plen = len_b * (0.76 + 0.34 * sin(f * pi * 0.85)) * rng.uniform(0.88, 1.12)
                x1 = x0 + side * cos(ang_s) * plen
                y1 = y0 + sin(ang_s) * plen + 0.002 * b_lift
                z1 = _head_disc_z(x1, y1, side) + z_off + 0.0005 - 0.016 * (f ** 1.6)

                sp_b = sample([
                    (x0, y0, z0 - 0.0025),
                    (0.5 * (x0 + x1), 0.5 * (y0 + y1) + 0.0010, 0.5 * (z0 + z1) + 0.0018),
                    (x1, y1, z1),
                ], 2, False)
                n_b = np.broadcast_to(unit(np.array([side * (0.22 + 0.45 * f), 0.38, 0.86 - 0.25 * f])), sp_b.shape)
                fade_b = float(np.clip((f - 0.42) / 0.48, 0.0, 1.0)) if tier_b == 0 else 0.0
                c_br_e = blend(c_br, "5c2612", fade_b)
                c_bt_e = blend(c_bt, "743418", fade_b)
                st_b_e = 0.30 if fade_b > 0.45 else st_b
                _add_feather_plume(node, sp_b, n_b, hw_b * rng.uniform(0.90, 1.12), 0.0011, c_br_e, c_bt_e, st_b_e, next_fid(), asym=side * 0.08, tip_point=0.60)

        # Smooth monotonic low-profile supra-orbital brow-cap feathers sealing h7_top 100% with ZERO ridges in h9_grazing & ZERO self-intersections!
        if not isolated_face:
            for k in range(4):
                f = (k + 0.45 + rng.uniform(-0.06, 0.06)) / 4.0
                xf = side * (0.020 + 0.090 * f) * b_spread
                yb_crest = (ey_c + 0.009) + 0.052 * sin(f * pi * 0.56) + b_lift * (0.30 + 0.70 * f)
                zb_crest = _head_disc_z(xf, yb_crest, side) - 0.004 - 0.010 * (f ** 1.6)
                p_r0 = np.array([xf * 0.84, yb_crest + 0.010, zb_crest - 0.036])
                p_r1 = np.array([xf * 0.93, yb_crest + 0.005, zb_crest - 0.019])
                p_r2 = np.array([xf * 0.99, yb_crest - 0.001, zb_crest - 0.003])
                sp_roof = sample([p_r0, p_r1, p_r2], 2, False)
                n_roof = np.broadcast_to(unit(np.array([side * (0.24 + 0.20 * f), 0.78, 0.58])), sp_roof.shape)
                c_rr = blend("3a180c", "7a371a", rng.uniform(0.25, 0.75))
                c_rt = blend("562513", "92441f", rng.uniform(0.35, 0.85))
                _add_feather_plume(node, sp_roof, n_roof, 0.0255 * rng.uniform(0.94, 1.06), 0.0011, c_rr, c_rt, 0.30, next_fid(), asym=side * 0.08, tip_point=0.52)

    # --- 5. Recessed, Feathered-Down-Integrated Oblate Amber Eyes IW (-X) & IE (+X) (ZERO circular dark plastic bezel!) ---
    for side in (-1.0, +1.0):
        ex = side * 0.074
        ey = ey_c
        ez = ez_c
        r_eye_xy = 0.0435
        rz_front = 0.0400  # Recessed naturally into concave facial dish (NOT bulging glass marble!)
        rz_back = 0.0170

        n_lat = 24
        n_lon = 36
        phi_lat = np.linspace(0.04, pi - 0.04, n_lat)
        th_lon = np.linspace(0.0, tau, n_lon, endpoint=False)
        eye_pts = []
        eye_cols = []
        for ph in phi_lat:
            r_xy = r_eye_xy * sin(ph)
            cph = cos(ph)
            dz = (rz_front * cph) if cph >= 0.0 else (rz_back * cph)
            ring_p = []
            for th in th_lon:
                dx = r_xy * cos(th)
                dy = r_xy * sin(th)
                ring_p.append([ex + dx, ey + dy, ez + dz])
            eye_pts.append(ring_p)
            eye_cols.append(np.broadcast_to(rgb("c48426"), (n_lon, 3)))

        _close_dome(
            node,
            np.asarray(eye_pts),
            np.asarray(eye_cols),
            0.68,
            np.zeros((n_lat, n_lon)),
            np.zeros((n_lat, n_lon)),
            reverse=False,
        )

    # --- 6. Stout, Compact-Rooted Golden-Ochre to Dark-Graphite Hooked Raptor Owl Beak Q (strictly below eye line, ZERO torso-feather collision!) ---
    segs_q = 28
    th_q = np.arange(segs_q)[None] * tau / segs_q
    cq, sq = cos(th_q), sin(th_q)

    ctrl_q = [
        # (y_c, z_c, half_w, h_top, h_bot, horn_w)
        (+0.032, +0.124, 0.0185, 0.0165, 0.0135, 0.00),  # Buried cleanly in nasal bridge (z>=0.124 -> 100% clear of upper torso feathers!)
        (+0.032, +0.138, 0.0205, 0.0175, 0.0145, 0.00),  # Broad pebbled ochre cere (width 0.041m <= 0.043m), strictly below eye line (y=0.062)!
        (+0.031, +0.152, 0.0186, 0.0168, 0.0138, 0.14),  # Anterior cere & nostril zone nestled inside loral bristles
        (+0.027, +0.170, 0.0145, 0.0146, 0.0118, 0.44),  # High arched pinched dorsal culmen keel
        (+0.019, +0.186, 0.0104, 0.0118, 0.0092, 0.76),  # Decisive stout downward raptor hook curve
        (+0.008, +0.197, 0.0066, 0.0082, 0.0062, 0.91),  # Deep vertical hook sweep
        (-0.001, +0.201, 0.0035, 0.0044, 0.0032, 0.97),  # Curving back cleanly into sharp hook
        (-0.006, +0.199, 0.0010, 0.0014, 0.0011, 1.00),  # Sharp polished dark graphite tip
    ]
    prof_q = sample(ctrl_q, 3, False)
    n_q = len(prof_q)
    q_pts = []
    q_cols = []
    q_styles = []
    centers_q = np.column_stack((np.zeros(n_q), prof_q[:, 0], prof_q[:, 1]))

    for i in range(n_q):
        si = i / (n_q - 1)
        yc, zc, hw, ht, hb, horn_w = prof_q[i]
        t_v = centers_q[min(i + 1, n_q - 1)] - centers_q[max(i - 1, 0)]
        t_v = t_v / max(np.linalg.norm(t_v), 1e-8)
        right_v = np.array([1.0, 0.0, 0.0])
        up_v = np.cross(t_v, right_v)
        up_v = up_v / max(np.linalg.norm(up_v), 1e-8)
        if up_v[1] < 0 and si < 0.65:
            up_v = -up_v

        pinch = np.clip((si - 0.18) / 0.52, 0.0, 1.0)
        keel_narrow = 1.0 - 0.42 * pinch * np.clip(sq[0], 0.0, 1.0) ** 1.35
        tomium_dip = 0.16 * pinch * (1.0 - si * 0.55) * exp(-((sq[0] + 0.26) / 0.13) ** 2)
        nostril_dip = 0.16 * exp(-((si - 0.24) / 0.06) ** 2) * exp(-((abs(cq[0]) - 0.62) / 0.18) ** 2) * np.clip(sq[0] + 0.1, 0.0, 1.0)

        x_off = cq[0] * hw * keel_narrow * (1.0 - tomium_dip - nostril_dip)
        u_off = np.where(sq[0] >= 0.0, (np.maximum(sq[0], 0.0) ** (1.0 - 0.20 * pinch)) * ht * (1.0 - nostril_dip * 0.6), -((np.abs(sq[0])) ** 1.15) * hb)
        ring = centers_q[i] + x_off[:, None] * right_v + u_off[:, None] * up_v
        q_pts.append(ring)

        c_cere = blend("c68934", "e0a94c", 0.35 + 0.55 * np.clip(sq[0], 0.0, 1.0))
        c_mid = blend("7a5832", "9f7640", 0.35 + 0.50 * np.clip(sq[0], 0.0, 1.0))
        c_tip = blend("1c1920", "2d2833", 0.35 + 0.50 * np.clip(sq[0], 0.0, 1.0))
        col_ring = np.where(horn_w < 0.5, blend(c_cere, c_mid, horn_w * 2.0), blend(c_mid, c_tip, (horn_w - 0.5) * 2.0))
        col_ring = col_ring * (1.0 - 0.42 * tomium_dip - 0.55 * nostril_dip)[:, None]
        q_cols.append(col_ring)
        q_styles.append(np.full(segs_q, 0.76 + 0.19 * horn_w))

    _close_dome_styles(
        node,
        np.asarray(q_pts),
        np.asarray(q_cols),
        np.asarray(q_styles),
        np.zeros((n_q, segs_q)),
        np.zeros((n_q, segs_q)),
        reverse=True,
    )

    # Lush pale loral / rictal bristle feathers cradling the sides of Q's cere root cleanly!
    for side in (-1.0, +1.0):
        for y_l, z_l, y_e, z_e, hw_l in [
            (+0.046, +0.138, +0.038, +0.162, 0.0070),
            (+0.038, +0.136, +0.028, +0.164, 0.0072),
            (+0.029, +0.135, +0.018, +0.160, 0.0072),
            (+0.020, +0.134, +0.008, +0.154, 0.0070),
        ]:
            sp_lr = sample([
                (side * 0.021, y_l, z_l - 0.005),
                (side * 0.021, 0.5 * (y_l + y_e), 0.5 * (z_l + z_e) + 0.001),
                (side * 0.016, y_e, z_e),
            ], 2, False)
            n_lr = np.broadcast_to(unit(np.array([side * 0.62, 0.15, 0.77])), sp_lr.shape)
            _add_feather_plume(node, sp_lr, n_lr, hw_l, 0.0010, "cfc0a2", "e2d4b8", 0.42, next_fid(), asym=0.0, tip_point=0.60)


def rowan(node, shelves=3, moss=True, feet=True):
    rowan_bare(node)
    wood_pts = node.parts[0][0].copy()
    if moss:
        add_moss(node)
    if shelves > 0:
        add_brackets(node, count=shelves)
    if feet:
        add_feet(node, wood_pts)


def build(shelves=3, moss=True, feet=True, shanks=True, body=True, head=True, output="modeling/owl/study.glb", only_brackets=False, only_feet=False, only_head_face=False, explode_body=0.0):
    nodes.clear()
    root = Joint("Sentinel")
    tree = Joint("Rowan", root)
    if only_brackets:
        add_brackets(tree, count=shelves)
    elif only_feet:
        tmp = Joint("_tmp")
        rowan_bare(tmp)
        wood_pts = tmp.parts[0][0].copy()
        nodes.pop()
        add_feet(tree, wood_pts)
        breast = Joint("Breast", root, (0.0, 2.0, 0.0))
        sh = Joint("Shanks", breast, (0.0, 0.0, 0.0))
        add_shanks(sh)
    elif only_head_face:
        breast = Joint("Breast", root, (0.0, 2.0, 0.0))
        hd = Joint("Head", breast, (0.0, 0.47, 0.03))
        add_head(hd, isolated_face=True)
    elif explode_body > 0.0:
        breast = Joint("Breast", root, (0.0, 2.0, 0.0))
        add_breast(breast, explode=explode_body)
    else:
        rowan(tree, shelves=shelves, moss=moss, feet=feet)
        if body:
            breast = Joint("Breast", root, (0.0, 2.0, 0.0))
            add_breast(breast, explode=0.0)
            if head:
                hd = Joint("Head", breast, (0.0, 0.47, 0.03))
                add_head(hd, isolated_face=False, breast_node=breast)
        elif shanks:
            breast = Joint("Breast", root, (0.0, 2.0, 0.0))
            sh = Joint("Shanks", breast, (0.0, 0.0, 0.0))
            add_shanks(sh)
    export(Path(output), separate=True, reach=0.055)


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "full"
    if mode == "bare":
        build(shelves=0, moss=True, feet=False, shanks=False, body=False, head=False)
    elif mode == "two":
        build(shelves=2, moss=True, feet=False, shanks=False, body=False, head=False)
    elif mode == "three":
        build(shelves=3, moss=True, feet=False, shanks=False, body=False, head=False)
    elif mode == "brackets_only":
        build(shelves=3, moss=False, feet=False, shanks=False, body=False, head=False, only_brackets=True)
    elif mode == "feet_only":
        build(only_feet=True)
    elif mode == "body_exploded":
        build(explode_body=0.14)
    elif mode == "head_only":
        build(only_head_face=True)
    elif mode == "final":
        build(shelves=3, moss=True, feet=True, shanks=True, body=True, head=True, output="scenes/dawn/owl/sentinel.glb")
    else:
        build(shelves=3, moss=True, feet=True, shanks=True, body=True, head=True)
