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


def rowan(node, shelves=3, moss=True):
    rowan_bare(node)
    if moss:
        add_moss(node)
    if shelves > 0:
        add_brackets(node, count=shelves)


def build(shelves=3, moss=True, output="modeling/owl/study.glb", only_brackets=False):
    nodes.clear()
    root = Joint("Sentinel")
    tree = Joint("Rowan", root)
    if only_brackets:
        add_brackets(tree, count=shelves)
    else:
        rowan(tree, shelves=shelves, moss=moss)
    export(Path(output), separate=True, reach=0.055)


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "full"
    if mode == "bare":
        build(shelves=0, moss=True, output="modeling/owl/study.glb")
    elif mode == "two":
        build(shelves=2, moss=True, output="modeling/owl/study.glb")
    elif mode == "three":
        build(shelves=3, moss=True, output="modeling/owl/study.glb")
    elif mode == "brackets_only":
        build(shelves=3, moss=False, output="modeling/owl/study.glb", only_brackets=True)
    else:
        build(shelves=3, moss=True, output="modeling/owl/study.glb")
