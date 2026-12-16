import { Vector3 } from 'three'
import { Bone } from './bones'
import { dark, Form, light, linear, outline, paint, pelt, turned, UP, wash, type Outline, type Paint, type Row } from './form'
import { Mesh, TAU, v3 } from './mesh'
import { Kind, only, type Grip } from './model'
import { clamp, mix, smooth } from './random'
import { lattice, spline } from './sheet'

export interface Crest {
  mid: Vector3
  tip: Vector3
}

type Skin = (a: number, t: number) => Vector3
const GOLD = paint('c8944c')
const FLAX = paint('e6b870')
const WOOL: [Paint, Paint] = [paint('9c8260'), paint('f1e4c8')]
const low = only(Bone.HatLow)

const normal = (skin: Skin, a: number, t: number) => {
  const p = skin(a, t)
  return skin(a + 1e-3, t).sub(p).cross(skin(a, t + 1e-3).sub(p)).normalize()
}

const ply = (form: Form, kind: Kind, hold: Grip, line: Outline, skin: Skin, rows: number, sides: number, tone: (a: number, t: number) => Paint, loops: [number, number]) =>
  form.turn(kind, hold, rows, sides, (a, v) => skin(a, v * line.length), (a, v) => tone(a, v * line.length), loops)

function curled(rows: Row[], bend: number, edge: number, slope: number): { line: Outline; skin: Skin; spine: (t: number) => Vector3 } {
  const line = outline(rows)
  const lean = (t: number) => {
    const [a, b] = [line.at(Math.max(0, t - 0.4)), line.at(Math.min(line.length, t + 0.4))]
    return -Math.atan2(b[3] - a[3], b[1] - a[1]) * smooth(line.mark[bend - 2], line.mark[bend], t)
  }
  const spine = (t: number) => {
    const row = line.at(t)
    return v3(row[3], row[1], 0)
  }
  return {
    line, spine,
    skin: (a, t) => {
      const row = line.at(t)
      const offset = turned(v3(row[0] * Math.sin(a), 0, row[2] * Math.cos(a)), v3(0, 0, 1), lean(t))
      const reach = Math.hypot(row[0], row[2]) / Math.SQRT2
      offset.y += slope * (0.65 * Math.sin(2 * a + 0.41) + 0.37 * Math.cos(3 * a) + 0.16 * Math.sin(5 * a)) * smooth(7, 20, reach) * smooth(line.mark[edge], line.mark[edge - 1], t)
      return offset.add(spine(t))
    },
  }
}

function welt(form: Form, hold: Grip, path: (a: number) => Vector3, count: number, piping: Paint, thread: Paint, thick = 0.4) {
  const ring = Array.from({ length: 145 }, (_, i) => path((i / 144) * TAU))
  form.cord(Kind.Leather, hold, ring, thick, piping, 8)
  for (let i = 0; i < count; i++) {
    const a = (i / count) * TAU
    const [p, q] = [path(a), path(a + (0.4 / count) * TAU)]
    const along = q.clone().sub(p)
    const out = v3(p.x, 0, p.z).normalize()
    const across = along.clone().cross(out).normalize().multiplyScalar(thick * 1.5)
    const peak = p.clone().add(q).multiplyScalar(0.5).addScaledVector(out, thick * 0.95)
    form.sew(hold, p.clone().sub(across), peak, q.clone().add(across), thick * 0.46, thread)
  }
}

function seam(form: Form, hold: Grip, skin: Skin, a: number, from: number, to: number, count: number, ridge: Paint, thread?: Paint) {
  form.cord(Kind.Leather, hold, Array.from({ length: 40 }, (_, i) => skin(a, mix(from, to, i / 39))), 0.32, ridge, 8)
  if (!thread) return
  for (let i = 0; i < count; i++) {
    const t = mix(from, to, (i + 0.5) / count)
    const step = (to - from) / count
    const n = normal(skin, a, t)
    const across = skin(a + 0.01, t).sub(skin(a - 0.01, t)).normalize().multiplyScalar(0.95)
    form.sew(hold, skin(a, t - step * 0.2).sub(across), skin(a, t).addScaledVector(n, 0.62 * Math.sign(n.dot(v3(Math.sin(a), 0.2, Math.cos(a))))), skin(a, t + step * 0.2).add(across), 0.24, thread)
  }
}

const follow = (form: Form, spine: (t: number) => Vector3, length: number): Grip => {
  const spots = Array.from({ length: 81 }, (_, i) => form.frame(spine((i / 80) * length)))
  return (p) => {
    let best = 0
    spots.forEach((q, i) => {
      if (q.distanceToSquared(p) < spots[best].distanceToSquared(p)) best = i
    })
    const a = smooth(0.42, 0.66, best / 80)
    const b = smooth(0.66, 0.9, best / 80)
    return [[Bone.HatLow, 1 - a], [Bone.HatMid, a * (1 - b)], [Bone.HatTip, a * b]]
  }
}

export function elder(head: Form): Crest {
  const felt = paint('ae362b')
  const [piping, thread] = [paint('682523'), paint('d68244')]
  const swung = new Form(head.model, (p) => head.frame(turned(p.clone(), UP, -0.97)))
  const form = new Form(head.model, (p) => swung.frame(turned(p.clone(), UP, 0.56)))
  const { line, skin, spine } = curled([
    [0.1, -1.6, 0.1, 0], [15.7, -1.65, 15, 0], [16.83, -1.2, 16.3, 0], [17.41, -0.1, 16.81, 0], [17.35, 2.7, 16.69, 0], [16.96, 4.41, 16.29, 0], [16.23, 4.84, 15.9, 0], [15.12, 4.29, 14.47, 0],
    [14.86, 5.13, 14.21, 0], [14.99, 5.81, 14.38, 0], [13.9, 9, 13, 0], [11.5, 15, 10.7, -1.42], [8.7, 20.8, 8.1, -3.92], [6.3, 25, 6, -7.39], [4.81, 27.3, 4.56, -11.31], [3.65, 27.19, 3.67, -15.23],
    [2.2, 25.55, 2, -18.49], [1.1, 22.67, 1.1, -19.94], [0.04, 21.3, 0.1, -20.24],
  ], 11, 9, 1.35)
  const hold = follow(form, spine, line.length)
  const groove = (t: number) => smooth(1.4, 0, Math.abs(t - line.mark[7] - 0.2))
  const folds: Skin = (a, t) => {
    const s = t / line.length
    const inner = Math.max(0, -Math.sin(a))
    const depth = 0.3 * smooth(0.5, 0.62, s) * smooth(0.9, 0.76, s) * Math.sin(t * 1.15 + 0.8 * Math.sin(a * 2)) * inner + 0.34 * smooth(0.34, 0.46, s) * smooth(0.8, 0.6, s) * Math.sin(2 * a + t * 0.35)
    return skin(a, t).addScaledVector(normal(skin, a, t), depth)
  }
  ply(form, Kind.Knit, hold, line, folds, 150, 120, (_, t) => dark(wash(felt, light(felt, 0.12), smooth(line.mark[6], line.mark[4], t)), 0.5 * groove(t)), [58, 42])
  welt(form, hold, (a) => skin(a, line.mark[5]), 44, piping, thread)
  seam(form, hold, folds, (17 / 32) * TAU, line.mark[9], line.mark[16], 22, paint('672120'), FLAX)
  for (let i = 0; i < 30; i++) {
    const [a, b] = [(i / 30) * TAU, ((i + 0.8) / 30) * TAU]
    const [from, to] = [line.mark[3] + 0.3, line.mark[4] + 0.6]
    const middle = skin(mix(a, b, 0.5), mix(from, to, 0.5))
    form.sew(hold, skin(a, from), middle.add(v3(middle.x, 0, middle.z).normalize().multiplyScalar(0.5)), skin(b, to), 0.3, paint('e3894e'))
  }
  for (const [t, size] of [[line.mark[9] + 2.6, 1], [line.mark[10] + 4.4, 0.85]]) {
    const a = 0.41 + 0.1
    for (const s of [-1, 1]) {
      const [from, to] = [folds(a - s * 0.13 * size, t - 1.5 * size), folds(a + s * 0.13 * size, t + 1.5 * size)]
      form.sew(hold, from, folds(a, t).addScaledVector(v3(Math.sin(a), 0.3, Math.cos(a)), s > 0 ? 0.55 : 0.3), to, 0.3, paint('e0bd84'))
    }
  }
  const rim = outline([[15.9, 0.6, 15.9, 0], [21, -0.3, 21, 0], [26.4, -2.5, 26.4, 0], [27.3, -3.2, 27.3, 0], [26.5, -3.7, 26.5, 0], [21, -1.4, 21, 0], [15.9, -0.4, 15.9, 0]])
  const flat: Skin = (a, t) => {
    const row = rim.at(t)
    const reach = smooth(17, 27, row[0])
    const lift = reach * (1.7 * Math.sin(2 * a + 0.4) + 0.8 * Math.cos(3 * a) + 2.4 * (Math.sin(a) * 0.825 + Math.cos(a) * 0.565))
    return v3(row[0] * Math.sin(a), row[1] + lift, row[2] * Math.cos(a))
  }
  ply(swung, Kind.Knit, low, rim, flat, 44, 132, () => dark(felt, 0.1), [84, 13])
  welt(swung, low, (a) => flat(a, rim.mark[3]), 84, piping, thread, 0.42)
  return { mid: form.frame(spine(line.length * 0.6)), tip: form.frame(spine(line.length * 0.8)) }
}

export function tracker(form: Form): Crest {
  const felt = paint('396b97')
  const dome = outline([[0.1, -1, 0.1, 0], [15, -1, 14, 0], [16.6, 1, 15.6, 0], [16.25, 7, 15.25, 0], [15, 12, 14, 0], [12.7, 16, 11.8, 0], [9.3, 19.5, 8.7, 0.74], [5, 21.6, 4.3, 1.53], [0.1, 22.4, 0.1, 2.71]])
  const skin: Skin = (a, t) => {
    const row = dome.at(t)
    return v3(row[0] * Math.sin(a) + row[3], row[1], row[2] * Math.cos(a))
  }
  const hold: Grip = (p) => {
    const a = smooth(form.frame(v3(0, 13, 0)).y, form.frame(v3(0, 22, 0)).y, p.y)
    return [[Bone.HatLow, 1 - a], [Bone.HatMid, a]]
  }
  const rows = (dome.length - dome.mark[3]) / 0.94
  form.turn(Kind.Isle, hold, 70, 120, (a, v) => skin(a, mix(dome.mark[2], dome.length, v)), () => felt, [112, rows])
  const cuff = outline([[14, -1.6, 13, 0], [16.81, -1.98, 15.81, 0], [17.73, -1.41, 16.73, 0], [18.12, -0.5, 17.12, 0], [18.19, 1.34, 17.19, 0], [17.97, 3.65, 16.97, 0], [17.43, 4.91, 16.43, 0], [16.51, 5.12, 15.51, 0], [15.6, 4.6, 14.6, 0]])
  const band: Skin = (a, t) => {
    const row = cuff.at(t)
    const rib = 0.55 * Math.abs(Math.sin(a * 16)) ** 0.7 - 0.35
    return v3((row[0] + rib) * Math.sin(a), row[1] + 0.49 * Math.sin(2 * a) + 0.33 * Math.cos(3 * a), (row[2] + rib) * Math.cos(a))
  }
  ply(form, Kind.Knit, low, cuff, band, 30, 224, (a) => dark(light(felt, 0.09), 0.2 * (1 - Math.abs(Math.sin(a * 16)))), [64, 9])
  const top = v3(3.21, 24.9, -1.45)
  pelt(form, { rows: 22, sides: 34, closed: true, long: 3.3, color: WOOL[0], tip: paint('fff6e2'), hold: only(Bone.HatMid), fall: v3(0, -0.25, 0), layers: 13, at: (a, v) => {
    const b = Math.PI * (v - 0.5)
    const ring = Math.max(1e-3, Math.cos(b))
    return v3(4.3 * ring * Math.sin(a), 3.9 * Math.sin(b), 4.2 * ring * Math.cos(a)).add(top)
  } })
  return { mid: form.frame(v3(0, 13, 0)), tip: form.frame(v3(2, 21, -1)) }
}

export function scout(form: Form): Crest {
  const felt = paint('407356')
  const hide = paint('73462c')
  const line = outline([[0.1, -1.5, 0.1, 0], [15.2, -1.4, 14.7, 0], [18.4, 0, 17.4, 0], [19.2, 3, 18.3, -1], [19.7, 7, 18.5, -1.7], [18.4, 11.8, 17, -2.5], [15.3, 15.5, 14, -3.3], [10, 18.9, 10, -4], [0.1, 20.5, 0.1, -4.8]], 0.7)
  const skin: Skin = (a, t) => {
    const row = line.at(t)
    const panel = Math.abs((((a / TAU) * 6 + 0.5) % 1) * 2 - 1)
    const puff = (1 - 0.5 * Math.exp(-(((1 - panel) / 0.16) ** 2)) * smooth(line.mark[2], line.mark[3], t) * smooth(line.length, line.mark[7], t) / 10)
    return v3(row[0] * puff * Math.sin(a) + row[3], row[1] * mix(1, puff, 0.5), row[2] * puff * Math.cos(a))
  }
  ply(form, Kind.Wool, low, line, skin, 64, 168, (_, t) => light(felt, 0.05 * smooth(line.mark[4], line.mark[7], t)), [2 * Math.PI * 16.5 * 0.878, line.length * 0.89])
  for (let i = 0; i < 6; i++) seam(form, low, skin, ((i + 0.5) / 6) * TAU, line.mark[3], line.mark[7] + 8, 0, dark(felt, 0.42))
  form.oval(Kind.Wool, low, v3(-4.8, 20.4, 0), v3(1.9, 0.95, 1.9), dark(felt, 0.2), { sides: 20 })
  const belt = outline([[15.2, -1.65, 14.7, 0], [18.36, -1.65, 17.42, 0], [19.0, -0.6, 18.2, -0.2], [19.5, 1.5, 18.75, -0.5], [18.5, 2.3, 17.7, -0.5]])
  const strap: Skin = (a, t) => {
    const row = belt.at(t)
    return v3(row[0] * Math.sin(a) + row[3], row[1], row[2] * Math.cos(a))
  }
  ply(form, Kind.Leather, low, belt, strap, 16, 90, () => hide, [1, 1])
  welt(form, low, (a) => strap(a, belt.mark[3] + 0.3), 52, dark(hide, 0.35), FLAX, 0.36)
  const peak = (a: number, k: number, lift: number) => {
    const x = 16.4 * Math.sin(a) * k
    const z = 14 + (Math.cos(a) > 0 ? 13.2 : 3) * Math.cos(a) * k
    return v3(x, 0.1 + lift - 0.011 * x * x - 0.2 * (z - 15), z)
  }
  form.turn(Kind.Wool, low, 22, 96, (a, v) => {
    const b = (v - 0.5) * Math.PI
    return peak(a, Math.max(1e-3, Math.cos(b)) ** 0.4, 0.55 * Math.sin(b))
  }, () => light(felt, 0.03), [34, 1])
  form.cord(Kind.Leather, low, Array.from({ length: 97 }, (_, i) => peak((i / 96) * TAU, 1.01, 0)), 0.42, dark(hide, 0.2), 8)
  for (let i = 0; i < 26; i++) {
    const a = (i / 25 - 0.5) * 2.7
    form.sew(low, peak(a, 0.9, 0.5), peak(a + 0.025, 0.9, 0.85), peak(a + 0.05, 0.9, 0.5), 0.17, FLAX)
  }
  const pin = v3(11.68, 4.81, 13.71)
  const tilt = (p: Vector3) => turned(p, UP, 0.52)
  form.oval(Kind.Metal, low, pin, v3(3, 3.1, 1.4), GOLD, { tilt, sides: 30 })
  form.oval(Kind.Metal, low, pin.clone().add(v3(0.6, 0, 1.0)), v3(2.1, 2.2, 0.95), paint('6a2f24'), { tilt, sides: 26 })
  feather(form, pin)
  return { mid: form.frame(v3(-2, 12, 0)), tip: form.frame(v3(-3, 18, 0)) }
}

function feather(form: Form, pin: Vector3) {
  const stem = (t: number) => pin.clone().add(v3(12.45 * t + 0.81 * Math.sin(t * Math.PI), 20.03 * t + 1.32 * Math.sin(t * Math.PI), 0.91 - 10.84 * t * t))
  const notches: Record<number, number[]> = { 1: [0.33, 0.62, 0.8], [-1]: [0.2, 0.47, 0.71] }
  const hold: Grip = (p) => {
    const a = smooth(form.frame(v3(0, 8, 0)).y, form.frame(v3(0, 22, 0)).y, p.y)
    return [[Bone.HatLow, 1 - a], [Bone.HatMid, a]]
  }
  const vane = new Mesh()
  const seams = lattice(vane, 120, 32, (q, v) => {
    const [across, face] = [Math.sin(q * TAU), Math.cos(q * TAU)]
    const s = across < 0 ? -1 : 1
    const u = Math.abs(across)
    const t = mix(0.06, 1, v)
    const gap = notches[s].reduce((sum, n) => sum + Math.exp(-(((t - n) / (t > n ? 0.035 : 0.007)) ** 2)) * 0.6, 0)
    const reach = across * 3.7 * Math.max(0.001, Math.sin(Math.min(1, t) * Math.PI)) ** 0.7 * (1 - clamp(gap) * u ** 0.6)
    return stem(clamp(t + 0.07 * u * Math.sin(Math.min(1, t) * Math.PI))).add(v3(0.92 * reach, -0.46 * reach, -0.51 * reach + face * 0.16 + 0.4 * u * u))
  }, (q, v) => {
    const u = Math.abs(Math.sin(q * TAU))
    return linear(dark(wash(wash(paint('7c1f2a'), paint('d9562a'), clamp(0.2 + 0.7 * v + 0.25 * u)), paint('f0c07c'), smooth(0.84, 1, v)), 0.1 + 0.1 * Math.sin(v * 150 + u * 14) + (Math.sin(q * TAU) > 0 ? 0.12 : 0)))
  }, true)
  for (let i = 0; i < vane.count; i++) {
    const u = Math.abs(Math.sin(vane.uv[i * 2] * TAU))
    vane.uv[i * 2] = vane.uv[i * 2 + 1] * 34 - u * 3
    vane.uv[i * 2 + 1] = u * 0.04
  }
  form.place(vane, Kind.Hair, hold, seams)
  form.cord(Kind.Wood, hold, Array.from({ length: 41 }, (_, i) => stem(i / 40)), (t) => mix(0.3, 0.08, t), paint('ecd2a0'), 8)
}

export function trapper(form: Form): Crest {
  const hide = paint('9a6038')
  const [piping, thread] = [dark(hide, 0.42), FLAX]
  const line = outline([[0.1, -3, 0.1, 0], [15.77, -3.1, 15, 0], [17.31, -1.1, 16.64, 0], [17.65, 3.57, 16.8, 0], [17.98, 10.77, 16.86, 0], [17.19, 14.42, 16.46, 0], [14.55, 17.42, 14.14, 0], [10.21, 19.21, 10, 0], [5.41, 19.84, 5.1, 0], [0.1, 20.13, 0.1, 0]], 0.5)
  const square = (a: number): [number, number] => [Math.sign(Math.sin(a)) * Math.abs(Math.sin(a)) ** 0.82, Math.sign(Math.cos(a)) * Math.abs(Math.cos(a)) ** 0.82]
  const skin: Skin = (a, t) => {
    const row = line.at(t)
    const [s, c] = square(a)
    const dent = 0.18 * Math.sin(3 * a + t * 0.4) * Math.sin(t * 0.5)
    return v3((row[0] + dent) * s, row[1], (row[2] + dent) * c - 0.73)
  }
  ply(form, Kind.Leather, low, line, skin, 60, 120, () => dark(hide, 0.04), [1, 1])
  for (let i = 0; i < 4; i++) seam(form, low, skin, ((i + 0.5) / 4) * TAU, line.mark[3], line.mark[8], 13, piping, thread)
  welt(form, low, (a) => skin(a, line.mark[2]), 46, piping, thread)
  const squash = (b: number, k: number) => Math.sign(b) * Math.abs(b) ** k
  pelt(form, { rows: 20, sides: 72, closed: true, long: 2.0, color: WOOL[0], tip: WOOL[1], hold: low, fall: v3(0, -0.55, 0.1), at: (a, v) => {
    const b = Math.PI * (v - 0.5)
    const ring = Math.max(1e-3, Math.cos(b)) ** 0.63
    const p = v3(14.6 * ring * squash(Math.sin(a), 0.63), 5.4 * squash(Math.sin(b), 0.63), 2.2 * ring * squash(Math.cos(a), 0.63))
    const wrap = p.x / 15.2
    return turned(p, v3(1, 0, 0), -0.15).add(v3(0, 5.6 - 1.16 * wrap * wrap, 15.4 - 5.98 * wrap * wrap))
  } })
  for (const side of [-1, 1]) {
    const center = v3(side * 17, -3.73, 0)
    const tilt = (p: Vector3) => turned(turned(p, v3(0, 0, 1), side * 0.22), v3(1, 0, 0), 0.18)
    const hold: Grip = low
    pelt(form, { rows: 24, sides: 56, closed: true, long: 1.5, color: WOOL[0], tip: WOOL[1], hold, fall: v3(0, -0.5, 0), at: (a, v) => {
      const b = Math.PI * (v - 0.5)
      const ring = Math.max(1e-3, Math.cos(b)) ** 0.66
      return tilt(v3(2.0 * ring * squash(Math.sin(a), 0.66), 10.8 * squash(Math.sin(b), 0.66), 8.6 * ring * squash(Math.cos(a), 0.66))).add(center)
    } })
    const shell = center.clone().add(v3(side * 1.95, 2.1, 0))
    const pad = (a: number, v: number) => {
      const b = Math.PI * (v - 0.5)
      const ring = Math.max(1e-3, Math.cos(b)) ** 0.6
      return tilt(v3(2.1 * ring * squash(Math.sin(a), 0.6), 11.4 * squash(Math.sin(b), 0.6), 7.6 * ring * squash(Math.cos(a), 0.6))).add(shell)
    }
    form.turn(Kind.Leather, hold, 34, 64, pad, () => dark(hide, 0.02))
    const edge = (s: number, k: number, lift: number) => tilt(v3(side * lift, 11.4 * k * squash(Math.cos(s * TAU), 0.6), 7.6 * k * squash(Math.sin(s * TAU), 0.6))).add(shell)
    for (let i = 0; i < 40; i++) form.sew(hold, edge(i / 40, 0.8, 1.66), edge((i + 0.3) / 40, 0.8, 1.98), edge((i + 0.6) / 40, 0.8, 1.66), 0.22, thread)
    const tab = shell.clone().add(tilt(v3(side * 2.1, 0, 0)))
    form.oval(Kind.Leather, hold, tab, v3(0.56, 4.26, 1.87), dark(hide, 0.34), { tilt, square: 0.6, sides: 24 })
    form.oval(Kind.Metal, hold, tab.clone().add(v3(side * 0.54, -1.76, 0)), v3(0.5, 0.95, 0.95), GOLD, { sides: 16 })
  }
  return { mid: form.frame(v3(0, 12, 0)), tip: form.frame(v3(0, 18, 0)) }
}

export function witch(form: Form): Crest {
  const felt = paint('714686')
  const band = paint('3f3348')
  const { line, skin, spine } = curled([
    [0.1, -1.8, 0.1, 0], [20, -1.6, 20, 0], [24, -1.9, 23, 0], [25, -1.1, 24, 0], [24.6, 0, 23.5, 0], [20, 1.6, 19, 0], [16, 3, 15.5, 0], [14.5, 8, 14, 0], [11.6, 13, 11.2, 0.6], [10.3, 16, 10, 1.2], [7.5, 21, 7.8, 3.6],
    [5.2, 25, 5, 7.7], [3.5, 26.4, 4, 11], [2.3, 26.1, 2.8, 14], [1.4, 24.8, 1.4, 16], [0.1, 22.3, 0.1, 17.5],
  ], 9, 6, 2.82)
  const hold = follow(form, spine, line.length)
  const folds: Skin = (a, t) => {
    const s = t / line.length
    const inner = Math.max(0, Math.sin(a))
    const depth = 0.26 * smooth(0.62, 0.72, s) * smooth(0.92, 0.82, s) * Math.sin(t * 1.1 + 0.7 * Math.sin(a * 2)) * inner + 0.36 * smooth(0.52, 0.6, s) * smooth(0.85, 0.7, s) * Math.sin(2 * a + t * 0.4)
    return skin(a, t).addScaledVector(normal(skin, a, t), depth)
  }
  ply(form, Kind.Wool, hold, line, folds, 160, 140, (_, t) => light(felt, 0.06 * smooth(line.length * 0.5, line.length, t)), [2 * Math.PI * 14 * 0.85, line.length * 0.89])
  seam(form, hold, folds, (19 / 32) * TAU, line.mark[8], line.mark[13], 12, dark(felt, 0.5), paint('b895bd'))
  welt(form, low, (a) => skin(a, line.mark[3]), 72, dark(felt, 0.3), paint('d49860'), 0.42)
  const belt = outline([[15.2, 2.7, 15, 0], [16.4, 3.0, 15.9, 0], [16.2, 4.2, 15.7, 0], [14.6, 10.2, 14.2, 0], [12.6, 10.7, 12.3, 0]])
  const strap: Skin = (a, t) => {
    const row = belt.at(t)
    return v3(row[0] * Math.sin(a), row[1], row[2] * Math.cos(a))
  }
  ply(form, Kind.Leather, low, belt, strap, 16, 90, () => band, [1, 1])
  for (const [t, r] of [[belt.mark[1] + 0.3, 0.34], [belt.mark[3] - 0.1, 0.28]]) form.cord(Kind.Metal, low, Array.from({ length: 97 }, (_, i) => strap((i / 96) * TAU, t)), r, GOLD, 8)
  const clasp = v3(0, 6.85, -15.4)
  const tilt = (p: Vector3) => turned(turned(p, v3(0, 0, 1), Math.PI / 4), v3(1, 0, 0), 0.29)
  form.oval(Kind.Metal, low, clasp, v3(2.64, 2.64, 0.62), GOLD, { tilt, square: 0.4, sides: 32 })
  form.oval(Kind.Metal, low, clasp.clone().add(v3(0, 0.16, -0.57)), v3(1.8, 1.8, 0.7), paint('3aa7a6'), { tilt, square: 0.6, sides: 28 })
  form.turn(Kind.Metal, low, 48, 16, (a, v) => {
    const turn = 0.79 + (TAU - 1.58) * v
    const radius = 0.04 + Math.sin(Math.PI * v) ** 0.85
    const out = v3(Math.cos(turn), Math.sin(turn), -0.31 * Math.sin(turn))
    const center = v3(1.15, 6.85, 15.6).addScaledVector(out, 3.5)
    center.z -= center.x * center.x * 0.032
    return center.addScaledVector(out, 1.4 * radius * Math.cos(a)).add(v3(0, 0.2, 0.68).multiplyScalar(radius * Math.sin(a)))
  }, () => paint('e0b060'))
  return { mid: form.frame(spine(line.length * 0.72)), tip: form.frame(spine(line.length * 0.88)) }
}
