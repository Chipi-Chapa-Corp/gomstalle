import { Vector3 } from 'three'
import { Bone, sided } from './bones'
import { ball, carve, egg, hoop, limb, melt, press, slab, type Field } from './field'
import { Form, outline, pelt, type Paint } from './form'
import { blend, dye, hex, Mesh, TAU, v3, type Rgb } from './mesh'
import { Kind, only, wrapped, type Grip, type Hold, type Model } from './model'
import { clamp, mix, perlin, seeded, smooth } from './random'
import { lattice, ring, shell, spline } from './sheet'
import { CAPELET, comb, merge, SKIRT, Strand, TAIL } from './strand'

const grain = (p: Vector3, k: number, seed: number) => perlin(p.x * k + p.y * k * 0.7 + seed, p.z * k + p.y * k * 0.6, 256, seed) + perlin(p.x * k - p.y * k * 0.8, p.z * k * 0.8 + p.y * k + seed, 256, seed + 1)

export const SHOULDER = v3(0, 0.4384, 0.114)
export const ELBOW = 0.3358
export const KNUCKLE = 0.2237
export const TIP = 0.2045
export const HIP = v3(0, 0.2584, 0.062)
export const KNEE = 0.149
export const ANKLE = v3(0, 0.0404, 0.0636)
const WAIST = 0.322
const PANELS = 10

const brass = hex('d9a349')
const cream = hex('e6d8b8')

export interface Garb {
  coat: Rgb
  faded: Rgb
  trim: Rgb
  thread: Rgb
  lining: Rgb
  belt: Rgb
  trousers: Rgb
  boots: Rgb
  stoop: number
  belly: number
  hem: number
  flare: number
  split: boolean
  border: (u: number, v: number) => Rgb | undefined
  hand: 'bare' | 'mitten' | 'fingerless' | 'glove'
  glove: Rgb
  skin: Rgb
  blush: Rgb
}

const trunkOf = (g: Garb): Field => {
  const s = g.stoop
  const parts = [
    egg([0.012 + 0.012 * g.belly, 0.326, 0], [0.104 + 0.016 * g.belly, 0.1, 0.118 + 0.012 * g.belly]),
    egg([0.004 + s * 0.026, 0.402, 0], [0.097, 0.086, 0.116]),
    limb([-0.004 + s * 0.02, 0.43, -0.078], [-0.004 + s * 0.02, 0.43, 0.078], 0.051),
  ]
  if (s) parts.push(egg([-0.048, 0.414, 0], [0.072, 0.072, 0.088]))
  return melt(0.06, ...parts)
}

export function hugging(g: Garb) {
  const trunk = trunkOf(g)
  return (y: number, a: number, lift: number) => {
    let r = 0.26
    while (trunk(r * Math.cos(a), y, r * Math.sin(a)) > lift) r -= 0.001
    return v3(r * Math.cos(a), y, r * Math.sin(a))
  }
}

function band(m: Mesh, path: Vector3[], normal: (i: number) => Vector3, half: number, thick: number, tone: (u: number, v: number) => Rgb, closed: boolean) {
  const n = path.length - 1
  const q = (u: number, v: number) => {
    const s = clamp(u) * n
    const k = Math.min(n - 1, Math.floor(s))
    const p = path[k].clone().lerp(path[k + 1], s - k)
    const d = path[k + 1].clone().sub(path[k]).normalize()
    const o = normal(k).clone().lerp(normal(k + 1), s - k).normalize()
    const w = d.clone().cross(o).normalize()
    const b = v * TAU
    const e = 0.32
    return p.addScaledVector(w, half * Math.sign(Math.cos(b)) * Math.abs(Math.cos(b)) ** e).addScaledVector(o, thick * Math.sign(Math.sin(b)) * Math.abs(Math.sin(b)) ** e)
  }
  const before = m.count
  lattice(m, 12, n, q, tone, false)
  return closed ? Array.from({ length: 13 }, (_, j): [number, number] => [before + j * (n + 1), before + j * (n + 1) + n]) : []
}

const stitched = (hide: Rgb) => (u: number, v: number) => dye(Math.abs(Math.abs(Math.cos(v * TAU)) - 0.97) < 0.024 && (u * 100) % 1 < 0.6 ? cream : hide, 0.86 + 0.2 * perlin(u * 60, v * 5, 256, 41))

export const torso: Grip = only(Bone.Torso)

export function coat(model: Model, g: Garb): Grip {
  const trunk = trunkOf(g)
  const hug = hugging(g)
  const creased: Field = (x, y, z) => {
    const a = Math.atan2(z, x)
    const waist = smooth(0.4, 0.335, y)
    const flap = g.split ? 0.0035 * Math.exp(-(((a - 0.13) / 0.02) ** 2)) * (x > 0 ? 1 : 0) : 0
    return -0.0042 * waist * Math.sin(13 * a + 2.4 * Math.sin(y * 40 + a * 2)) - 0.0026 * smooth(0.39, 0.43, y) * Math.sin(y * 130 + 5 * a) * smooth(0.05, 0.1, Math.abs(z)) + flap
  }
  const field = press(trunk, creased)
  model.lump({
    lo: [-0.15, 0.285, -0.16], hi: [0.17, 0.5, 0.16], cell: 0.0052, kind: Kind.Wool, hold: torso, chart: wrapped(0, 0, 11), field: (x, y, z) => Math.max(field(x, y, z), 0.292 - y),
    tone: (p) => {
      const a = Math.atan2(p.z, p.x)
      const trim = g.split && p.x > 0 && Math.abs(a - 0.02) < 0.1
      return dye(trim ? g.trim : blend(g.coat, g.faded, clamp(0.3 + 0.5 * grain(p, 12, 4))), 0.9 + 0.2 * grain(p, 24, 5))
    },
  })
  if (g.split) {
    const buttons = new Mesh()
    for (let i = 0; i < 3; i++) {
      const c = hug(0.43 - i * 0.036, 0.16, 0.001)
      const out = v3(c.x, 0.02, c.z).normalize()
      for (let k = 0; k < 2; k++) buttons.tube([0, 0.003, 0.006, 0.007].map((t) => c.clone().addScaledVector(out, t)), k ? [0.0095, 0.0095, 0.0074, 0.0032] : [0.0101, 0.0106, 0.0098, 0.0082], 16, () => brass, { cap: true })
    }
    model.mesh(buttons, Kind.Metal, torso)
  }
  const gap = g.split ? 0.11 : 0
  const radius: number[] = Array.from({ length: 129 }, (_, i) => hug(WAIST, (i / 128) * TAU, -0.001).setY(0).length())
  const around = (a: number) => {
    const s = ((((a / TAU) % 1) + 1) % 1) * 128
    const k = Math.floor(s)
    return mix(radius[k], radius[(k + 1) % 128], s - k)
  }
  const skirt = new Mesh()
  const drop = (u: number, v: number) => {
    const a = mix(gap * v, TAU - gap * v, u)
    const pleat = Math.sin(9 * a + 1.3 * Math.sin(a * 2)) * 0.7 + Math.sin(16 * a + 2) * 0.3
    const r = around(a) + g.flare * v ** 1.15 + 0.0105 * v ** 1.3 * pleat
    return v3(r * Math.cos(a) * mix(1, 0.94, v), mix(WAIST + 0.012, g.hem, v) + 0.0035 * v * Math.sin(5 * a + 1), r * Math.sin(a))
  }
  const seams = shell(
    skirt, 60, 280, drop, 0.0075,
    (u, v, inner) => {
      if (inner) return dye(g.lining, 0.8)
      const edge = g.split && Math.min(u, 1 - u) < 0.022
      const sewn = (Math.abs(v - 0.845) < 0.014 && (u * 120) % 1 < 0.6) || (g.split && Math.abs(Math.min(u, 1 - u) - 0.03) < 0.0024 && (v * 22) % 1 < 0.6)
      const border = v > 0.87 || edge ? g.trim : g.border(u, v)
      const a = u * TAU
      return sewn ? g.thread : dye(border ?? blend(g.coat, g.faded, clamp(0.25 + 0.6 * perlin(Math.cos(a) * 4 + 5, Math.sin(a) * 4 + v * 2, 256, 6) + 0.35 * v * v)), 0.92 + 0.16 * perlin(Math.cos(a) * 9 + 5, Math.sin(a) * 9 + v * 6, 256, 7))
    },
    !g.split, [92, 46],
  )
  const panels = Array.from({ length: PANELS }, (_, i) => {
    const u = g.split ? mix(0.02, 0.98, i / (PANELS - 1)) : i / PANELS
    return new Strand(model, Bone.Torso, Array.from({ length: 13 }, (_, k) => drop(u, k / 12)), [0.06], SKIRT)
  })
  const drape: Grip = (p) => {
    const turn = (Math.atan2(p.z, p.x) / TAU + 1) % 1
    const s = g.split ? clamp((turn - 0.02) / 0.96) * (PANELS - 1) : turn * PANELS
    const k = Math.floor(s)
    return merge([1 - s + k, panels[k].hold(p)], [s - k, panels[(k + 1) % PANELS].hold(p)])
  }
  model.mesh(skirt, Kind.Wool, drape, seams)
  const belt = new Mesh()
  const loop = Array.from({ length: 121 }, (_, i) => hug(WAIST + 0.002 - 0.004 * Math.cos((i / 120) * TAU), (i / 120) * TAU, 0.0062))
  const joined = band(belt, loop, (i) => v3(loop[i].x, 0, loop[i].z).normalize(), 0.0165, 0.0038, stitched(g.belt), true)
  model.mesh(belt, Kind.Leather, torso, joined)
  const buckle = new Mesh()
  const c = hug(WAIST, 0, 0.0125)
  buckle.tube(ring(c, v3(0, 0, 0.021), v3(0, 0.0215, 0), 32, 6), Array.from({ length: 33 }, () => 0.0035), 8, () => brass)
  buckle.tube([c.clone().add(v3(0, 0, -0.02)), c.clone().add(v3(0.002, 0, 0.0215))], [0.0027, 0.0021], 6, () => brass)
  model.mesh(buckle, Kind.Metal, torso)
  return drape
}

export function pouch(model: Model, g: Garb, drape: Grip, angle: number, w: number, h: number, hide: Rgb) {
  const a = angle
  const c = hugging(g)(WAIST - 0.004, a, 0.021).setY(WAIST - 0.024)
  const out = v3(Math.cos(a), 0, Math.sin(a))
  const across = v3(-Math.sin(a), 0, Math.cos(a))
  const local = (f: (u: number, v: number, t: number) => number): Field => (x, y, z) => {
    const p = v3(x, y, z).sub(c)
    return f(p.dot(across), p.y, p.dot(out))
  }
  const bag = local(slab([0, -0.004, 0], [w * 0.92, h, 0.018], 0.011))
  const flap = local((u, v, t) => Math.max(slab([0, 0, 0.002], [w, h * 1.02, 0.021], 0.011)(u, v, t), -h * 0.28 + 0.005 * Math.cos((u / w) * 2.2) - v))
  const knob = local(ball([0, -h * 0.12, 0.0238], 0.0046))
  const box = Math.max(w, h) + 0.02
  const hold = drape(v3(c.x, c.y - 0.03, c.z))
  model.lump({ lo: [c.x - box, c.y - box, c.z - box], hi: [c.x + box, c.y + box, c.z + box], cell: 0.0036, kind: Kind.Leather, hold: () => hold, field: melt(0.002, bag, flap, knob), tone: (p) => (knob(p.x, p.y, p.z) < 0.002 ? dye(brass, 0.8) : dye(flap(p.x, p.y, p.z) < 0.001 ? blend(hide, hex('a5774a'), 0.5) : hide, 0.86 + 0.25 * grain(p, 40, 8))) })
}

export function sleeves(model: Model, g: Garb, cuffKind: Kind, cuffTone: (a: number, y: number) => Rgb) {
  for (const side of [-1, 1]) {
    const [arm, fore, hand, tip] = [Bone.ArmLeft, Bone.ForeLeft, Bone.HandLeft, Bone.TipLeft].map((b) => sided(b, side))
    const z = side * SHOULDER.z
    const wrist = 0.262
    const sleeve = melt(0.02, limb([0, SHOULDER.y - 0.004, z - side * 0.008], [0, ELBOW, z], 0.049, 0.044), limb([0, ELBOW, z], [0, wrist + 0.012, z], 0.044, 0.046))
    const cuff = hoop([0, wrist + 0.009, z], 0.0465, 0.0465, 0.0085, 0.0205)
    const inside = limb([0, wrist + 0.012, z], [0, wrist - 0.05, z], 0.039)
    const pleat: Field = (x, y, pz) => {
      const a = Math.atan2(pz - z, x)
      const bend = Math.exp(-(((y - ELBOW) / 0.03) ** 2))
      return -0.0036 * bend * Math.sin((y - ELBOW) * 300 + 1.8 * Math.sin(a + 0.5)) - 0.0024 * (1 - bend) * Math.sin((y - SHOULDER.y) * 125 + 2.6 * Math.sin(a * 2 + side)) - 0.002 * Math.sin(6 * a + y * 30)
    }
    const main = carve(0.003, press(sleeve, pleat), inside)
    model.lump({
      lo: [-0.066, wrist - 0.012, z - 0.066], hi: [0.066, SHOULDER.y + 0.06, z + 0.066], cell: 0.0047, kind: Kind.Wool, field: main, chart: wrapped(0, z, 5),
      hold: (p): Hold => {
        const top = smooth(0.478, 0.415, p.y + 0.28 * Math.max(0, SHOULDER.z - Math.abs(p.z)))
        const low = smooth(ELBOW + 0.03, ELBOW - 0.03, p.y)
        return [[Bone.Torso, 1 - top], [arm, top * (1 - low)], [fore, top * low]]
      },
      tone: (p) => dye(blend(g.coat, g.faded, clamp(0.3 + 0.5 * grain(p, 14, 12 + side) + 0.3 * Math.exp(-(((p.y - ELBOW) / 0.02) ** 2)) * (p.x < 0 ? 1 : 0))), 0.9 + 0.2 * grain(p, 26, 13)),
    })
    model.lump({
      lo: [-0.062, wrist - 0.02, z - 0.062], hi: [0.062, wrist + 0.038, z + 0.062], cell: 0.0038, kind: cuffKind, hold: only(fore), field: carve(0.002, cuff, inside),
      tone: (p) => dye(cuffTone(Math.atan2(p.z - z, p.x), (p.y - wrist - 0.009) / 0.0205), 0.92 + 0.16 * grain(p, 30, 15)),
    })
    const inward = -side
    const palm = v3(0.001, 0.2435, z)
    const meat = melt(
      0.014,
      slab([palm.x, palm.y - 0.002, palm.z], [0.0285, 0.0235, 0.0135], 0.0125),
      egg([palm.x + 0.014, palm.y + 0.003, palm.z + inward * 0.007], [0.0145, 0.019, 0.0105]),
      limb([0, wrist + 0.012, z], [palm.x, palm.y + 0.004, palm.z], 0.0225, 0.019),
    )
    const digits: Field[][] = []
    if (g.hand === 'mitten') {
      digits.push([limb([0.001, KNUCKLE + 0.004, z], [0.0005, 0.2005, z + inward * 0.003], 0.0158, 0.0138)])
      digits[0][0] = press(egg([0.0015, 0.2075, z + inward * 0.002], [0.0282, 0.026, 0.0152]), () => 0)
    } else
      for (let i = 0; i < 4; i++) {
        const x = 0.0222 - i * 0.0147
        const long = [0.92, 1.04, 1, 0.78][i]
        const r = 0.0079 - 0.0005 * Math.abs(i - 1.2)
        const a: [number, number, number] = [x * 0.96, KNUCKLE + 0.003, z]
        const b: [number, number, number] = [x, KNUCKLE - 0.0185 * long, z + inward * 0.0012]
        const c: [number, number, number] = [x * 0.99, KNUCKLE - 0.0345 * long, z + inward * 0.0062]
        digits.push([limb(a, b, r * 1.04, r * 0.98), limb(b, c, r * 0.98, r * 0.86)])
      }
    const root: [number, number, number] = [0.0215, palm.y + 0.009, z + inward * 0.005]
    const mid: [number, number, number] = [0.0365, palm.y - 0.0085, z + inward * 0.0105]
    const end: [number, number, number] = [0.0385, palm.y - 0.0265, z + inward * 0.013]
    const thumb = melt(0.004, limb(root, mid, 0.0108, 0.0092), limb(mid, end, 0.0092, 0.0078))
    const knuckles: Field[] = g.hand === 'mitten' ? [] : [0, 1, 2, 3].map((i) => ball([0.0218 - i * 0.0145, KNUCKLE + 0.001, z - inward * 0.0052], 0.0071))
    const whole = melt(0.0052, melt(0.008, meat, ...knuckles), ...digits.map((d) => melt(0.003, ...d)), melt(0.004, thumb))
    const nails = g.hand === 'bare' || g.hand === 'fingerless' ? [0, 1, 2, 3].map((i): Field => {
      const x = (0.0222 - i * 0.0147) * 0.99
      const long = [0.92, 1.04, 1, 0.78][i]
      return egg([x, KNUCKLE - 0.0375 * long, z + inward * 0.0062 - inward * 0.0066], [0.0042, 0.0058, 0.0016])
    }) : []
    const knit = g.hand === 'mitten' ? 1 : 0
    const gloved = (p: Vector3) => g.hand === 'glove' || knit || (g.hand === 'fingerless' && p.y > 0.2085 && p.x < 0.0345)
    const wrap = g.hand === 'fingerless' ? melt(0.001, whole, (x: number, y: number, pz: number) => Math.max(whole(x, y, pz) - 0.0014, 0.2085 - y, x - 0.0345)) : whole
    model.lump({
      lo: [-0.04, 0.174, z - 0.034], hi: [0.056, wrist + 0.022, z + 0.034], cell: 0.00235, kind: knit ? Kind.Wool : g.hand === 'glove' ? Kind.Leather : Kind.Skin, field: nails.length ? melt(0.0012, wrap, ...nails) : wrap,
      hold: (p): Hold => {
        if (p.x > 0.0315) return [[fore, 1]]
        const a = smooth(KNUCKLE + 0.008, KNUCKLE - 0.006, p.y)
        const b = smooth(TIP + 0.006, TIP - 0.006, p.y)
        return [[fore, 1 - a], [hand, a * (1 - b)], [tip, a * b]]
      },
      tone: (p) => {
        if (nails.some((f) => f(p.x, p.y, p.z) < 0.0004)) return blend(g.skin, hex('ffe2cf'), 0.55)
        if (gloved(p)) return dye(g.glove, knit ? 0.8 + 0.3 * Math.abs(Math.sin(p.y * 640)) : 0.9 + 0.22 * grain(p, 60, 17))
        const tipred = smooth(0.2, 0.185, p.y) * 0.4 + 0.3 * smooth(0.01, 0.002, Math.abs(p.y - KNUCKLE)) * (p.z * -inward > z * -inward ? 1 : 0)
        return dye(blend(g.skin, g.blush, 0.16 + tipred), 0.96 + 0.1 * grain(p, 70, 18))
      },
    })
  }
}

export function legs(model: Model, g: Garb) {
  for (const side of [-1, 1]) {
    const [thigh, shin, boot] = [Bone.ThighLeft, Bone.ShinLeft, Bone.BootLeft].map((b) => sided(b, side))
    const z = side * ANKLE.z
    const cloth = melt(0.02, limb([0, HIP.y + 0.012, side * HIP.z], [0.003, KNEE, z], 0.062, 0.052), limb([0.003, KNEE, z], [0, 0.085, z], 0.052, 0.044))
    const folds: Field = (x, y, pz) => -0.004 * smooth(0.19, 0.13, y) * Math.sin(y * 210 + 2 * Math.sin(Math.atan2(pz - z, x) * 2 + side)) - 0.0022 * Math.sin(5 * Math.atan2(pz - z, x) + y * 45)
    model.lump({
      lo: [-0.08, 0.06, z - 0.08], hi: [0.08, HIP.y + 0.05, z + 0.08], cell: 0.006, kind: Kind.Wool, field: press(cloth, folds), chart: wrapped(0, z, 5.5),
      hold: (p): Hold => {
        const top = smooth(HIP.y + 0.03, HIP.y - 0.03, p.y)
        const low = smooth(KNEE + 0.026, KNEE - 0.026, p.y)
        return [[Bone.Torso, 1 - top], [thigh, top * (1 - low)], [shin, top * low]]
      },
      tone: (p) => dye(g.trousers, 0.86 + 0.28 * grain(p, 26, 20)),
    })
    const shaft = limb([-0.004, 0.055, z], [-0.003, 0.108, z], 0.0435, 0.0485)
    const heel = egg([-0.02, 0.034, z], [0.043, 0.037, 0.0415])
    const instep = egg([0.026, 0.037, z], [0.056, 0.038, 0.0445])
    const front = egg([0.064, 0.031, z + side * 0.003], [0.047, 0.03, 0.0485])
    const welt: Field = (px, py, pz) => {
      const outline = Math.min(egg([-0.02, 0.01, z], [0.049, 0.05, 0.047])(px, 0.01, pz), egg([0.028, 0.01, z], [0.064, 0.05, 0.048])(px, 0.01, pz), egg([0.064, 0.01, z + side * 0.003], [0.0525, 0.05, 0.054])(px, 0.01, pz))
      return Math.max(outline, Math.abs(py - 0.0062) - 0.0062)
    }
    const upper = melt(0.02, shaft, heel, instep, front)
    const creased: Field = (px, py, pz) => -0.0028 * Math.exp(-(((py - 0.072 - 0.25 * px) / 0.024) ** 2)) * Math.sin((py - 0.25 * px) * 400 + Math.sin((pz - z) * 70)) - 0.0016 * Math.exp(-(((px - 0.045) / 0.016) ** 2)) * smooth(0.035, 0.05, py) * Math.sin(px * 460)
    const fold = hoop([-0.003, 0.1, z], 0.0525, 0.0525, 0.0068, 0.0185)
    const soled = melt(0.003, carve(0.002, press(upper, creased), (_, py) => py - 0.0095), welt)
    const topless: Field = (x, y, pz) => Math.max(soled(x, y, pz), y - 0.118)
    const field = melt(0.003, topless, press(fold, (px, _, pz) => -0.0018 * Math.sin(9 * Math.atan2(pz - z, px))))
    model.lump({
      lo: [-0.078, -0.004, z - 0.068], hi: [0.126, 0.126, z + 0.068], cell: 0.0041, kind: Kind.Leather, field,
      hold: (p): Hold => {
        const a = smooth(0.062, 0.098, p.y)
        return [[boot, 1 - a], [shin, a]]
      },
      tone: (p) => {
        const sole = p.y < 0.0135 && welt(p.x, p.y, p.z) < 0.002
        const cuffed = fold(p.x, p.y, p.z) < 0.0025
        const stitch = Math.abs(p.y - 0.021) < 0.0017 && Math.sin((p.x - p.z) * 900) > -0.1
        return sole ? hex('2c1a12') : stitch ? g.thread : dye(cuffed ? blend(g.boots, hex('b58a5c'), 0.6) : blend(g.boots, hex('3d2417'), clamp(0.35 + grain(p, 18, 23))), 0.86 + 0.2 * smooth(0, 0.04, p.y) + 0.2 * smooth(0.07, 0.1, p.x))
      },
    })
    const lace = new Mesh()
    const on = (u: number, v: number) => {
      const p = v3(0.036 - 0.014 * v, 0.062 + 0.026 * v, z + u * 0.016)
      const o = v3(0.75, 0.6, u * 0.45).normalize()
      p.addScaledVector(o, 0.05)
      while (field(p.x, p.y, p.z) > 0.0012) p.addScaledVector(o, -0.001)
      return p
    }
    for (let i = 0; i < 3; i++)
      for (const s of [1, -1]) {
        const path = Array.from({ length: 9 }, (_, q) => on(s * mix(-1, 1, q / 8), i * 0.4 - 0.3 + 0.4 * (q / 8)).add(v3(0.0012 * Math.sin((q / 8) * Math.PI) * (s > 0 ? 1.6 : 0.4), 0, 0)))
        lace.tube(path, path.map(() => 0.0019), 5, () => g.thread)
      }
    model.mesh(lace, Kind.Wool, only(boot))
  }
}

export interface Wrap {
  x: number
  y: number
  wide: number
  thick: number
  tone: (u: number) => Rgb
}

export function scarf(model: Model, w: Wrap) {
  for (const [dy, grow, lean, r] of [[0, 1, 0, 1], [0.0235, 0.93, 0.5, 0.88]] as const) {
    const m = new Mesh()
    const thick = w.thick * r
    const seams = lattice(
      m, 18, 112,
      (u, v) => {
        const a = u * TAU
        const b = -v * TAU
        const rib = 1 + 0.1 * Math.sin(5 * a + lean * 7 + 2 * Math.sin(b)) + 0.05 * Math.sin(13 * a)
        const q = thick * rib
        return v3(w.x + dy * 0.3 + (w.wide * grow + q * Math.cos(b) * 0.95) * Math.cos(a), w.y + dy + 0.009 * Math.sin(a + 1 + lean * 4) - 0.012 * Math.cos(a) + q * 0.86 * Math.sin(b), (w.wide * 1.06 * grow + q * Math.cos(b) * 0.95) * Math.sin(a))
      },
      (u) => dye(w.tone(u), 0.95),
      true,
      [62, 13],
    )
    model.mesh(m, Kind.Knit, (p) => {
      const s = 0.4 * smooth(w.y, w.y + 0.05, p.y)
      return [[Bone.Torso, 1 - s], [Bone.Head, s]]
    }, seams)
  }
}

export function tail(model: Model, path: Vector3[], half: number, thick: number, tone: (u: number, v: number) => Rgb, outward: Vector3) {
  const m = new Mesh()
  const line = spline(path, 44)
  const long = line.length - 1
  const seams = lattice(
    m, 44, 28,
    (u, v) => {
      const k = Math.min(long - 1, Math.floor(v * long))
      const p = line[k].clone().lerp(line[k + 1], v * long - k)
      const d = line[k + 1].clone().sub(line[k]).normalize()
      const side = d.clone().cross(outward).normalize()
      const out = side.clone().cross(d).normalize()
      const b = u * TAU
      const wave = 0.004 * Math.sin(v * 9)
      return p.addScaledVector(side, half * Math.sign(Math.cos(b)) * Math.abs(Math.cos(b)) ** 0.5).addScaledVector(out, wave + thick * Math.sign(Math.sin(b)) * Math.abs(Math.sin(b)) ** 0.6)
    },
    tone, true, [9, 22],
  )
  const { hold } = new Strand(model, Bone.Torso, line, [0.06, 0.5], TAIL)
  model.mesh(m, Kind.Knit, hold, seams)
  const fringe = new Mesh()
  const end = line[long]
  const d = line[long].clone().sub(line[long - 1]).normalize()
  const side = d.clone().cross(outward).normalize()
  for (let i = 0; i < 9; i++) {
    const s = (i / 8) * 2 - 1
    const top = end.clone().addScaledVector(side, s * half * 0.9)
    for (let k = 0; k < 3; k++) {
      const o = side.clone().multiplyScalar((k - 1) * 0.0022)
      fringe.tube([top, top.clone().add(o).addScaledVector(d, 0.012), top.clone().addScaledVector(o, 2).addScaledVector(d, 0.027)], [0.002, 0.0021, 0.0008], 4, () => dye(tone(0.2, 1), 1.05))
    }
  }
  model.mesh(fringe, Kind.Wool, hold)
}

export interface Cloak {
  x: number
  top: number
  low: number
  neck: number
  reach: number
  open: number
  scallop: number
  felt: Rgb
  faded: Rgb
  edge: Rgb
  lining: Rgb
  sign: (u: number, v: number) => Rgb | undefined
}

export function cloak(model: Model, c: Cloak) {
  const m = new Mesh()
  const at = (u: number, v: number) => {
    const a = mix(c.open, TAU - c.open, u)
    const cut = 1 - c.scallop * Math.abs(Math.sin(u * 8 * Math.PI)) ** 1.6
    const t = v * cut
    const back = Math.max(0, -Math.cos(a))
    const r = mix(c.neck, c.reach, Math.sin(t * 1.45) ** 0.85) + 0.0075 * t ** 1.5 * Math.sin(u * 16 * Math.PI + 1) + 0.006 * t * back
    const wide = 1 + 0.3 * t ** 0.6 * Math.abs(Math.sin(a)) ** 1.5
    return v3(c.x + r * Math.cos(a) * (1 + 0.1 * back), c.top - (c.top - c.low) * t ** 1.45, r * wide * Math.sin(a))
  }
  shell(
    m, 26, 180, at, 0.0065,
    (u, v, inner) => {
      if (inner) return dye(c.lining, 0.8)
      const stitch = Math.abs(v - 0.87) < 0.018 && (u * 108) % 1 < 0.58
      const a = u * TAU
      return v > 0.925 || stitch ? c.edge : c.sign(u, v) ?? dye(blend(c.felt, c.faded, clamp(0.3 + 0.6 * perlin(Math.cos(a) * 3 + 5, v * 3 + Math.sin(a) * 3, 256, 51))), 0.93)
    },
    false,
  )
  const free = comb([0.05, 0.275, 0.5, 0.725, 0.95].map((u) => new Strand(model, Bone.Torso, Array.from({ length: 13 }, (_, i) => at(u, 0.28 + 0.06 * i)), [0.08], CAPELET)))
  model.mesh(m, Kind.Felt, (p) => {
    const arm = 0.5 * smooth(0.085, 0.16, Math.abs(p.z)) * smooth(c.top, c.top - 0.06, p.y)
    return merge([1 - arm, free(p)], [arm, [[sided(Bone.ArmLeft, p.z), 1]]])
  })
}

export function ruff(model: Model, reach: number, long: number, color: Paint, tip: Paint) {
  const form = new Form(model, (p) => v3(p.z, p.y + 25.84, p.x).multiplyScalar(0.01))
  const line = outline([
    [9.43, 17.6, 8.67, 0], [reach - 4.12, 16.27, 11.42, 0], [reach - 2.03, 16.42, 12.75, 0], [reach - 0.61, 17.32, 13.57, 0], [reach, 18.83, 13.87, 0], [reach - 0.51, 20.75, 13.66, 0], [reach - 2.12, 22.97, 13.05, 0],
    [14.26, 24.36, 12.17, 0], [12.81, 25.81, 11.23, 0], [9.27, 26.77, 9.48, 0], [6.51, 26.54, 6.12, 0],
  ], 0.5)
  pelt(form, {
    rows: 34, sides: 110, closed: true, long, color, tip, fall: v3(0, -0.6, 0),
    hold: (p) => {
      const arm = 0.5 * smooth(0.085, 0.16, Math.abs(p.z)) * smooth(0.49, 0.43, p.y)
      return [[Bone.Torso, 1 - arm], [sided(Bone.ArmLeft, p.z), arm]]
    },
    at: (a, v) => {
      const row = line.at(v * line.length)
      const rise = 1 - smooth(17, 26, row[1])
      const fold = Math.sin(a * 10 + 1.12 * rise) + 0.46 * Math.cos(14 * a)
      const swell = fold * 0.5 * rise
      return v3((row[0] + swell) * Math.sin(a), row[1] + (1.67 * Math.cos(2 * a) - 0.72 * fold - 0.215 * reach * smooth(16, 22, reach) * Math.abs(Math.sin(a)) - 1.83 * Math.abs(Math.sin(a))) * rise, (row[2] + swell) * Math.cos(a))
    },
  })
}

export function knapsack(model: Model, g: Garb, hide: Rgb, blanket: Rgb, stripe: Rgb) {
  const c = v3(-0.158, 0.406, 0)
  const bag = press(slab([c.x, c.y, 0], [0.039, 0.05, 0.07], 0.022), (x, y, z) => -0.002 * Math.sin(y * 150 + 3 * Math.sin(z * 40)) * smooth(0.0, -0.02, x - c.x))
  const flap: Field = (x, y, z) => Math.max(slab([c.x - 0.001, c.y + 0.002, 0], [0.0435, 0.0535, 0.0735], 0.023)(x, y, z), c.y - 0.002 + 0.011 * Math.cos(z * 42) - y)
  model.lump({
    lo: [c.x - 0.055, c.y - 0.065, -0.085], hi: [c.x + 0.055, c.y + 0.065, 0.085], cell: 0.0042, kind: Kind.Leather, hold: torso, field: melt(0.0016, bag, flap),
    tone: (p) => {
      const edge = c.y - 0.002 + 0.011 * Math.cos(p.z * 42)
      const stitch = p.x < c.x && Math.abs(p.y - edge - 0.0055) < 0.0016 && Math.sin(p.z * 700) > -0.1
      return stitch ? cream : dye(flap(p.x, p.y, p.z) < 0.001 ? blend(hide, hex('a5774a'), 0.55) : hide, 0.86 + 0.28 * grain(p, 24, 61))
    },
  })
  const roll = v3(c.x + 0.004, c.y + 0.079, 0)
  const half = 0.096
  model.lump({
    lo: [roll.x - 0.042, roll.y - 0.042, -half - 0.012], hi: [roll.x + 0.042, roll.y + 0.042, half + 0.012], cell: 0.0038, kind: Kind.Wool, hold: torso,
    field: (x, y, z) => {
      const q = Math.hypot(x - roll.x, y - roll.y)
      const a = Math.atan2(y - roll.y, x - roll.x)
      const spiral = 0.003 * Math.cos((q / 0.0085 - a / TAU) * TAU) * smooth(half - 0.01, half, Math.abs(z))
      const tight = 0.0052 * Math.exp(-(((Math.abs(z) - 0.046) / 0.009) ** 2))
      return melt(0.009, (px, _, pz) => Math.max(px, Math.abs(pz) - half + spiral), () => 10)(q - 0.031 + tight + 0.001 * Math.sin(a * 5 + z * 22), 0, z)
    },
    tone: (p) => {
      const a = Math.atan2(p.y - roll.y, p.x - roll.x) / TAU
      const q = Math.hypot(p.x - roll.x, p.y - roll.y)
      if (Math.abs(p.z) > half - 0.005) return dye(blanket, 0.4 + 0.7 * (0.5 + 0.5 * Math.cos((q / 0.0085 - a) * TAU)))
      const b = Math.abs(p.z)
      return dye((b > 0.066 && b < 0.08) || b < 0.0035 ? stripe : blanket, 0.9 + 0.2 * grain(p, 30, 63))
    },
  })
  const straps = new Mesh()
  for (const z of [0.046, -0.046]) {
    const loop = Array.from({ length: 33 }, (_, i) => v3(roll.x + 0.0275 * Math.cos((i / 32) * TAU), roll.y + 0.0275 * Math.sin((i / 32) * TAU), z))
    for (const o of [-0.004, 0, 0.004]) straps.tube(loop.map((p) => p.clone().add(v3(0, 0, o))), loop.map(() => 0.0031), 6, () => dye(hide, 0.8))
    const drop = spline([v3(c.x - 0.028, c.y + 0.056, z), v3(c.x - 0.045, c.y + 0.04, z), v3(c.x - 0.0462, c.y + 0.0, z), v3(c.x - 0.041, c.y - 0.026, z)], 14)
    for (const o of [-0.004, 0, 0.004]) straps.tube(drop.map((p) => p.clone().add(v3(0, 0, o))), drop.map(() => 0.0026), 6, () => dye(hide, 0.8), { cap: true })
  }
  const trunk = trunkOf(g)
  for (const side of [1, -1]) {
    const line = spline([v3(-0.12, 0.45, side * 0.05), v3(-0.06, 0.49, side * 0.062), v3(0.02, 0.49, side * 0.07), v3(0.09, 0.44, side * 0.072), v3(0.09, 0.38, side * 0.095), v3(0.02, 0.35, side * 0.13), v3(-0.08, 0.36, side * 0.11)], 60).map((p) => {
      const o = p.clone().sub(v3(0, 0.4, 0)).normalize()
      const q = v3(0, 0.4, 0).addScaledVector(o, 0.26)
      while (trunk(q.x, q.y, q.z) > 0.005) q.addScaledVector(o, -0.001)
      return q
    })
    band(straps, line, (i) => line[i].clone().sub(v3(0, 0.4, 0)).normalize(), 0.0105, 0.003, stitched(hide), false)
  }
  model.mesh(straps, Kind.Leather, torso)
  const fittings = new Mesh()
  for (const z of [0.046, -0.046]) fittings.tube(ring(v3(c.x - 0.0485, c.y - 0.008, z), v3(0, 0, 0.0095), v3(0, 0.0105, 0), 24, 5), Array.from({ length: 25 }, () => 0.0019), 7, () => brass)
  model.mesh(fittings, Kind.Metal, torso)
}

export function satchel(model: Model, g: Garb, drape: Grip, hide: Rgb) {
  const trunk = trunkOf(g)
  const line = spline([v3(-0.1, 0.36, 0.1), v3(-0.1, 0.43, 0.02), v3(-0.05, 0.485, -0.06), v3(0.04, 0.48, -0.07), v3(0.1, 0.41, 0.0), v3(0.1, 0.35, 0.09), v3(0.0, 0.33, 0.14), v3(-0.1, 0.36, 0.1)], 90).map((p) => {
    const o = p.clone().sub(v3(0, 0.39, 0)).normalize()
    const q = v3(0, 0.39, 0).addScaledVector(o, 0.26)
    while (trunk(q.x, q.y, q.z) > 0.005) q.addScaledVector(o, -0.001)
    return q
  })
  const strap = new Mesh()
  band(strap, line, (i) => line[i].clone().sub(v3(0, 0.39, 0)).normalize(), 0.0105, 0.003, stitched(hide), false)
  model.mesh(strap, Kind.Leather, torso)
  pouch(model, g, drape, 2.15, 0.046, 0.04, hide)
}

export const brooch = (model: Model, at: Vector3, size: number, gem: Rgb) =>
  model.lump({
    lo: [at.x - 0.02 * size, at.y - 0.026 * size, at.z - 0.026 * size], hi: [at.x + 0.02 * size, at.y + 0.026 * size, at.z + 0.026 * size], cell: 0.0017, kind: Kind.Metal, hold: torso, tone: (p) => (Math.hypot(p.y - at.y, p.z - at.z) < 0.0095 * size ? gem : brass),
    field: melt(0.002, egg([at.x, at.y, at.z], [0.007 * size, 0.0165 * size, 0.0165 * size]), ball([at.x + 0.003 * size, at.y, at.z], 0.0088 * size)),
  })

