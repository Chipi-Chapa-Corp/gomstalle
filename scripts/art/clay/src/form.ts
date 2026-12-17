import { Vector3 } from 'three'
import type { Bone } from './bones'
import { Mesh, TAU, v3, type Rgb } from './mesh'
import { Kind, type Grip, type Model } from './model'
import { clamp, mix, smooth } from './random'
import { lattice, spline } from './sheet'
import { comb, Strand, type Nature } from './strand'

export type Paint = [number, number, number]
export type Row = [wide: number, high: number, deep: number, shift: number]
export type Frame = (p: Vector3) => Vector3

export const paint = (code: string): Paint => {
  const n = parseInt(code, 16)
  return [(n >> 16) / 255, ((n >> 8) & 255) / 255, (n & 255) / 255]
}
export const dark = (c: Paint, k: number): Paint => [c[0] * (1 - k), c[1] * (1 - k), c[2] * (1 - k)]
export const light = (c: Paint, k: number): Paint => [c[0] + (1 - c[0]) * k, c[1] + (1 - c[1]) * k, c[2] + (1 - c[2]) * k]
export const wash = (a: Paint, b: Paint, t: number): Paint => [mix(a[0], b[0], t), mix(a[1], b[1], t), mix(a[2], b[2], t)]
export const linear = (c: Paint): Rgb => [clamp(c[0]) ** 2.2, clamp(c[1]) ** 2.2, clamp(c[2]) ** 2.2]

export const turned = (p: Vector3, axis: Vector3, angle: number) => p.applyAxisAngle(axis, angle)
export const UP = v3(0, 1, 0)
export const FRONT = v3(0, 0, 1)

const pchip = (at: number[], value: number[]) => {
  const n = at.length
  const step = at.slice(1).map((t, i) => t - at[i])
  const rise = step.map((h, i) => (value[i + 1] - value[i]) / h)
  const slope = at.map((_, i) => {
    if (i === 0) return rise[0]
    if (i === n - 1) return rise[n - 2]
    if (rise[i - 1] * rise[i] <= 0) return 0
    const a = 2 * step[i] + step[i - 1]
    const b = step[i] + 2 * step[i - 1]
    return (a + b) / (a / rise[i - 1] + b / rise[i])
  })
  return (t: number) => {
    let k = 0
    while (k < n - 2 && t > at[k + 1]) k++
    const s = clamp((t - at[k]) / step[k])
    const [h, s2, s3] = [step[k], s * s, s * s * s]
    return (2 * s3 - 3 * s2 + 1) * value[k] + (s3 - 2 * s2 + s) * h * slope[k] + (3 * s2 - 2 * s3) * value[k + 1] + (s3 - s2) * h * slope[k + 1]
  }
}

export interface Outline {
  length: number
  at: (t: number) => Row
  mark: number[]
}

export function outline(rows: Row[], soften = 0): Outline {
  const mark = [0]
  for (let i = 1; i < rows.length; i++) mark.push(mark[i - 1] + Math.max(1e-3, Math.hypot(rows[i][0] - rows[i - 1][0], rows[i][1] - rows[i - 1][1], rows[i][3] - rows[i - 1][3])))
  const length = mark.at(-1)!
  const curves = [0, 1, 2, 3].map((k) => pchip(mark, rows.map((row) => row[k])))
  const exact = (t: number) => curves.map((f) => f(t)) as Row
  if (!soften) return { length, at: exact, mark }
  const steps = Math.ceil(length / 0.1)
  const raw = Array.from({ length: steps + 1 }, (_, i) => exact((i / steps) * length))
  const reach = Math.ceil((soften * 3) / 0.1)
  const soft = raw.map((row, i) => {
    const near = Math.min(reach, i, steps - i)
    const sum = [0, 0, 0, 0]
    let total = 0
    for (let k = -near; k <= near; k++) {
      const w = Math.exp(-0.5 * ((k * 0.1) / soften) ** 2)
      total += w
      raw[i + k].forEach((value, q) => (sum[q] += w * value))
    }
    return (total ? sum.map((value) => value / total) : row) as Row
  })
  return {
    length, mark,
    at: (t) => {
      const s = clamp(t / length) * steps
      const k = Math.min(steps - 1, Math.floor(s))
      return soft[k].map((value, q) => mix(value, soft[k + 1][q], s - k)) as Row
    },
  }
}

export const bulge = (angle: number, square: number): [number, number] => {
  const [s, c] = [Math.sin(angle), Math.cos(angle)]
  return [Math.sign(s) * Math.abs(s) ** square, Math.sign(c) * Math.abs(c) ** square]
}

export class Form {
  constructor(readonly model: Model, readonly frame: Frame) {}

  hang(holder: Bone, spine: Vector3[], marks: number[], nature: Nature) {
    return new Strand(this.model, holder, spine.map((p) => this.frame(p)), marks, nature)
  }

  comb(strands: Strand[], locks: Lock[]) {
    for (const strip of locks) {
      const mesh = new Mesh()
      lock(mesh, strip)
      this.place(mesh, Kind.Hair, comb(strands, this.frame(strip.end)))
    }
  }

  place(mesh: Mesh, kind: Kind, hold: Grip, seams: [number, number][] = [], layer = 0) {
    for (let i = 0; i < mesh.count; i++) {
      const p = v3().fromArray(mesh.position, i * 3)
      const tip = p.clone().addScaledVector(v3().fromArray(mesh.normal, i * 3), 0.01)
      const spot = this.frame(p)
      spot.toArray(mesh.position, i * 3)
      this.frame(tip).sub(spot).normalize().toArray(mesh.normal, i * 3)
      const pin = mesh.pinned.get(i)
      if (pin) mesh.pinned.set(i, this.frame(p.clone().addScaledVector(pin, 0.01)).sub(spot).normalize())
    }
    this.model.mesh(mesh, kind, hold, seams, layer)
  }

  turn(kind: Kind, hold: Grip, rows: number, sides: number, at: (angle: number, v: number) => Vector3, tone: (angle: number, v: number) => Paint, loops: [number, number] = [1, 1], layer = 0) {
    const mesh = new Mesh()
    const seams = lattice(mesh, rows, sides, (u, v) => at(u * TAU, v), (u, v) => linear(tone(u * TAU, v)), true, loops)
    this.place(mesh, kind, hold, seams, layer)
  }

  oval(kind: Kind, hold: Grip, center: Vector3, size: Vector3, color: Paint, { tilt = (p: Vector3) => p, sides = 28, square = 1 } = {}) {
    this.turn(kind, hold, Math.ceil(sides * 0.6), sides, (a, v) => {
      const b = Math.PI * (v - 0.5)
      const ring = Math.max(1e-4, Math.cos(b)) ** square
      const [s, c] = bulge(a, square)
      return tilt(v3(size.x * ring * s, size.y * Math.sign(Math.sin(b)) * Math.abs(Math.sin(b)) ** square, size.z * ring * c)).add(center)
    }, () => color)
  }

  cord(kind: Kind, hold: Grip, path: Vector3[], radius: number | ((t: number) => number), color: Paint, sides = 8) {
    const mesh = new Mesh()
    const thick = path.map((_, i) => (typeof radius === 'number' ? radius : radius(i / (path.length - 1))))
    const shade = linear(color)
    mesh.tube(path, thick, sides, () => shade, { cap: true })
    this.place(mesh, kind, hold)
  }

  sew(hold: Grip, start: Vector3, peak: Vector3, end: Vector3, radius: number, color: Paint) {
    this.cord(Kind.Wool, hold, spline([start, peak, end], 6), (t) => radius * (0.35 + 0.65 * Math.sin(Math.PI * clamp(t, 0.08, 0.92)) ** 0.5), color, 6)
  }
}

export interface Lock {
  start: Vector3
  bend: Vector3
  end: Vector3
  wide: number
  deep: number
  color: Paint
  taper?: number
  strands?: number
  rows?: number
}

const girth = (phase: number, taper: number) =>
  mix(Math.max(1e-3, Math.sin(Math.PI * phase ** 0.72)) ** 0.76, Math.sqrt(smooth(0, 0.14, phase)) * Math.max(1e-3, 1 - phase) ** 0.62, taper)

let lane = 0
export function lock(mesh: Mesh, { start, bend, end, wide, deep, color, taper = 0, strands = 3, rows = 14 }: Lock) {
  const path = (phase: number) => {
    const left = start.clone().lerp(bend, phase)
    const right = bend.clone().lerp(end, phase)
    const axis = right.clone().sub(left).normalize()
    const across = axis.clone().cross(FRONT).normalize()
    return { spot: left.lerp(right, phase), across, front: axis.clone().cross(across) }
  }
  for (let s = 0; s < strands; s++) {
    lane += 7
    const place = strands === 1 ? 0 : (2 * s) / (strands - 1) - 1
    const roll = Math.sin(s * 4.1 + lane)
    const lift = (s % 2 ? -0.3 : 0.22) * (strands > 1 ? 1 : 0)
    const long = 1 - 0.07 * (strands > 1 ? Math.abs(place) + 0.5 * roll : 0)
    const own = strands === 1 ? 1 : 0.62 - 0.035 * strands + 0.05 * roll
    const tint = dark(light(color, 0.035 * (1 + roll)), 0.06 * (s % 2))
    const sides = 8
    const base = mesh.count
    const ring = sides + 1
    for (let j = 0; j <= rows; j++) {
      const phase = j / rows
      const { spot, across, front } = path(phase * long)
      const spread = Math.sin(Math.PI * clamp(0.1 + 0.74 * phase)) ** 0.8
      const radius = girth(phase, taper)
      const center = spot.addScaledVector(across, place * wide * 0.62 * spread * mix(1, radius, 0.6)).addScaledVector(front, lift * deep * spread)
      const shade = linear(dark(tint, 0.26 * (1 - phase) ** 2 - 0.03 * phase))
      for (let i = 0; i <= sides; i++) {
        const a = (i / sides) * TAU
        const out = across.clone().multiplyScalar(Math.cos(a) * wide * own).addScaledVector(front, Math.sin(a) * deep * mix(0.82, 1, own))
        mesh.vertex(center.clone().addScaledVector(out, radius), out.clone().normalize(), shade, 0, 0, lane + (i / sides) * wide * own * 2.2, phase * start.distanceTo(end) * 0.01)
      }
      if (j) for (let i = 0; i < sides; i++) mesh.quad(base + (j - 1) * ring + i, base + (j - 1) * ring + i + 1, base + j * ring + i + 1, base + j * ring + i)
    }
  }
}

export interface Pelt {
  rows: number
  sides: number
  at: (angle: number, v: number) => Vector3
  closed: boolean
  long: number
  color: Paint
  tip: Paint
  hold: Grip
  fall: Vector3
  dense?: number
  layers?: number
}

export function pelt(form: Form, { rows, sides, at, closed, long, color, tip, hold, fall, dense = 5.4, layers = 12 }: Pelt) {
  const face = (a: number, v: number) => {
    const p = at(a, v)
    const e = v > 0.5 ? -2e-3 : 2e-3
    const n = at(a + 2e-3, v).sub(p).cross(at(a, v + e).sub(p)).multiplyScalar(-Math.sign(e))
    return { p, n: n.lengthSq() > 1e-18 ? n.normalize() : UP.clone() }
  }
  const spots = Array.from({ length: rows + 1 }, (_, j) => Array.from({ length: sides + 1 }, (_, i) => face((i / sides) * TAU, j / rows)))
  const middle = spots.flat().reduce((sum, { p }) => sum.add(p), v3()).divideScalar((rows + 1) * (sides + 1))
  const sign = Math.sign(spots.flat().reduce((sum, { p, n }) => sum + p.clone().sub(middle).dot(n), 0))
  const girth = Math.max(...spots.map((row) => row.reduce((sum, { p }, i) => sum + (i ? p.distanceTo(row[i - 1].p) : 0), 0)))
  const around = spots[Math.round(rows / 2)].reduce<number[]>((run, { p }, i, row) => [...run, i ? run[i - 1] + p.distanceTo(row[i - 1].p) : 0], [])
  const along = spots.reduce<number[]>((run, row, j) => [...run, j ? run[j - 1] + Math.max(...row.map(({ p }, i) => p.distanceTo(spots[j - 1][i].p))) : 0], [])
  const wrap = Math.round(girth * dense) / around[sides]
  for (let k = 0; k < layers; k++) {
    const h = k / (layers - 1)
    const mesh = new Mesh()
    const shade = linear(wash(color, tip, h ** 1.3))
    const seams: [number, number][] = []
    spots.forEach((row, j) => {
      const base = mesh.count
      row.forEach(({ p, n }, i) => {
        const curl = v3(Math.sin(p.x * 2.6 + p.y * 1.9), Math.sin(p.y * 2.3 + p.z * 1.7 + 1), Math.sin(p.z * 2.5 - p.x * 1.6 + 2)).multiplyScalar(0.42)
        const reach = long * (0.86 + 0.26 * Math.sin(p.x * 1.1 + 2 * Math.sin(p.y * 0.9)) * Math.sin(p.z * 1.2 + p.y))
        mesh.vertex(p.clone().addScaledVector(n, sign * h * reach * 0.92).addScaledVector(fall.clone().add(curl), h * h * reach), n.clone().multiplyScalar(sign), shade, 0, 0, around[i] * wrap, along[j] * dense)
      })
      if (closed) seams.push([base, base + sides])
      if (j) for (let i = 0; i < sides; i++) mesh.quad(base - sides - 1 + i, base - sides + i, base + i + 1, base + i)
    })
    form.place(mesh, Kind.Fur, hold, seams, h)
  }
}
