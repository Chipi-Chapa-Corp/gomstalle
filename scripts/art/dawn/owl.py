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
    """Smooth organic low-profile moss envelopes for M1 (crotch), M2 (outer perch accent), M3 (elbow S), M4 (lower root cleft)."""
    x, y, z = pts[:, 0], pts[:, 1], pts[:, 2]
    ny = nrms[:, 1]
    # Gentle low-frequency organic outline warp (never carves sharp V-notches or C-bites!)
    warp = 0.18 * sin(x * 16.0 + y * 13.0 + z * 15.0) * cos(x * 11.0 - z * 18.0) + 0.09 * sin(x * 31.0 - y * 25.0 + z * 28.0)

    # M1: primary asymmetric crotch mat hugging upper fork, strictly clear of bare grip zone |x| < 0.098
    d1 = ((x + 0.215) / 0.105) ** 2 + ((y - 1.955) / 0.072) ** 2 + ((z - 0.004) / 0.085) ** 2
    clear_w = np.clip((-0.115 - x) / 0.042, 0.0, 1.0)
    m1 = np.clip(1.04 - d1 + warp, 0.0, 1.0) * clear_w * np.clip((ny + 0.05) / 0.55, 0.0, 1.0)

    # M2: smaller, flatter tapered outer perch accent well outside bare grip and well before tip taper
    d2 = ((x - 0.205) / 0.082) ** 2 + ((y - 1.970) / 0.058) ** 2 + ((z - 0.022) / 0.068) ** 2
    clear_e = np.clip((x - 0.118) / 0.042, 0.0, 1.0) * np.clip((0.285 - x) / 0.045, 0.0, 1.0)
    m2 = np.clip(1.00 - d2 + warp, 0.0, 1.0) * clear_e * np.clip((ny + 0.02) / 0.52, 0.0, 1.0)

    # M3: smoothly seated upper-saddle moss mat on lower east-front elbow S (stays cleanly on top half, no underside overhang)
    d3 = ((x - 0.015) / 0.095) ** 2 + ((y - 1.158) / 0.064) ** 2 + ((z - 0.145) / 0.090) ** 2
    m3 = np.clip(1.02 - d3 + warp, 0.0, 1.0) * np.clip((ny - 0.08) / 0.48, 0.0, 1.0)

    # M4: organic moss nestled deeply into the shaded front-west concave root-trunk cleft (never a stray dot on a smooth flank)
    d4 = ((x + 0.295) / 0.115) ** 2 + ((y - 0.145) / 0.135) ** 2 + ((z - 0.085) / 0.115) ** 2
    m4 = np.clip(1.00 - d4 + warp, 0.0, 1.0) * np.clip((y - 0.015) / 0.055, 0.0, 1.0) * np.clip((ny + 0.10) / 0.58, 0.0, 1.0)

    return np.maximum.reduce([m1, m2, m3, m4])


def add_moss(node):
    """Build M1–M4 directly on the grafted Rowan skin with smooth feathered zero-thickness edges and fine velvet tuft micro-relief."""
    wood_pts, wood_tris, _ = node.parts[0]
    first, second, third = wood_pts[wood_tris].transpose((1, 0, 2))
    face_n = np.cross(second - first, third - first)
    v_nrm = np.zeros_like(wood_pts)
    for side in wood_tris.T:
        np.add.at(v_nrm, side, face_n)
    v_nrm = unit(v_nrm)

    base_mask = _moss_field(wood_pts, v_nrm)
    tri_active = base_mask[wood_tris].max(axis=1) > 0.02
    if not np.any(tri_active):
        return
    sel_tris = wood_tris[tri_active]
    used, remap = np.unique(sel_tris.ravel(), return_inverse=True)
    p = wood_pts[used].copy()
    n = v_nrm[used].copy()
    t = remap.reshape(-1, 3)

    for _ in range(2):
        p, t, n = _subdivide_patch(p, t, n)

    m = _moss_field(p, n)
    keep = m[t].max(axis=1) > 0.06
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
        0.50
        + 0.30 * sin(x * 86.0 + y * 72.0 + z * 78.0) * cos(x * 54.0 - z * 74.0)
        + 0.20 * sin(x * 168.0 - y * 138.0 + z * 154.0)
    )
    # Feather smoothly from -3.5mm tucked under bark at boundary up to natural 7..12mm tufted velvet interior (no Play-Doh walls!)
    feather = np.clip((m - 0.08) / 0.58, 0.0, 1.0)
    feather = feather * feather * (3.0 - 2.0 * feather)
    lift = np.where(
        is_boundary,
        -0.0038,
        -0.0030 + (0.0082 + 0.0052 * np.clip(tufts, 0.0, 1.0)) * feather,
    )
    p = p + n * lift[:, None]

    # Deep woodland olive core with restrained olive-yellow growing rim tips
    edge_glow = np.clip(1.0 - (m - 0.10) / 0.42, 0.0, 1.0) * np.clip((m - 0.06) / 0.16, 0.0, 1.0)
    sun = np.clip(n[:, 1] * 0.65 + 0.35, 0.0, 1.0)
    col = blend("1c290f", "3b541c", 0.30 + 0.45 * sun + 0.25 * tufts)
    col = blend(col, "76912d", np.clip(edge_glow * 0.68 + np.clip(tufts - 0.54, 0.0, 0.46) * sun * 0.65, 0.0, 1.0))

    rgba = np.zeros((len(p), 4))
    rgba[:, :3] = col
    rgba[:, 3] = 0.60
    node.parts.append((p, t, rgba))
    node.uv.append(np.zeros((len(p), 2)))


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


def add_shanks(node):
    """Build soft, warm buff-cream rounded feathered owl shanks AW (x=-0.060) and AE (x=+0.058) lifted clearly above perch bark."""
    segs = 32
    theta = np.arange(segs)[None] * tau / segs
    ct, st = cos(theta), sin(theta)

    for x0, z_bias, phase, asym in ((-0.060, 0.002, 0.4, 0.0), (+0.058, -0.001, 2.7, 0.003)):
        # Bottom rim starts cleanly at y_local = +0.017 (1.7cm above perch top -> zero bark clipping!)
        # Soft organic hourglass-to-rounded thigh profile (ZERO mechanical vertical flutes!)
        prof = [
            (0.017 + asym * 0.5, 0.0170, 0.0195, z_bias),
            (0.025, 0.0225, 0.0255, z_bias + 0.002),
            (0.040, 0.0270, 0.0305, z_bias + 0.004),
            (0.062, 0.0320, 0.0360, z_bias + 0.005),
            (0.090, 0.0375, 0.0420, z_bias + 0.005),
            (0.120, 0.0410, 0.0455, z_bias + 0.004),
            (0.140, 0.0340, 0.0380, z_bias + 0.002),
        ]
        n_st = len(prof)
        pts = []
        cols = []
        u_arr = []
        v_arr = []
        for idx, (yl, rx, rz, z_off) in enumerate(prof):
            t_norm = idx / (n_st - 1)
            # Broad, gentle organic plumage swell (no repetitive narrow flutes!)
            soft_puff = 1.0 + 0.032 * sin(3 * theta[0] + phase) + 0.018 * cos(5 * theta[0] - phase)
            # Gentle rounded bottom feather scallops (never dropping below y_local = 0.014 -> always clears perch!)
            hem = -0.0026 * (0.5 + 0.5 * sin(4 * theta[0] + phase)) * ((1.0 - t_norm) ** 2.4)
            ring = np.column_stack((
                x0 + ct[0] * rx * soft_puff,
                np.full(segs, yl) + hem,
                z_off + st[0] * rz * soft_puff,
            ))
            pts.append(ring)

            # Warm creamy-buff lower ankle fluff blending softly into tawny-ochre upper belly/thigh feathers
            front_w = np.clip(0.5 + 0.5 * st[0], 0.0, 1.0)
            fleck_w = (0.5 + 0.5 * sin(5 * theta[0] + phase + 2.0 * t_norm)) ** 2.0
            base_c = blend("a87a52", "dcc39c", 0.32 + 0.58 * front_w)
            base_c = blend(base_c, "7d4c2c", fleck_w * (0.14 + 0.36 * t_norm) * (1.0 - 0.38 * front_w))
            base_c = blend(base_c, "d9be94", (1.0 - t_norm) * 0.35)
            cols.append(base_c)
            u_arr.append(sin(theta[0] * 3.0 + phase))
            v_arr.append(np.full(segs, t_norm))

        _close_dome(node, np.asarray(pts), np.asarray(cols), 0.38, np.asarray(u_arr), np.asarray(v_arr), reverse=False)


def rowan(node, shelves=3, moss=True, feet=True):
    rowan_bare(node)
    wood_pts = node.parts[0][0].copy()
    if moss:
        add_moss(node)
    if shelves > 0:
        add_brackets(node, count=shelves)
    if feet:
        add_feet(node, wood_pts)


def build(shelves=3, moss=True, feet=True, shanks=True, output="modeling/owl/study.glb", only_brackets=False, only_feet=False):
    nodes.clear()
    root = Joint("Sentinel")
    tree = Joint("Rowan", root)
    if only_brackets:
        add_brackets(tree, count=shelves)
    elif only_feet:
        # Query real perch geometry on a throwaway node, then export ONLY feet (Rowan) + Shanks (under Breast)
        tmp = Joint("_tmp")
        rowan_bare(tmp)
        wood_pts = tmp.parts[0][0].copy()
        nodes.pop()
        add_feet(tree, wood_pts)
        breast = Joint("Breast", root, (0.0, 2.0, 0.0))
        sh = Joint("Shanks", breast, (0.0, 0.0, 0.0))
        add_shanks(sh)
    else:
        rowan(tree, shelves=shelves, moss=moss, feet=feet)
        if shanks:
            breast = Joint("Breast", root, (0.0, 2.0, 0.0))
            sh = Joint("Shanks", breast, (0.0, 0.0, 0.0))
            add_shanks(sh)
    export(Path(output), separate=True, reach=0.055)


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "full"
    if mode == "bare":
        build(shelves=0, moss=True, feet=False, shanks=False)
    elif mode == "two":
        build(shelves=2, moss=True, feet=False, shanks=False)
    elif mode == "three":
        build(shelves=3, moss=True, feet=False, shanks=False)
    elif mode == "brackets_only":
        build(shelves=3, moss=False, feet=False, shanks=False, only_brackets=True)
    elif mode == "feet_only":
        build(only_feet=True)
    else:
        build(shelves=3, moss=True, feet=True, shanks=True)
