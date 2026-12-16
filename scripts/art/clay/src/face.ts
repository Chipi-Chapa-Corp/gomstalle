import { Vector3 } from 'three'
import { Bone, sided } from './bones'
import { dark, Form, light, linear, lock, outline, paint, wash, type Paint, type Row } from './form'
import { Mesh, TAU, v3 } from './mesh'
import { Kind, Model, only } from './model'
import { clamp, mix, smooth } from './random'
import { lattice, spline } from './sheet'
import { DROP } from './strand'

export interface Face {
  skin: Paint
  hair: Paint
  brow: Paint
  jaw: number
  chin: number
  bridge: number
  tip: number
  breadth: number
  crooked: number
  overhang: number
  hollow: number
  pouch: number
  brows: { thick: number; inner: number; arch: number; outer: number }
  eye: { span: number; high: number; wide: number; open: number; lean: number; iris: number; hue: Paint; low: number; lash: number; wing: boolean }
  mouth: { high: number; wide: number; slant: number; full: number; bow: number; rouge: Paint; teeth: boolean }
  glasses: boolean
  drops: boolean
}

export const MOODS = ['shut', 'focus', 'startle', 'cheek', 'fright', 'smile', 'strain'] as const
export type Mood = Partial<Record<(typeof MOODS)[number], number>>

const GOLD = paint('e2ad57')
const HEAD: Row[] = [
  [0.1, -15.35, 0.1, 8.5], [3.38, -15, 2.67, 8.17], [6.65, -13.6, 5.34, 6.62], [9.18, -11.5, 8.6, 4.31], [11.39, -8, 11.3, 1.93], [12.58, -5.65, 12.3, 1.34],
  [13.43, -3.2, 13.27, 0.6], [13.87, -1.6, 13.4, 0.45], [14.05, 0, 13.42, 0.25], [14.06, 1.7, 13.4, 0.22], [14.16, 3.43, 13.52, 0.26], [14.25, 5.3, 13.8, 0.38],
  [14.2, 8.7, 13.66, 0], [13, 12, 12.4, 0], [9, 15.7, 9, 0], [0.1, 17, 0.1, 0],
]
const LASH = paint('2a1410')
const WINK = 48
const SMACK = 64
const BROW = v3(6.05, 5.13, 13.13)
export const brow = (side: number) => v3(BROW.x * side, BROW.y, BROW.z)
const hump = (x: number, width: number) => Math.exp(-((x / width) ** 2))
const over = (a: number, b: number, k: number) => {
  const h = Math.max(k - Math.abs(a - b), 0) / k
  return Math.max(a, b) + h * h * k * 0.25
}

interface Skin {
  at: (turn: number, v: number) => { spot: Vector3; tone: Paint }
  over: (x: number, y: number) => { spot: Vector3; tone: Paint }
  normal: (x: number, y: number) => Vector3
}

function skin(f: Face): Skin {
  const shape = outline(HEAD, 0.75)
  const level = (t: number) => {
    const y = shape.at(t)[1]
    return y + f.chin * smooth(-5, -15.35, y)
  }
  const spot = (angle: number, t: number) => {
    const row = shape.at(t)
    const y = level(t)
    const width = row[0] + f.jaw * smooth(-2.2, -11, row[1]) * smooth(-15.35, -9.6, row[1])
    const across = Math.sin(angle) * width
    const curve = Math.cos(angle)
    const front = smooth(0, 0.18, curve)
    const bulb = hump(y - f.tip, 1.88)
    const strength = smooth(f.tip - 3.1, f.tip + 1.35, y) * smooth(7.5, f.tip + 0.18, y)
    const wide = Math.abs(across)
    const cheek = front * Math.exp(-(((wide - 8.31) / 4.52) ** 2) - ((y + 4.26 - wide * 0.15) / 3.23) ** 2)
    const socket = front * Math.exp(-(((wide - 5.65) / 3.65) ** 2) - ((y - 1.69) / 2.4) ** 2)
    const ridge = across - f.crooked * strength
    const nose = 0.53 * strength * hump(ridge, 1.59) + 0.61 * bulb * hump(ridge, f.breadth)
    const nostril = Math.exp(-(((Math.abs(ridge) - f.breadth * 0.86) / 1.08) ** 2) - ((y - f.tip + 0.31) / 0.94) ** 2)
    const ledge = Math.exp(-(((wide - 5.2) / 3.9) ** 2) - ((y - 4.3 + 0.05 * wide) / 1.2) ** 2)
    const bag = Math.exp(-(((wide - 5.9) / 2.4) ** 2) - ((y + 0.8) / 0.72) ** 2)
    const depth = row[3] + row[2] * curve + front * (row[2] * curve * 0.43 * (1 - curve) + cheek * 1.08 + f.bridge * nose + 0.68 * nostril - socket * f.hollow + f.overhang * ledge + f.pouch * bag)
    const rosy = wash(f.skin, paint('c44a37'), clamp(front * (cheek * 0.45 + nose * 0.53 + nostril * 0.21)))
    return { spot: v3(across, y, depth), width, tone: wash(rosy, paint('884139'), clamp(front * (socket * (0.38 + 0.2 * f.pouch) + bag * f.pouch * 0.6))) }
  }
  const on = (x: number, y: number) => {
    let [a, b] = [0, shape.length]
    for (let i = 0; i < 26; i++) {
      const t = (a + b) / 2
      if (level(t) < y) a = t
      else b = t
    }
    return spot(Math.asin(clamp(x / spot(0, a).width, -1, 1)), a)
  }
  return {
    at: (turn, v) => spot(turn - 0.64 * Math.sin(turn), v * shape.length),
    over: on,
    normal: (x, y) => {
      const e = 0.02
      return v3(on(x - e, y).spot.z - on(x + e, y).spot.z, on(x, y - e).spot.z - on(x, y + e).spot.z, 2 * e).normalize()
    },
  }
}

const eyeRing = (f: Face, side: number, a: number) => v3(side * (f.eye.span + (f.eye.wide + 1.45) * Math.cos(a)), f.eye.high + (Math.sin(a) > 0 ? 3.15 : 2.5) * Math.sin(a), 0)
const mouthRing = (f: Face, a: number) => v3((f.mouth.wide + 2.2) * Math.cos(a), f.mouth.high - 0.2 + (Math.sin(a) > 0 ? 2.0 : 2.9) * Math.sin(a), 0)

const inside = (f: Face, p: Vector3) => {
  const share = (x: number, y: number, wide: number, up: number, down: number) => Math.hypot(x / wide, y / (y > 0 ? up : down))
  return Math.min(share(Math.abs(p.x) - f.eye.span, p.y - f.eye.high, f.eye.wide + 1.45, 3.15, 2.5), share(p.x, p.y - f.mouth.high + 0.2, f.mouth.wide + 2.2, 2.0, 2.9))
}

export function visage(form: Form, f: Face, mood: Mood) {
  const flesh = skin(f)
  const head = only(Bone.Head)
  const mesh = new Mesh()
  const seams = lattice(mesh, 170, 230, (u, v) => flesh.at((u - 0.5) * TAU, v).spot, (u, v) => linear(flesh.at((u - 0.5) * TAU, v).tone), true)
  const share = Array.from({ length: mesh.count }, (_, i) => (mesh.position[i * 3 + 2] > 4 ? inside(f, v3().fromArray(mesh.position, i * 3)) : 9))
  share.forEach((s, i) => {
    if (s < 1.3) mesh.pinned.set(i, flesh.normal(mesh.position[i * 3], mesh.position[i * 3 + 1]))
  })
  const kept = []
  for (let i = 0; i < mesh.index.length; i += 3) {
    const corner = mesh.index.slice(i, i + 3)
    if (corner.some((k) => share[k] > 0.94)) kept.push(...corner)
  }
  mesh.index = kept
  chart(mesh)
  form.place(mesh, Kind.Face, head, seams)
  for (const side of [-1, 1]) eye(form, f, flesh, side, mood)
  mouth(form, f, flesh, mood)
}

const forward = (mesh: Mesh) => {
  mesh.normal = mesh.normal.map((_, i) => (i % 3 === 2 ? 1 : 0))
}

const chart = (mesh: Mesh) => {
  for (let i = 0; i < mesh.count; i++) {
    const x = mesh.position[i * 3]
    mesh.uv[i * 2] = x + Math.sign(x) * smooth(6, 2, mesh.position[i * 3 + 2]) * 100
    mesh.uv[i * 2 + 1] = mesh.position[i * 3 + 1]
  }
}

function patch(form: Form, flesh: Skin, around: number, rows: number, at: (a: number, j: number) => { spot: Vector3; tone: Paint; edge: boolean }) {
  const mesh = new Mesh()
  for (let j = 0; j <= rows; j++)
    for (let i = 0; i <= around; i++) {
      const { spot, tone, edge } = at((i / around) * TAU, j)
      const k = mesh.vertex(spot, v3(0, 0, 1), linear(tone), 0, 0, 0, 0)
      if (edge) mesh.pinned.set(k, flesh.normal(spot.x, spot.y))
      if (i && j) mesh.quad(k - around - 2, k - around - 1, k, k - 1)
    }
  chart(mesh)
  form.place(mesh, Kind.Face, only(Bone.Head), Array.from({ length: rows + 1 }, (_, j) => [j * (around + 1), j * (around + 1) + around]))
}

function eye(form: Form, f: Face, flesh: Skin, side: number, { shut = 0, focus = 0, startle = 0, cheek = 0 }: Mood) {
  const e = f.eye
  const head = only(Bone.Head)
  const tilt = (t: number) => (e.lean + 0.23 * focus - 0.39 * startle) * t + 0.08 * side
  const arch = (t: number) => Math.max(0, 1 - t * t) ** (e.wing ? 0.72 : 0.56)
  const lower = (t: number) => -arch(t) * (e.open + 0.17 * startle - 0.39 * cheek - e.low)
  const upper = (t: number) => mix(lower(t), (f.glasses ? Math.min(1 + 0.12 * t, arch(t) * 1.28) : arch(t) * (1 + 0.14 * t)) * e.open * (1 + 0.53 * startle - 0.32 * focus), 1 - shut)
  const middle = v3(side * e.span, e.high, 0)
  const root = flesh.over(middle.x, middle.y).spot.z
  const slope = [(flesh.over(middle.x + e.wide, middle.y).spot.z - flesh.over(middle.x - e.wide, middle.y).spot.z) / (2 * e.wide), (flesh.over(middle.x, middle.y + 2).spot.z - flesh.over(middle.x, middle.y - 2).spot.z) / 4]
  const ball = (x: number, y: number) => {
    const [dx, dy] = [x - middle.x, y - middle.y]
    const q = 1 - (dx / (e.wide + 1.5)) ** 2 - (dy / 3.3) ** 2
    return q > 0 ? root + slope[0] * dx + slope[1] * dy + 0.1 - 2.3 * (1 - Math.sqrt(q)) : -99
  }
  const rim = (a: number) => {
    const t = Math.cos(a)
    return v3(middle.x + side * e.wide * t, middle.y + tilt(t) + (Math.sin(a) >= 0 ? upper(t) : lower(t)), 0)
  }
  const THICK = 0.36
  const steps = [0, 0, 0.05, 0.14, 0.26, 0.42, 0.6, 0.78, 0.96, 1.16]
  const rows = steps.length + 5
  patch(form, flesh, WINK * 2, rows, (a, j) => {
    const from = rim(a)
    const to = eyeRing(f, side, a)
    const reach = to.clone().sub(from)
    const span = reach.length()
    const run = j < steps.length ? Math.min(steps[j], span * (j / rows)) : mix(Math.min(1.16, span * 0.6), span, (j - steps.length + 1) / (rows - steps.length + 1))
    const p = from.addScaledVector(reach.normalize(), run)
    const { spot, tone } = flesh.over(p.x, p.y)
    if (j === rows) return { spot, tone, edge: true }
    const high = Math.max(0, Math.sin(a))
    const lid = [-0.3, 0.05, 0.75, 1][j] ?? 1
    const fold = high ** 0.4 * (1 - 0.8 * shut) * Math.exp(-(((run - 0.92) / 0.15) ** 2))
    const puff = 0.12 * Math.exp(-(((run - 0.45) / 0.3) ** 2))
    const cover = ball(p.x, p.y) + THICK * lid
    const z = j < 3 ? cover : over(spot.z, cover, 0.4) + puff - 0.2 * fold
    const line = j < 4 ? smooth(0.2, 0.06, run) * (high > 0 ? 0.9 : 0.62) : 0
    return { spot: v3(p.x, p.y, mix(z, spot.z, smooth(0.55, 1, run / span))), tone: wash(dark(tone, 0.3 * fold), LASH, line), edge: false }
  })
  const globe = new Mesh()
  lattice(globe, 30, 44, (u, v) => {
    const [x, y] = [middle.x + (u - 0.5) * 2 * (e.wide + 1.0), middle.y + (v - 0.5) * 5.4]
    return v3(x, y, Math.max(ball(x, y), root - 4))
  }, (u, v) => {
    const t = clamp((side * (u - 0.5) * 2 * (e.wide + 1.0)) / e.wide, -1, 1)
    const y = (v - 0.5) * 5.4
    const t0 = e.lean * t + 0.08 * side
    const above = (f.glasses ? Math.min(1 + 0.12 * t, arch(t) * 1.28) : arch(t) * (1 + 0.14 * t)) * e.open
    return linear(wash(paint('f7ecd9'), paint('6d4a44'), 0.9 * smooth(-1.15, 0.15, y - t0 - above) + 0.35 * smooth(0.75, 1.05, Math.abs(t))))
  }, false)
  for (let i = 0; i < globe.count; i++) {
    globe.uv[i * 2] = (globe.position[i * 3] - middle.x + side * 0.25) / e.iris
    globe.uv[i * 2 + 1] = (globe.position[i * 3 + 1] - middle.y + 0.06) / e.iris
  }
  forward(globe)
  form.place(globe, Kind.Eye, head)
  const brim: Vector3[] = []
  const thick: number[] = []
  const last = e.wing ? 0.94 : 0.99
  for (let i = 0; i <= 40; i++) {
    const t = mix(-0.985, last, i / 40)
    const y = tilt(t) + upper(t)
    const x = middle.x + side * e.wide * t
    brim.push(v3(x, middle.y + y + 0.1, over(flesh.over(x, middle.y + y).spot.z, ball(x, middle.y + y) + THICK, 0.4) + 0.06))
    thick.push(((e.wing ? 0.1 : 0.05) + e.lash * arch(t) + (e.wing ? 0.074 : 0.03) * t) * smooth(-1.06, -0.75, t) + 0.03)
  }
  if (e.wing)
    for (let i = 1; i <= 12; i++) {
      const out = mix(-0.15, 1.3, i / 12)
      const x = middle.x + side * (e.wide + out)
      const y = middle.y + tilt(1) + 0.27 + 0.54 * out + 0.1
      brim.push(v3(x, y, flesh.over(x, y).spot.z + 0.2 + 0.12 * out))
      thick.push(0.27 - 0.185 * ((out + 0.15) / 1.45))
    }
  const path = spline(brim, 72)
  const lash = new Mesh()
  lattice(lash, 72, 10, (u, v) => {
    const k = v * 72
    const i = Math.min(71, Math.floor(k))
    const p = path[i].clone().lerp(path[i + 1], k - i)
    const along = path[Math.min(72, i + 1)].clone().sub(path[Math.max(0, i - 1)]).normalize()
    const up = v3(0, 0, 1).cross(along).normalize().multiplyScalar(side)
    const s = clamp(v) * (thick.length - 1)
    const w = mix(thick[Math.floor(s)], thick[Math.min(thick.length - 1, Math.floor(s) + 1)], s % 1)
    const a = u * TAU
    return p.addScaledVector(up, w * 1.25 * Math.cos(a) + w * 0.3).add(v3(0, 0, (0.1 + 0.55 * w) * Math.sin(a)))
  }, () => linear(dark(LASH, 0.35)), true)
  form.place(lash, Kind.Skin, head)
}

function mouth(form: Form, f: Face, flesh: Skin, { focus = 0, fright = 0, smile = 0, strain = 0 }: Mood) {
  const m = f.mouth
  const wide = m.wide + 0.72 * smile
  const curve = (t: number) => t * t * (0.07 + smile * (0.77 + 0.86 * smile) - 1.05 * fright) + m.slant * t - 0.29 * focus
  const gap = (m.teeth ? 0.1 : 0.035) + 0.86 * fright + (m.teeth ? 0.42 : 0.16) * smile ** 2 + 0.42 * strain
  const bow = (t: number) => 0.22 * smooth(0, 0.29, Math.abs(t)) * smooth(0.64, 0.29, Math.abs(t))
  const rim = (a: number) => {
    const t = Math.cos(a)
    return v3(wide * t, m.high + curve(t) + Math.sign(Math.sin(a)) * gap * Math.sin(a) ** 2, 0)
  }
  const lip = (a: number) => {
    const t = Math.cos(a)
    const body = Math.sin(a) ** 2
    return Math.sin(a) > 0 ? Math.max(0.05, (m.full + m.bow * bow(t) * 1.6) * body * 0.95 - 0.04) : Math.max(0.05, (m.full * 1.25 + 0.1) * body)
  }
  const inner = 6
  const rows = 22
  patch(form, flesh, SMACK * 2, rows, (a, j) => {
    const from = rim(a)
    const to = mouthRing(f, a)
    const reach = to.clone().sub(from)
    const span = reach.length()
    const high = lip(a)
    const full = Math.sin(a) ** 2
    const f0 = j <= 1 ? 0 : j <= 1 + inner ? (j - 1) / inner : 1
    const run = j <= 1 + inner ? high * f0 : mix(high, span, ((j - 1 - inner) / (rows - 1 - inner)) ** 1.35)
    const p = from.addScaledVector(reach.normalize(), run)
    const { spot, tone } = flesh.over(p.x, p.y)
    if (j === rows) return { spot, tone, edge: true }
    const red = wash(tone, m.rouge, 0.66)
    if (j === 0) return { spot: v3(p.x, p.y, spot.z - 0.75), tone: dark(m.rouge, 0.6), edge: false }
    const bulge = run <= high ? mix(-0.14, 0.1, f0) + (0.12 + 0.62 * m.full) * full ** 0.6 * Math.sin(Math.PI * clamp(0.12 + 0.82 * f0)) ** 0.8 : 0.1 * Math.exp(-((run - high) / 0.35))
    const border = run > high ? smooth(high + 0.28, high, run) : 1
    const crease = 0.14 * Math.exp(-((Math.abs(Math.abs(Math.cos(a)) - 1) * wide + run) / 0.22))
    return { spot: v3(p.x, p.y, spot.z + bulge), tone: dark(wash(tone, dark(red, 0.5 * smooth(0.3, 0, f0)), border), crease), edge: false }
  })
  const well = new Mesh()
  lattice(well, 10, SMACK, (u, v) => {
    const a = u * TAU
    const p = rim(a)
    const q = v3(mix(p.x, 0, v), mix(p.y, m.high + curve(0) * 0.5, v), 0)
    return q.setZ(flesh.over(q.x, q.y).spot.z - 0.7 - 2.4 * Math.sqrt(v))
  }, (_, v) => linear(dark(paint('6a2422'), 0.35 + 0.5 * v)), true)
  forward(well)
  form.place(well, Kind.Skin, only(Bone.Head))
  const ivory = paint('fff0cf')
  const tooth = (left: number, right: number, top: (x: number) => number, long: number, deep: number) =>
    form.turn(Kind.Skin, only(Bone.Head), 12, 20, (a, v) => {
      const b = (v - 0.5) * Math.PI
      const round = Math.max(1e-3, Math.cos(b)) ** 0.35
      const x = mix(left, right, 0.5) + ((right - left) / 2) * round * Math.sign(Math.sin(a)) * Math.abs(Math.sin(a)) ** 0.4
      const y = top(x) - long * (0.5 - 0.5 * Math.sign(Math.sin(b)) * Math.abs(Math.sin(b)) ** 0.5)
      return v3(x, y, flesh.over(x, m.high).spot.z - deep + 0.22 * round * Math.sign(Math.cos(a)) * Math.abs(Math.cos(a)) ** 0.6)
    }, () => ivory)
  const ceiling = (x: number) => m.high + curve(x / wide) + gap * (1 - (x / wide) ** 2) + 0.3
  if (m.teeth) {
    tooth(-1.63, -0.3, ceiling, 0.78, 0.42)
    tooth(-0.26, 1.09, ceiling, 0.74, 0.42)
  } else for (let i = -2; i < 2; i++) tooth(i * 0.95 + 0.03, i * 0.95 + 0.92, (x) => ceiling(x) + 0.32, 0.56 - 0.05 * Math.abs(i + 0.5), 0.85)
  form.oval(Kind.Skin, only(Bone.Head), v3(0, m.high + curve(0) - gap - 0.15, flesh.over(0, m.high).spot.z - 1.5), v3(wide * 0.5, 0.45, 1.1), paint('a8443e'), { sides: 20 })
}

export function trimmings(form: Form, f: Face) {
  const head = only(Bone.Head)
  for (const side of [-1, 1]) {
    ear(form, f, side)
    const tuft = new Mesh()
    const b = f.brows
    const at = brow(side)
    const spot = (x: number, y: number, z: number) => v3(side * x, y, z).add(at)
    if (f.glasses)
      for (let i = 0; i < 8; i++) {
        const s = i / 7
        lock(tuft, {
          start: spot(-4.5 + 1.9 * s, -1.5 + 1.1 * s, 1.5 - 0.5 * s), bend: spot(0.6 + 1.6 * s, 0.7 + 1.5 * s, 1.5 - 0.7 * s), end: spot(7.6 + Math.sin(i * 2.2), 0.9 + 3.6 * s, -1.5 - 1.1 * s),
          wide: 0.9 - 0.24 * s, deep: 0.82 - 0.2 * s, color: light(f.brow, 0.05 * Math.sin(i * 2.7)), taper: 0.55, strands: 2,
        })
      }
    else {
      lock(tuft, { start: spot(-4.06, b.inner, 1.23), bend: spot(0.33, b.arch, 0.41), end: spot(5.59, b.outer, -3.15), wide: b.thick, deep: 1.05, color: f.brow, strands: 1, rows: 20 })
      lock(tuft, { start: spot(-4.06, b.inner + 0.16, 1.44), bend: spot(0.6, b.arch + 0.86 * b.thick, 0.65), end: spot(4.44, b.outer * 0.58, -1.74), wide: b.thick * 0.72, deep: 0.71, color: light(f.brow, 0.1), strands: 2, rows: 18 })
    }
    form.place(tuft, Kind.Hair, only(sided(Bone.BrowLeft, side)))
    if (f.drops) {
      const stud = v3(side * 15.28, -3.48, 3.5)
      const { hold } = form.hang(Bone.Head, [stud, stud.clone().add(v3(0, -5.8, 0))], [0.05], DROP)
      form.oval(Kind.Metal, head, stud, v3(0.81, 0.81, 0.81), GOLD, { sides: 14 })
      form.cord(Kind.Metal, hold, [stud, stud.clone().add(v3(0, -1.6, 0)), stud.clone().add(v3(0, -3.2, 0))], 0.2, GOLD, 6)
      const drop = outline([[0.02, -2.28, 0.02, 0], [1.23, 0, 1.23, 0], [0.02, 1.73, 0.02, 0]])
      form.turn(Kind.Metal, hold, 12, 8, (a, v) => {
        const row = drop.at(v * drop.length)
        return v3(row[0] * Math.sin(a), row[1], row[2] * Math.cos(a)).add(stud).add(v3(0, -3.72, 0))
      }, () => GOLD)
    }
  }
  if (f.glasses) spectacles(form)
}

function ear(form: Form, f: Face, side: number) {
  const [start, bend, end] = [v3(side * 11, -3.82, 1.9), v3(side * 15.32, -1.46, 2.16), v3(side * 20.8, 4.71, -1.97)]
  const cup = (a: number, v: number) => smooth(0.1, 0.55, -Math.sin(a)) * smooth(0.34, 0.5, v) * smooth(0.97, 0.75, v)
  form.turn(Kind.Skin, only(Bone.Head), 34, 30, (a, v) => {
    const left = start.clone().lerp(bend, v)
    const right = bend.clone().lerp(end, v)
    const axis = right.clone().sub(left).normalize()
    const across = axis.clone().cross(v3(0, 0, 1)).normalize()
    const front = axis.clone().cross(across)
    const radius = Math.max(1e-3, Math.sin(Math.PI * v ** 0.72)) ** 0.76
    return left.lerp(right, v).addScaledVector(across, 3.7 * Math.cos(a) * radius).addScaledVector(front, 2.29 * Math.sin(a) * radius * (1 - 1.35 * cup(a, v) * (1 - Math.abs(Math.cos(a)) ** 3)))
  }, (a, v) => wash(wash(f.skin, paint('c9604a'), 0.3 * smooth(0.35, 0.95, v)), paint('8e3a30'), 0.78 * cup(a, v)))
}

function spectacles(form: Form) {
  const head = only(Bone.Head)
  const rings = [-1, 1].map((side) => Array.from({ length: 49 }, (_, i) => {
    const a = (i / 48) * TAU
    return v3(side * (5.95 + 4.22 * Math.cos(a)), 0.34 + 3.46 * Math.sin(a), 16.01 - 1.28 * Math.cos(a))
  }))
  rings.forEach((ring, i) => {
    const side = 2 * i - 1
    form.cord(Kind.Metal, head, ring, 0.25, GOLD, 8)
    form.cord(Kind.Metal, head, spline([ring[0], v3(side * 14.6, 0.9, 8), v3(side * 16.1, 1.3, 1.6), v3(side * 15.7, -0.4, -1.8)], 18), 0.22, GOLD, 8)
  })
  form.cord(Kind.Metal, head, spline([v3(-1.8, 0.73, 17.25), v3(-0.81, 1.24, 17.71), v3(0.8, 1.24, 17.71), v3(1.8, 0.73, 17.25)], 12), 0.27, GOLD, 8)
}
