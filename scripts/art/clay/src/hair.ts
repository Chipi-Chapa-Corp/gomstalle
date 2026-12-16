import { Vector3 } from 'three'
import { Bone, sided } from './bones'
import { egg, hoop, melt } from './field'
import type { Face } from './face'
import { blend, dye, hex, Mesh, TAU, v3, type Rgb } from './mesh'
import { Kind, only, type Model } from './model'
import { clamp, mix, seeded, smooth, type Rng } from './random'
import { spline, strand } from './sheet'

export interface Beard {
  long: number
  wide: number
  wedge: number
  thick: number
  count: number
  curl: number
  moustache: number
  ring: boolean
}

export interface Mane {
  long: number
  count: number
  thick: number
  flip: number
  wave: number
  front: number
  bangs: number
  sweep: number
}

const shades = (hair: Rgb, warm: Rgb, r: Rng) => (amount: number) => {
  const k = 0.68 + 0.42 * r()
  const tint = blend(hair, warm, amount * r())
  return (t: number) => dye(tint, k * mix(0.6, 1.1, smooth(0, 0.45, t)))
}

export function beard(model: Model, f: Face, b: Beard, hair: Rgb, warm: Rgb, seed: number) {
  const r = seeded(seed)
  const within = (a: number, c: number) => a + (c - a) * r()
  const shade = shades(hair, warm, r)
  const m = new Mesh()
  for (let i = 0; i < b.count; i++) {
    const layer = r()
    const a = within(-1, 1) * 1.74
    const s = Math.abs(a) / 1.74
    const inner = 0.06 + 0.026 * layer
    const start = v3(0.028 + inner * Math.cos(a) * 1.06, -0.052 + 0.056 * s ** 1.6 - 0.012 * layer * (1 - s), inner * Math.sin(a) * 1.08 * f.width * b.wide ** 0.5)
    const long = b.long * mix(1, 0.4, s ** 0.8) * within(0.78, 1.06)
    const tie = v3(0.096, -0.04 - b.long * 0.9, 0)
    const gather = smooth(0.8, 0.15, s) * b.wedge
    const out = v3(Math.cos(a), 0, Math.sin(a) * 1.1 * b.wide)
    const swirl = within(-0.02, 0.02)
    const loose = mix(1, 0.4, s ** 1.5)
    const bottom = start.clone().addScaledVector(out, (0.03 + 0.03 * layer) * loose).add(v3(0.012, -long, swirl))
    const end = bottom.clone().lerp(tie.clone().add(v3(within(-0.014, 0.014), within(-0.06, -0.01), within(-0.02, 0.02))), gather * 0.82)
    const path = spline([start, start.clone().addScaledVector(out, (0.03 + 0.02 * layer) * loose).add(v3(0, -0.02, 0)), start.clone().lerp(end, 0.5).addScaledVector(out, (0.028 + 0.016 * layer) * loose).add(v3(0, 0, swirl * 0.8)), end], 9)
    const turn = within(0, TAU)
    path.forEach((p, k) => p.add(v3(b.curl * 0.6 * Math.cos(k * 1.15 + turn), 0, b.curl * Math.sin(k * 0.95 + turn))))
    strand(m, path, within(0.0036, 0.0064) * b.thick, 3, shade(0.6), 0.3)
  }
  for (const side of [1, -1])
    for (let i = 0; i < 84; i++) {
      const q = i / 83
      const round = within(0, TAU)
      const root = v3(0.112 + f.nose.long * 0.4 - 0.016 * q + 0.008 * Math.cos(round), -0.043 - 0.005 * q + 0.009 * Math.sin(round), side * (0.002 + 0.03 * q))
      const span = mix(0.104, 0.07, q) * within(0.86, 1.1) * b.moustache
      const path = spline([root, root.clone().add(v3(0.013 + 0.007 * Math.cos(round), -0.012 - 0.008 * q + 0.009 * Math.sin(round), side * span * 0.3)), root.clone().add(v3(0.003 + 0.006 * Math.cos(round + 0.8), -0.029 + 0.008 * Math.sin(round + 0.8), side * span * 0.74)), root.clone().add(v3(-0.018, -0.01 + 0.016 * r(), side * span * 1.12))], 9)
      strand(m, path, within(0.0026, 0.0046) * b.thick, 4, shade(0.35), 0.42)
    }
  model.mesh(m, Kind.Hair, (p) => {
    const w = smooth(-0.05, -0.05 - b.long * 0.5, p.y)
    return [[Bone.Head, 1 - w], [Bone.Beard, w]]
  })
  if (!b.ring) return
  const c = v3(0.094, -0.045 - b.long * 0.78, 0)
  model.lump({
    lo: [c.x - 0.032, c.y - 0.02, -0.032], hi: [c.x + 0.032, c.y + 0.02, 0.032], cell: 0.0019, kind: Kind.Metal, hold: only(Bone.Beard), tone: () => hex('d9a349'),
    field: melt(0.002, hoop([c.x, c.y, 0], 0.0205, 0.0205, 0.004, 0.009), hoop([c.x, c.y + 0.009, 0], 0.0215, 0.0215, 0.0035, 0.0035), hoop([c.x, c.y - 0.009, 0], 0.0215, 0.0215, 0.0035, 0.0035)),
  })
}

export function mane(model: Model, f: Face, h: Mane, hair: Rgb, warm: Rgb, seed: number) {
  const r = seeded(seed)
  const within = (a: number, c: number) => a + (c - a) * r()
  const shade = shades(hair, warm, r)
  const m = new Mesh()
  const w = f.width
  for (let i = 0; i < h.count; i++) {
    const a = within(h.front, 1) * Math.PI * (r() < 0.5 ? 1 : -1)
    const high = r()
    const out = v3(Math.cos(a), 0, Math.sin(a))
    const root = v3(-0.006 + 0.093 * out.x, mix(-0.015, 0.06, high), 0.09 * w * out.z)
    const long = (h.long + 0.05 * high) * within(0.82, 1.12)
    const turn = within(-0.02, 0.02) * h.wave
    const lift = 0.011 + 0.012 * r() * h.thick
    const flip = h.flip * within(0.5, 1.3)
    const path = spline([root, root.clone().addScaledVector(out, lift + 0.004).add(v3(0, -long * 0.33, turn * 0.5)), root.clone().addScaledVector(out, lift * 0.9).add(v3(0, -long * 0.7, turn)), root.clone().addScaledVector(out, lift * 0.6 + flip).add(v3(0, -long, turn * 1.6))], 8)
    const phase = within(0, TAU)
    path.forEach((p, k) => p.add(v3(0, 0, 0.004 * h.wave * Math.sin(k * 1.3 + phase))))
    strand(m, path, within(0.0046, 0.0078) * h.thick, 4, shade(0.5), 0.35)
  }
  for (let i = 0; i < h.bangs; i++) {
    const q = i / (h.bangs - 1)
    const z = mix(-0.074, 0.074, q) * w
    const part = h.sweep * 0.02
    const away = Math.sign(z - part || 1)
    const root = v3(Math.sqrt(Math.max(0, 1 - (z / (0.092 * w)) ** 2)) * 0.084 - 0.002, 0.084 + within(-0.004, 0.004), z)
    const slide = (h.sweep ? -h.sweep * within(0.028, 0.052) * smooth(1, 0, Math.abs(z * h.sweep + 0.06) / 0.2) : away * within(0.008, 0.024)) + away * 0.008
    const drop = within(0.032, 0.052) * (h.sweep ? mix(0.75, 1.25, clamp(0.5 - z * h.sweep * 6)) : 0.82 + 0.5 * Math.abs(q - 0.5))
    const path = spline([root, root.clone().add(v3(0.014, -drop * 0.35, slide * 0.3)), root.clone().add(v3(0.012, -drop * 0.75, slide * 0.75)), root.clone().add(v3(0.004, -drop, slide * 1.1))], 7)
    strand(m, path, within(0.0045, 0.0074) * h.thick, 4, shade(0.5), 0.4)
  }
  model.mesh(m, Kind.Hair, (p) => {
    const s = 0.55 * smooth(-0.06, -0.06 - h.long, p.y)
    return [[Bone.Head, 1 - s], [Bone.Torso, s]]
  })
}

export function braids(model: Model, f: Face, long: number, hair: Rgb, warm: Rgb, ribbon: Rgb) {
  const r = seeded(91)
  const shade = shades(hair, warm, r)
  for (const side of [1, -1]) {
    const top = v3(0.034, -0.018, side * 0.1 * f.width)
    const spine = spline([top, top.clone().add(v3(0.014, -long * 0.3, side * 0.016)), top.clone().add(v3(0.022, -long * 0.7, side * 0.014)), top.clone().add(v3(0.026, -long, side * 0.006))], 60)
    const hold = (p: Vector3): [number, number][] => {
      const t = clamp((top.y - p.y) / long)
      const a = smooth(0.02, 0.18, t)
      const b = smooth(0.4, 0.75, t)
      return [[Bone.Head, 1 - a], [sided(Bone.BraidLeft, side), a * (1 - b)], [sided(Bone.BraidTipLeft, side), a * b]]
    }
    const m = new Mesh()
    for (let s = 0; s < 3; s++)
      for (let k = 0; k < 9; k++) {
        const o = k === 0 ? v3() : v3(Math.cos(k * 0.785) * 0.0056, 0, Math.sin(k * 0.785) * 0.0056)
        const path = spine.slice(0, 53).map((p, i) => {
          const a = i * 0.36 + (s * TAU) / 3
          const size = mix(1, 0.72, i / 52)
          return p.clone().add(v3((0.0075 * Math.sin(2 * a) + o.x) * size, 0, (0.0118 * Math.sin(a) + o.z) * size))
        })
        m.tube(path, path.map((_, i) => 0.0046 * mix(1, 0.7, i / 52)), 5, shadeRow(shade(0.5)), { cap: true })
      }
    for (let i = 0; i < 46; i++) {
      const a = r() * TAU
      const root = spine[51].clone()
      const out = v3(Math.cos(a), 0, Math.sin(a))
      strand(m, spline([root, root.clone().addScaledVector(out, 0.011).add(v3(0, -0.014, 0)), root.clone().addScaledVector(out, 0.013).add(v3(0, -0.03 - 0.014 * r(), 0))], 5), 0.0036, 4, shade(0.6), 0.35)
    }
    model.mesh(m, Kind.Hair, hold)
    const c = spine[50]
    model.lump({ lo: [c.x - 0.026, c.y - 0.014, c.z - 0.026], hi: [c.x + 0.026, c.y + 0.014, c.z + 0.026], cell: 0.0022, kind: Kind.Felt, hold, tone: (p) => dye(ribbon, 0.85 + 0.25 * Math.sin(p.y * 900)), field: melt(0.003, hoop([c.x, c.y, c.z], 0.0145, 0.0155, 0.0042, 0.0042), hoop([c.x, c.y + 0.0062, c.z], 0.0145, 0.0155, 0.0038, 0.0036), hoop([c.x, c.y - 0.0062, c.z], 0.014, 0.015, 0.0038, 0.0036), egg([c.x, c.y, c.z], [0.0135, 0.009, 0.0145])) })
  }
}

const shadeRow = (tone: (t: number) => Rgb) => (i: number) => dye(tone(0.3 + i / 80), 0.86 + 0.22 * Math.sin(i * 0.72))

export function fur(m: Mesh, at: (u: number, v: number) => { p: Vector3; n: Vector3 }, count: number, long: number, thick: number, hang: number, tones: [Rgb, Rgb], r: Rng) {
  for (let i = 0; i < count; i++) {
    const { p, n } = at(r(), r())
    const lean = v3((r() - 0.5) * 0.8, -hang, (r() - 0.5) * 0.8).add(n).normalize()
    const size = long * (0.65 + 0.7 * r())
    const tip = p.clone().addScaledVector(lean, size).add(v3(0, -size * 0.35 * hang, 0))
    const tint = dye(blend(tones[0], tones[1], r()), 0.8 + 0.35 * r())
    const path = [p.clone().addScaledVector(n, -thick), p.clone().lerp(tip, 0.45).addScaledVector(n, size * 0.16), tip]
    m.tube(path, [thick, thick * 0.8, thick * 0.08], 3, (k) => dye(tint, 0.62 + 0.28 * k))
  }
}
