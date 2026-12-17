import { Vector3 } from 'three'
import { blend, dye, hex, Mesh, polar, TAU, v3, type Rgb } from './mesh'
import { clamp, mix, seeded, type Rng } from './random'

const pick = <T>(r: Rng, list: T[]): T => list[Math.floor(r() * list.length)]
const within = (r: Rng, a: number, b: number) => a + (b - a) * r()

export interface TuftSpec {
  count: number
  width: number
  length: number
  hues: string[]
  broken: number
}

export const tufts: Record<string, TuftSpec> = {
  sedge: { count: 21, width: 0.0125, length: 0.36, hues: ['527c37', '739338', '49764b', '819339'], broken: 0.075 },
  fescue: { count: 38, width: 0.0062, length: 0.34, hues: ['6c823a', '628347', '879443', '577535'], broken: 0.075 },
  stubble: { count: 16, width: 0.007, length: 0.15, hues: ['6c823a', '628347', '879443'], broken: 0.4 },
}

export class Tuft extends Mesh {
  readonly blade: number[] = []
}

export function tuft(spec: TuftSpec, seed: number, steps: number, share: number, widen: number): Tuft {
  const r = seeded(seed * 911 + 7)
  const m = new Tuft()
  const hue = hex(pick(r, spec.hues))
  const sun = hex('b8ad56')
  const drift = within(r, -0.28, 0.28)
  const total = Math.round(spec.count * within(r, 0.85, 1.2))
  for (let j = 0; j < total; j++) {
    const a = j * 2.4 + within(r, -0.72, 0.72)
    const q = r() ** 0.66
    let p = polar(q * spec.length * 0.34, a, -spec.length * 0.08)
    const anchor = p
    let run = 0
    let h = spec.length * (1.17 - 0.36 * q) * within(r, 0.56, 1.28)
    const broken = r() < spec.broken
    if (broken) h *= within(r, 0.32, 0.77)
    const dry = broken || r() < 0.09
    const tone = dye(dry ? hex(pick(r, ['af7940', '976133', 'd2aa64'])) : hue, within(r, 0.41, 0.95))
    const tip = blend(tone, sun, within(r, 0.03, 0.41))
    const bend = within(r, 0.28, 1.18) + 1.15 * q
    const curl = r() < 0.18 ? within(r, 0.75, 2.09) : 0
    const twist = within(r, -1.6, 1.6)
    const w = spec.width * within(r, 0.65, 1.25) * widen
    const phase = r()
    if (j / total > share) continue
    let previous: number[] = []
    for (let i = 0; i <= steps; i++) {
      const s = i / steps
      const lean = 0.25 * q + bend * s ** 1.55 + curl * s ** 5
      const heading = a + 0.34 * twist * s
      const tangent = polar(Math.sin(lean), heading, Math.cos(lean))
      tangent.x += drift
      tangent.normalize()
      if (i) {
        p = p.clone().addScaledVector(tangent, h / steps)
        run += h / steps
      }
      const across = polar(1, heading + Math.PI / 2, 0)
      const normal = tangent.clone().cross(across).normalize()
      across.copy(normal).cross(tangent)
      const roll = twist * s
      const side = across.clone().multiplyScalar(Math.cos(roll)).addScaledVector(normal, Math.sin(roll))
      const ridge = tangent.clone().cross(side)
      const half = w * ((1 - (broken ? 0.61 : 1) * s ** 1.7) ** 0.72 + 0.012)
      const c = dye(blend(tone, tip, s * s), 0.2 + 0.96 * s ** 0.7)
      const weight = clamp((p.y / spec.length) * 0.9) ** 1.5
      if (ridge.y < 0) ridge.negate()
      const n = ridge.clone().addScaledVector(v3(0, 1, 0), 0.5)
      const row = [m.vertex(p.clone().addScaledVector(side, -half), n.clone().addScaledVector(side, -0.7).normalize(), dye(c, 0.88), weight, phase, anchor.x, anchor.z)]
      if (steps > 5) row.push(m.vertex(p.clone().addScaledVector(ridge, half * 0.38), n.clone().normalize(), dye(c, 1.16), weight, phase, anchor.x, anchor.z))
      row.push(m.vertex(p.clone().addScaledVector(side, half), n.clone().addScaledVector(side, 0.7).normalize(), c, weight, phase, anchor.x, anchor.z))
      row.forEach((_, k) => m.blade.push((2 * k) / (row.length - 1) - 1, run, s, phase))
      if (previous.length) for (let k = 0; k + 1 < row.length; k++) m.quad(previous[k], previous[k + 1], row[k + 1], row[k])
      previous = row
    }
  }
  return m
}

export interface FirSpec {
  seed: number
  reach: number
  base: number
  trunk: number
  tiers: number
  around: number
  steps: number
  droop: number
  sides: number
  sprays: number
}

const TILE = [[0, 0], [0.5, 0], [0, 0.5], [0.5, 0.5]]

export function fir(spec: FirSpec): Mesh {
  const r = seeded(spec.seed)
  const m = new Mesh()
  const heights = [-0.02, 0, 0.012, 0.03, 0.06, 0.12, 0.3, 0.55, 0.8, 0.985]
  const flare = [1.9, 1.75, 1.45, 1.2, 1.06, 1, 0.86, 0.6, 0.3, 0.04]
  const wander = r() * TAU
  m.tube(
    heights.map((y) => v3(0.006 * Math.sin(y * 7 + wander), y, 0.006 * Math.cos(y * 6 + wander))),
    flare.map((f) => f * spec.trunk),
    spec.sides,
    (i, a) => dye(hex('4a3a33'), (0.75 + 0.25 * Math.cos(3 * a + wander)) * (heights[i] > spec.base ? 0.6 : 1)),
    { bark: true, lobes: (i, a) => 1 + (heights[i] < 0.05 ? 0.28 * Math.max(0, Math.cos(5 * a + wander)) * (1 - heights[i] / 0.05) : 0) },
  )
  const top = 0.99
  const spray = (root: Vector3, dir: Vector3, length: number, wide: number, sag: number, curl: number, tone: Rgb, from: number, to: number, phase: number, fin: boolean) => {
    const across = dir.clone().cross(v3(0, 1, 0)).normalize()
    const [tu, tv] = TILE[r() < 0.5 ? 0 : 1]
    const flip = r() < 0.5 ? 1 : -1
    const v = (q: number) => tv + 0.5 * (0.5 + 0.485 * q * flip)
    const bank = within(r, -0.3, 0.3)
    const rows: number[][] = []
    const fins: number[][] = []
    const outward = v3(dir.x, 0, dir.z).normalize()
    const soft = outward.clone().multiplyScalar(0.55).add(v3(0, 0.8, 0)).normalize()
    for (let k = 0; k <= spec.steps; k++) {
      const f = k / spec.steps
      const p = root.clone().addScaledVector(dir, length * f).add(v3(0, length * (curl * f * f - sag * Math.sin(Math.PI * Math.min(f, 0.8))), 0))
      const u = tu + 0.5 * mix(0.012, 0.985, f)
      const c = dye(tone, mix(from, to, f))
      const weight = clamp(p.x * p.x + p.z * p.z, 0, 1) ** 0.5 / spec.reach
      const edge = (q: number) => p.clone().addScaledVector(across, q * wide).add(v3(0, wide * (q * bank - 0.34), 0))
      rows.push([
        m.vertex(edge(-1), soft.clone().addScaledVector(across, -0.5).normalize(), dye(c, 0.94), weight, phase, u, v(-1)),
        m.vertex(p, soft, c, weight, phase, u, v(0)),
        m.vertex(edge(1), soft.clone().addScaledVector(across, 0.5).normalize(), dye(c, 0.94), weight, phase, u, v(1)),
      ])
      if (fin) {
        const low = outward.clone().multiplyScalar(0.9).add(v3(0, 0.2, 0)).normalize()
        fins.push([m.vertex(p, low, dye(c, 0.84), weight, phase, u, v(0)), m.vertex(p.clone().add(v3(0, -wide * 0.86, 0)), low, dye(c, 0.62), weight, phase, u, v(0.94))])
      }
    }
    for (let k = 0; k < spec.steps; k++) {
      m.quad(rows[k][0], rows[k][1], rows[k + 1][1], rows[k + 1][0])
      m.quad(rows[k][1], rows[k][2], rows[k + 1][2], rows[k + 1][1])
      if (fin) m.quad(fins[k][0], fins[k][1], fins[k + 1][1], fins[k + 1][0])
    }
  }
  for (let i = 0; i < spec.tiers; i++) {
    const t = clamp((i + 0.5 * (r() - 0.5)) / (spec.tiers - 1))
    const y = mix(top, spec.base, t ** 1.4)
    const reach = spec.reach * (0.06 + 0.94 * t ** 1.12) * (t > 0.9 ? 0.9 : 1) * within(r, 0.86, 1.1)
    const n = Math.max(3, Math.round(spec.around * (0.6 + 0.5 * t)))
    const turn = r() * TAU
    for (let j = 0; j < n; j++) {
      const a = turn + (j / n) * TAU + within(r, -0.24, 0.24)
      const length = reach * within(r, 0.62, 1.2)
      const pitch = mix(0.6, -spec.droop, t ** 0.7) + within(r, -0.12, 0.1)
      const root = v3(0, y + within(r, -0.01, 0.01), 0)
      const dir = polar(Math.cos(pitch), a, Math.sin(pitch))
      const phase = r()
      const tone = dye(blend([0.84, 0.96, 1.02], [1.12, 1.08, 0.8], r() ** 1.6), within(r, 0.82, 1.16) * mix(1.12, 0.8, t))
      const sag = 0.16 * (0.3 + t)
      const curl = 0.1 + 0.1 * t
      spray(root, dir, length, length * within(r, 0.32, 0.42) * (spec.sprays ? 0.8 : 1.1), sag, curl, tone, 0.36, 1.06, phase, true)
      for (let q = 0; q < spec.sprays; q++) {
        const f = mix(0.24, 0.8, (q + r()) / spec.sprays)
        const hand = q % 2 ? 1 : -1
        const base = root.clone().addScaledVector(dir, length * f).add(v3(0, length * (curl * f * f - sag * Math.sin(Math.PI * f)), 0))
        const b = a + hand * within(r, 0.55, 1.05)
        const drop = pitch - within(r, 0.06, 0.42)
        const l = length * within(r, 0.36, 0.56) * (1.12 - 0.55 * f)
        spray(base, polar(Math.cos(drop), b, Math.sin(drop)), l, l * within(r, 0.34, 0.48), 0.1, 0.05, dye(tone, within(r, 0.85, 1.12)), mix(0.42, 0.9, f), 1.12, phase, q % 3 === 0)
      }
    }
  }
  return m
}

export interface CrownSpec {
  seed: number
  clusters: number
  size: number
  cards: number
  limbs: number
  trunk: number
  center: number
  radius: Vector3
  bark: string
  tile: number
  sides: number
}

export function leafCard(m: Mesh, r: Rng, p: Vector3, size: number, normal: Vector3, tile: number, tone: Rgb, weight: number, phase: number) {
  const axis = v3(r() - 0.5, r() - 0.5, r() - 0.5).normalize()
  const face = normal.clone().multiplyScalar(0.75).add(axis).normalize()
  const a = face.clone().cross(v3(r() - 0.5, 1, r() - 0.5)).normalize().multiplyScalar(size)
  const b = face.clone().cross(a).normalize().multiplyScalar(size)
  const [tu, tv] = TILE[tile]
  const center = m.vertex(p.clone().addScaledVector(face, size * 0.3), normal, tone, weight, phase, tu + 0.25, tv + 0.25)
  const ring: number[] = []
  for (let i = 0; i < 4; i++) {
    const x = i === 0 || i === 3 ? -1 : 1
    const y = i < 2 ? -1 : 1
    const q = p.clone().addScaledVector(a, x).addScaledVector(b, y)
    ring.push(m.vertex(q, normal.clone().addScaledVector(a, (x * 0.35) / size).addScaledVector(b, (y * 0.35) / size).normalize(), dye(tone, 0.94), weight, phase, tu + 0.25 + x * 0.245, tv + 0.25 + y * 0.245))
  }
  for (let i = 0; i < 4; i++) m.index.push(center, ring[i], ring[(i + 1) % 4])
}

export function crown(spec: CrownSpec): Mesh {
  const r = seeded(spec.seed)
  const m = new Mesh()
  const bark = hex(spec.bark)
  const heart = v3(0, spec.center, 0)
  const lean = within(r, -0.05, 0.05)
  const fork = spec.center - spec.radius.y * 0.55
  m.tube(
    [-0.03, 0, 0.03, 0.1, fork * 0.6, fork, spec.center + spec.radius.y * 0.3].map((y) => v3(lean * y * 2, y, lean * Math.sin(y * 5))),
    [2, 1.7, 1.25, 1.02, 0.85, 0.72, 0.15].map((k) => k * spec.trunk),
    spec.sides,
    () => bark,
    { bark: true },
  )
  for (let i = 0; i < spec.limbs; i++) {
    const a = i * 2.4 + r()
    const y = mix(fork * 0.8, spec.center + spec.radius.y * 0.1, i / spec.limbs)
    const end = heart.clone().add(v3(Math.cos(a) * spec.radius.x * 0.8, spec.radius.y * within(r, -0.3, 0.65), Math.sin(a) * spec.radius.z * 0.8))
    const start = v3(lean * y * 2, y, 0)
    const middle = start.clone().lerp(end, 0.5).add(v3(0, -0.02, 0))
    m.tube([start, middle, end], [spec.trunk * 0.42, spec.trunk * 0.24, spec.trunk * 0.07], Math.max(3, spec.sides - 3), () => dye(bark, 0.8), { bark: true })
  }
  for (let i = 0; i < spec.clusters; i++) {
    const y = 1 - (2 * (i + 0.5)) / spec.clusters
    const a = i * 2.39996 + r() * 0.6
    const ring = Math.sqrt(1 - y * y)
    const deep = r() ** 0.5
    const lump = 0.8 + 0.28 * Math.sin(3 * a + spec.seed) * Math.cos(4 * y + spec.seed)
    const d = v3(ring * Math.cos(a), y, ring * Math.sin(a))
    const p = heart.clone().add(d.clone().multiply(spec.radius).multiplyScalar(mix(0.52, 1, deep) * lump))
    const normal = d.clone().add(v3(0, 0.25, 0)).normalize()
    const tone = dye(blend([0.94, 0.86, 0.84], [1.1, 1.1, 1.02], r()), mix(0.42, 1.05, deep ** 1.6) * mix(0.74, 1.1, clamp(0.5 + 0.5 * y)))
    for (let k = 0; k < spec.cards; k++) leafCard(m, r, p, spec.size * within(r, 0.8, 1.2), normal, spec.tile, tone, 0.35 + 0.65 * deep, r())
  }
  return m
}
