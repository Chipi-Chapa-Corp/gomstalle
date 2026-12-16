# /// script
# requires-python = ">=3.12"
# dependencies = ["numpy", "scipy", "opencv-python-headless"]
# ///
import sys
from pathlib import Path

import cv2
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

SIZE = 1024
ROWS, COLUMNS = np.mgrid[0:SIZE, 0:SIZE] / SIZE


def noise(seed, high, wide, sharp=0.0):
    field = gaussian_filter(np.random.default_rng(seed).standard_normal((SIZE, SIZE)), (high, wide), mode="wrap")
    field /= field.std()
    return np.tanh(field * (1 + sharp))


def cloud(seed, reach, octaves=4):
    return sum(noise(seed + k, reach / 2**k, reach / 2**k) * 0.55**k for k in range(octaves)) / 1.7


def ramp(low, high, value):
    t = np.clip((value - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def tint(code):
    return np.array([int(code[k : k + 2], 16) / 255 for k in (0, 2, 4)])


def blend(first, second, weight):
    return first + (second - first) * weight[..., None]


def spread(values, weight):
    return values[..., None] * weight


class Cells:
    def __init__(self, seed, columns, rows, warp_x=0.0, warp_y=0.0, loose=0.85):
        rng = np.random.default_rng(seed)
        grid = np.stack(np.meshgrid(np.arange(columns), np.arange(rows)), -1).reshape(-1, 2).astype(float)
        grid[:, 0] += 0.5 * (grid[:, 1] % 2) * (rows % 2 == 0)
        self.sites = np.mod(grid + 0.5 + (rng.random(grid.shape) - 0.5) * loose, [columns, rows])
        self.spot = np.stack([np.mod((COLUMNS + warp_x) * columns, columns), np.mod((ROWS + warp_y) * rows, rows)], -1)
        tree = cKDTree(self.sites, boxsize=[columns, rows])
        reach, near = tree.query(self.spot.reshape(-1, 2), k=3)
        self.near = near.reshape(SIZE, SIZE, 3)
        self.reach = reach.reshape(SIZE, SIZE, 3)
        self.box = np.array([columns, rows], float)
        self.rng = rng

    def offset(self, rank=0):
        delta = self.spot - self.sites[self.near[..., rank]]
        return delta - np.round(delta / self.box) * self.box

    def edge(self):
        first, second = self.offset(0), self.offset(1)
        middle = (first + second) / 2
        across = first - second
        return -np.sum(middle * across, -1) / np.maximum(np.linalg.norm(across, axis=-1), 1e-6)

    def each(self, low=0.0, high=1.0):
        return self.rng.uniform(low, high, len(self.sites))[self.near[..., 0]]

    def slope(self, steep):
        lean = self.rng.normal(0, steep, (len(self.sites), 2))[self.near[..., 0]]
        return np.sum(self.offset() * lean, -1)


def warp(field, shift_x, shift_y):
    return map_coordinates(field, [(ROWS + shift_y) * SIZE, (COLUMNS + shift_x) * SIZE], order=1, mode="grid-wrap")


def wrapped(image, margin, work):
    grown = np.pad(image, [(margin, margin), (margin, margin)] + [(0, 0)] * (image.ndim - 2), mode="wrap")
    return work(grown)[margin:-margin, margin:-margin]


def painted(color, reach):
    def work(image):
        image = image.astype(np.float32)
        gray = image.mean(-1)
        span = reach + 1
        means, spreads = [], []
        for dy in (-reach / 2, reach / 2):
            for dx in (-reach / 2, reach / 2):
                shift = np.float32([[1, 0, -dx], [0, 1, -dy]])
                move = lambda field: cv2.warpAffine(cv2.blur(field, (span, span)), shift, field.shape[1::-1], borderMode=cv2.BORDER_REFLECT)
                mean = move(gray)
                means.append(move(image))
                spreads.append(np.maximum(move(gray * gray) - mean * mean, 1e-7))
        weight = 1 / np.stack(spreads) ** 4
        weight /= weight.sum(0)
        return np.einsum("khw,khwc->hwc", weight, np.stack(means))

    return wrapped(color, 4 * reach, work)


def dabs(color, seed, count, long, wide, angle, jitter, shade, mask=None):
    rng = np.random.default_rng(seed)
    canvas = color.astype(np.float32).copy()
    for _ in range(count):
        x, y = rng.random(2) * SIZE
        if mask is not None and mask[int(y), int(x)] < rng.random():
            continue
        turn = angle + rng.normal(0, jitter)
        reach = long * rng.uniform(0.5, 1.2)
        axes = (max(1, int(reach)), max(1, int(wide * rng.uniform(0.6, 1.2))))
        tone = color[int(y), int(x)] * (1 + rng.normal(0, shade))
        for ox in (-SIZE, 0, SIZE):
            for oy in (-SIZE, 0, SIZE):
                cx, cy = x + ox, y + oy
                if -reach < cx < SIZE + reach and -reach < cy < SIZE + reach:
                    cv2.ellipse(canvas, (int(cx), int(cy)), axes, np.degrees(turn), 0, 360, tone.tolist(), -1, cv2.LINE_AA)
    return canvas


def bark():
    lean = 0.035 * cloud(1, 130) + 0.012 * noise(2, 60, 14)
    rise = 0.03 * cloud(3, 90)
    plates = Cells(5, 10, 3, lean, rise, 1.0)
    shut = 0.16 * ramp(0.1, 0.9, cloud(18, 70))
    edge = plates.edge() + shut + 0.06 * noise(6, 26, 6) + 0.022 * noise(7, 7, 3)
    body = ramp(0.0, 0.14, edge)
    crown = 1 - np.exp(-np.maximum(edge, 0) / 0.11)
    chips = Cells(8, 22, 15, lean * 1.1 + 0.006 * noise(9, 18, 8), rise, 0.95)
    facet = chips.slope(0.5) + chips.each(-0.5, 0.5)
    chip_edge = ramp(0.0, 0.1, chips.edge() + 0.05 * noise(10, 8, 3))
    fibre = 0.6 * noise(11, 46, 2.0) + 0.4 * noise(12, 20, 1.0)
    fibre = warp(fibre, lean, rise)
    split = np.abs(warp(noise(13, 70, 5), lean, rise))
    split = 1 - ramp(0.0, 0.11, split + 0.25 * (1 - ramp(-0.2, 0.8, cloud(14, 60))))
    height = crown * (0.62 + 0.14 * plates.each(-1, 1) + 0.12 * plates.slope(0.7)) + body * (0.11 * facet - 0.05 * (1 - chip_edge)) + 0.035 * fibre * body - 0.2 * split * body
    hollow = gaussian_filter(height, 14, mode="wrap") - height
    tone = plates.each()
    color = blend(tint("68503f"), tint("706a60"), ramp(0.35, 0.95, tone + 0.35 * cloud(15, 70)))
    color = blend(color, tint("8a5b3c"), 0.7 * ramp(0.62, 1.0, 1 - tone + 0.25 * cloud(16, 50)))
    color = color * spread(0.86 + 0.16 * facet + 0.1 * fibre + 0.1 * chips.each(-1, 1), np.ones(3))
    color = blend(color, tint("c8946a"), 0.5 * ramp(0.04, 0.2, -hollow) * body)
    color = blend(color, tint("1e1815"), 0.92 * (1 - body) + 0.6 * split * body * (body > 0.2))
    color = color * spread(1 - 0.35 * ramp(0.03, 0.2, hollow), np.ones(3))
    color = blend(color, color * tint("6c5d50"), 0.5 * (1 - chip_edge) * body)
    color = dabs(color, 17, 5200, 15, 3, np.pi / 2, 0.16, 0.12, body)
    color = painted(color, 5)
    color = color * spread(1 + 0.05 * fibre, np.ones(3))
    return color, height, 0.9 - 0.12 * body


def wood():
    flow = 0.05 * cloud(21, 150) + 0.02 * noise(22, 110, 30)
    knots = Cells(23, 2, 2, 0, 0, 0.8)
    away = np.linalg.norm(knots.offset() * [1.0, 0.45], axis=-1)
    near = np.exp(-((away / 0.11) ** 2))
    phase = (COLUMNS + flow) * 17 + 2.2 * near * np.sign(knots.offset()[..., 0]) * (1 - np.exp(-np.abs(knots.offset()[..., 0]) * 14))
    ring = np.sin(phase * 2 * np.pi)
    grain = warp(0.6 * noise(24, 80, 2.2) + 0.4 * noise(25, 34, 1.0), flow, 0)
    board = Cells(26, 6, 1, flow, 0, 0.7)
    cut = 1 - ramp(0.0, 0.06, board.edge() + 0.05 * noise(27, 40, 6))
    crack = 1 - ramp(0.0, 0.07, np.abs(warp(noise(28, 120, 9), flow, 0)) + 0.4 * ramp(-0.1, 0.5, cloud(29, 110)))
    eye = np.exp(-((away / 0.055) ** 2))
    height = 0.5 + 0.035 * ring + 0.03 * grain + 0.12 * board.each(-1, 1) - 0.4 * cut - 0.35 * crack + 0.1 * near - 0.25 * eye
    color = blend(tint("b57845"), tint("8f5634"), ramp(-0.9, 0.9, ring) * 0.55)
    color = blend(color, tint("d09a5c"), 0.4 * ramp(0.1, 1.4, cloud(30, 120) + 0.4 * board.each(-1, 1)))
    color = color * spread(1 + 0.07 * grain + 0.1 * board.each(-1, 1), np.ones(3))
    color = blend(color, tint("4a2a1e"), np.clip(0.8 * cut + 0.85 * crack + 0.75 * eye, 0, 0.92))
    color = dabs(color, 31, 3600, 26, 3, np.pi / 2, 0.06, 0.08)
    color = painted(color, 5)
    return color, height, 0.78 - 0.08 * ramp(-0.5, 0.8, ring)


def moss():
    bend = 0.02 * cloud(41, 60)
    pads = Cells(42, 7, 7, bend, 0.02 * cloud(43, 60), 0.95)
    tufts = Cells(44, 34, 34, bend + 0.004 * noise(45, 9, 9), 0.004 * noise(46, 9, 9), 0.95)
    buds = Cells(47, 96, 96, 0.002 * noise(48, 4, 4), 0.002 * noise(49, 4, 4), 1.0)
    pad = np.sqrt(np.clip(1 - (pads.reach[..., 0] / 0.82) ** 2, 0, 1))
    tuft = np.sqrt(np.clip(1 - (tufts.reach[..., 0] / 0.8) ** 2, 0, 1))
    bud = np.sqrt(np.clip(1 - (buds.reach[..., 0] / 0.8) ** 2, 0, 1))
    height = 0.5 * pad + 0.28 * tuft * (0.6 + 0.4 * pad) + 0.1 * bud * tuft + 0.05 * tufts.each(-1, 1)
    lit = ramp(0.2, 0.86, height)
    hue = cloud(50, 110)
    color = blend(tint("1d2412"), tint("4c5a1f"), lit)
    color = blend(color, tint("8b9330"), 0.8 * ramp(0.6, 1.0, height + 0.1 * hue) * ramp(-0.9, 0.9, hue + 0.6 * tufts.each(-1, 1)))
    color = blend(color, tint("35552f"), 0.5 * ramp(0.1, 1.2, -hue))
    color = dabs(color, 51, 15000, 6, 2, 0.6, 1.4, 0.24, lit)
    color = painted(color, 3)
    color = blend(color, tint("c2b64e"), 0.55 * bud * ramp(0.8, 1.0, tufts.each()) * ramp(0.55, 0.9, height))
    return color, height, 0.95 - 0.06 * lit


def facets(cells, steep):
    lean = cells.rng.normal(0, steep, (len(cells.sites), 2))
    base = cells.rng.uniform(-0.5, 0.5, len(cells.sites))
    planes = np.stack([base[cells.near[..., k]] + np.sum(cells.offset(k) * lean[cells.near[..., k]], -1) - 1.6 * cells.reach[..., k] for k in range(3)])
    order = np.sort(planes, 0)
    return order[2], order[2] - order[1], np.argmax(planes, 0)


def rock():
    bend_x, bend_y = 0.02 * cloud(61, 80), 0.02 * cloud(62, 80)
    slabs = Cells(63, 5, 4, bend_x, bend_y, 1.0)
    chips = Cells(64, 14, 12, bend_x + 0.004 * noise(65, 12, 12), bend_y + 0.004 * noise(66, 12, 12), 1.0)
    big, big_gap, big_side = facets(slabs, 0.9)
    small, small_gap, small_side = facets(chips, 0.9)
    tone = np.take_along_axis(slabs.near, big_side[..., None], -1)[..., 0]
    tone = slabs.rng.uniform(-1, 1, len(slabs.sites))[tone]
    chip = np.take_along_axis(chips.near, small_side[..., None], -1)[..., 0]
    chip = chips.rng.uniform(-1, 1, len(chips.sites))[chip]
    worn = 1 - ramp(0.02, 0.13, big_gap + 0.04 * noise(67, 9, 9))
    nick = 1 - ramp(0.02, 0.16, small_gap + 0.05 * noise(77, 5, 5))
    grit = 0.6 * noise(68, 3, 3) + 0.4 * noise(69, 1.4, 1.4)
    crack = 1 - ramp(0.0, 0.05, np.abs(cloud(70, 90, 3)) + 0.3 * ramp(-0.5, 0.3, cloud(71, 70)))
    height = gaussian_filter(0.6 * big + 0.16 * small, 2.5, mode="wrap") + 0.015 * grit - 0.1 * crack
    color = blend(tint("565d63"), tint("86857d"), ramp(-1.0, 1.0, tone + 0.5 * chip + 0.5 * cloud(72, 80)))
    color = color * spread(1 + 0.04 * grit, np.ones(3))
    color = blend(color, tint("b5a99c"), 0.6 * worn * ramp(-0.8, 0.5, cloud(73, 26)) + 0.22 * nick * ramp(-0.2, 0.8, cloud(78, 30)))
    color = blend(color, tint("262a2e"), 0.75 * crack)
    bloom = ramp(0.8, 1.2, cloud(74, 44) + 0.2 * noise(75, 5, 5))
    color = blend(color, tint("8d8f5a"), 0.55 * bloom)
    color = dabs(color, 76, 6000, 12, 4, -0.5, 0.35, 0.06)
    color = painted(color, 5)
    return color, height, 0.86 + 0.06 * bloom


def stroke():
    color = np.full((SIZE, SIZE, 3), 0.5) + spread(0.1 * cloud(81, 70) + 0.05 * noise(82, 24, 5), np.ones(3))
    color = dabs(color, 83, 9000, 22, 5, np.pi / 2, 0.22, 0.11)
    color = painted(color, 4)
    tone = color.mean(-1)
    return color, 0.5 + (tone - tone.mean()) * 1.5, np.full((SIZE, SIZE), 0.8)


def sticks(color, height, seed, count, long, wide, tones, lift, bend=0.2):
    rng = np.random.default_rng(seed)
    canvas, level = color.astype(np.float32).copy(), height.astype(np.float32).copy()
    for _ in range(count):
        x, y = rng.random(2) * SIZE
        turn, reach, curl = rng.random() * 2 * np.pi, long * rng.uniform(0.45, 1.3), rng.normal(0, bend)
        steps = np.linspace(-0.5, 0.5, 9)
        path = np.stack([x + reach * steps * np.cos(turn + curl * steps), y + reach * steps * np.sin(turn + curl * steps)], -1)
        tone = blend(tint(tones[0]), tint(tones[1]), np.array([rng.random()]))[0] * rng.uniform(0.75, 1.15)
        width = max(1, round(wide * rng.uniform(0.7, 1.4)))
        rest = float(height[int(y), int(x)]) + lift
        for ox in (-SIZE, 0, SIZE):
            for oy in (-SIZE, 0, SIZE):
                line = [np.round((path + [ox, oy]) * 16).astype(np.int32)]
                cv2.polylines(canvas, [line[0] + [16, 24]], False, (tone * 0.35).tolist(), width + 1, cv2.LINE_AA, 4)
                cv2.polylines(canvas, line, False, tone.tolist(), width, cv2.LINE_AA, 4)
                cv2.polylines(level, line, False, rest, width, cv2.LINE_AA, 4)
                if width > 3:
                    cv2.polylines(canvas, [line[0] - [8, 14]], False, (tone * 1.35).tolist(), max(1, width // 3), cv2.LINE_AA, 4)
    return canvas, level


def earth():
    bend_x, bend_y = 0.03 * cloud(91, 70), 0.03 * cloud(92, 70)
    swell = cloud(93, 130)
    clods = Cells(94, 13, 13, bend_x, bend_y, 1.0)
    crumbs = Cells(95, 44, 44, bend_x + 0.004 * noise(96, 6, 6), bend_y, 1.0)
    stones = Cells(97, 17, 17, 0.006 * noise(98, 9, 9), 0.006 * noise(99, 9, 9), 0.9)
    lump = ramp(0.0, 0.3, clods.edge() + 0.07 * noise(100, 7, 7)) * ramp(-0.9, 0.9, clods.each(-1, 1) + 0.6 * swell)
    crumb = np.sqrt(np.clip(1 - (crumbs.reach[..., 0] / 0.62) ** 2, 0, 1)) * ramp(0.35, 0.7, crumbs.each() + 0.2 * swell)
    grit = 0.6 * noise(101, 3, 3) + 0.4 * noise(102, 1.4, 1.4)
    girth = stones.each(0.14, 0.34) * (stones.each() > 0.86 - 0.22 * ramp(-0.2, 1.0, cloud(107, 90)))
    pebble = np.clip(1 - (stones.reach[..., 0] / np.maximum(girth, 0.01)) ** 2, 0, 1) ** 0.35
    height = 0.42 + 0.14 * swell + 0.15 * lump + 0.07 * crumb + 0.02 * grit
    height = np.maximum(height, (height.mean() + 0.02 + 0.24 * pebble) * (pebble > 0))
    color = blend(tint("33221f"), tint("6a4a3a"), ramp(0.3, 0.78, height))
    color = blend(color, tint("7f5a43"), 0.6 * ramp(0.2, 1.0, cloud(103, 55)) * lump)
    color = blend(color, tint("3b3630"), 0.5 * ramp(0.1, 1.0, -swell))
    color = color * spread(1 + 0.07 * grit + 0.14 * crumb, np.ones(3))
    shingle = blend(tint("434548"), tint("706a60"), stones.each())
    color = color + (shingle * spread(0.72 + 0.4 * pebble, np.ones(3)) - color) * ramp(0.02, 0.3, pebble)[..., None]
    color = dabs(color, 104, 7000, 9, 4, 0.5, 1.2, 0.1)
    color = painted(color, 4)
    color, height = sticks(color, height, 105, 420, 40, 1, ("5a3c28", "9a6f42"), 0.03, 0.16)
    color, height = sticks(color, height, 106, 16, 130, 5, ("3d2a24", "664838"), 0.09, 0.3)
    return color, height, 0.84 - 0.1 * ramp(0.5, 0.9, pebble)


def vein(distance, thick):
    return np.exp(-((distance / thick) ** 2))


def leaf():
    across = 2 * COLUMNS - 1
    side = np.abs(across)
    tremor = 0.012 * noise(121, 70, 50) + 0.0025 * noise(122, 14, 14)
    order = (ROWS - 0.2 * side - 0.1 * side**2 + tremor) * 7.5 + 0.37 * (across > 0)
    lane = np.abs(order - np.round(order)) / 7.5
    rung = np.round(order) / 7.5
    reach = 1 - ramp(0.8, 1.02, side)
    main = vein(across + 0.02 * np.sin(ROWS * 7), 0.045 * (1.1 - 0.85 * ROWS))
    branch = vein(lane, 0.0075 * (1.35 - side)) * reach
    fork = (side * 4.6 + 0.9 * np.sin(rung * 41 + np.sign(across)) + 6 * (lane - 0.03) * np.sign(order - np.round(order)) + 2.5 * tremor)
    cross = vein(np.abs(fork - np.round(fork)), 0.055) * ramp(0.0, 0.02, lane) * reach
    net = Cells(123, 34, 34, tremor, tremor, 1.0)
    mesh = 1 - ramp(0.0, 0.16, net.edge())
    puff = np.sqrt(np.clip(lane / 0.066, 0, 1)) * ramp(0.02, 0.2, side) * (1 - 0.4 * cross)
    height = 0.2 + 0.42 * puff + 0.02 * net.each(-1, 1) * puff - 0.03 * mesh + 0.22 * main + 0.1 * branch - 0.12 * ramp(0.86, 1.0, side)
    mood = cloud(124, 120)
    tone = 0.36 + 0.16 * puff + 0.06 * mood + 0.03 * net.each(-1, 1) - 0.05 * mesh - 0.1 * vein(lane - 0.016, 0.01) * (1 - branch)
    color = spread(tone, np.array([0.94, 1.0, 0.88]))
    color = blend(color, tint("a9ad78"), np.clip(0.8 * main + 0.62 * branch + 0.26 * cross, 0, 0.85))
    burn = ramp(0.55, 1.1, 0.75 * side + 0.45 * cloud(125, 40) + 0.12 * noise(126, 5, 5))
    color = blend(color, tint("7b5634"), 0.7 * burn)
    blot = ramp(0.95, 1.15, cloud(127, 24) + 0.15 * noise(128, 4, 4))
    color = blend(color, tint("5d3f2a"), 0.75 * blot)
    color = dabs(color, 129, 7000, 13, 4, -0.6, 0.5, 0.07)
    color = painted(color, 3)
    return color, height, 0.62 + 0.18 * burn


def frond():
    across = 2 * COLUMNS - 1
    side = np.abs(across)
    count = 9
    order = (ROWS - 0.11 * side) * count + 0.5 * (across > 0)
    lobe = order - np.floor(order) - 0.5
    plump = 0.46 * np.sqrt(np.clip(1 - np.clip((side - 0.42) / 0.56, 0, 1) ** 2.4, 0, 1)) * (0.8 + 0.2 * np.sin(np.clip(side, 0, 1) * np.pi))
    shape = np.maximum(plump - np.abs(lobe + 0.05 * side), 0.1 - side)
    body = ramp(-0.015, 0.03, shape + 0.012 * noise(131, 10, 10))
    main = vein(across, 0.05)
    rib = vein(lobe + 0.05 * side, 0.05) * (1 - ramp(0.6, 0.95, side))
    barb = np.abs(((side * 9 + np.abs(lobe) * 5) % 1) - 0.5)
    feather = vein(barb, 0.1) * ramp(0.04, 0.12, np.abs(lobe))
    tone = 0.44 + 0.1 * ramp(0, 0.3, shape) - 0.16 * (1 - ramp(0.0, 0.08, shape)) + 0.05 * cloud(132, 60) - 0.05 * feather
    color = spread(tone, np.array([0.92, 1.0, 0.82]))
    color = blend(color, tint("b4b46c"), np.clip(0.75 * main + 0.4 * rib, 0, 0.85))
    color = dabs(color, 133, 5000, 14, 4, 0.1, 0.3, 0.07)
    color = painted(color, 3)
    return color, body, np.full((SIZE, SIZE), 0.7)


MATERIALS = {"bark": (bark, 0.075), "wood": (wood, 0.03), "moss": (moss, 0.06), "rock": (rock, 0.12), "stroke": (stroke, 0.02), "earth": (earth, 0.07), "leaf": (leaf, 0.035), "frond": (frond, 0.008)}


def finish(color, height, rough, depth):
    height = (height - height.min()) / (height.max() - height.min())
    east = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * SIZE / 2 * depth
    south = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * SIZE / 2 * depth
    long = np.sqrt(1 + east**2 + south**2)
    open_sky = np.ones_like(height)
    for reach in (4, 12, 32):
        open_sky -= 0.9 * depth * SIZE / reach * 0.05 * np.maximum(gaussian_filter(height, reach, mode="wrap") - height, 0)
    pigment = np.dstack([np.clip(color, 0, 1), height])
    relief = np.dstack([0.5 - 0.5 * east / long, 0.5 - 0.5 * south / long, np.clip(rough, 0, 1), np.clip(open_sky, 0, 1)])
    return [np.round(image * 255).astype(np.uint8) for image in (pigment, relief)]


def preview(pigment, relief):
    pigment, relief = (np.tile(image, (2, 2, 1)).astype(float) / 255 for image in (pigment, relief))
    normal = np.dstack([1 - 2 * relief[..., 0], 1 - 2 * relief[..., 1]])
    normal = np.dstack([-normal[..., 0], -normal[..., 1], np.sqrt(np.maximum(0, 1 - (normal**2).sum(-1)))])
    key = np.clip(normal @ (np.array([-0.55, -0.6, 0.58])), 0, 1)
    cool = np.clip(normal @ (np.array([0.7, 0.2, 0.68])), 0, 1)
    light = key[..., None] * np.array([1.5, 1.15, 0.8]) + cool[..., None] * np.array([0.22, 0.24, 0.45]) + relief[..., 3:] * np.array([0.22, 0.2, 0.3])
    lit = np.clip(pigment[..., :3] ** 2.2 * light, 0, 1) ** (1 / 2.2)
    return (np.hstack([pigment[:SIZE, :SIZE, :3], lit[:SIZE, :SIZE]]) * 255).astype(np.uint8)


def main():
    folder = Path(sys.argv[1])
    folder.mkdir(parents=True, exist_ok=True)
    for name in sys.argv[2:] or MATERIALS:
        build, depth = MATERIALS[name]
        pigment, relief = finish(*build(), depth)
        pigment.tofile(folder / f"{name}_pigment.bin")
        relief.tofile(folder / f"{name}_relief.bin")
        cv2.imwrite(str(folder / f"{name}.jpg"), preview(pigment, relief)[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 92])
        print(name, pigment[..., :3].mean((0, 1)).round())


main()
