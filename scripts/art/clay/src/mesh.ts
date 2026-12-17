import { Vector3 } from 'three'
import { clamp, hash2, mix, perlin, type Rng } from './random'

export type Rgb = [number, number, number]
export const v3 = (x = 0, y = 0, z = 0) => new Vector3(x, y, z)
export const TAU = Math.PI * 2

export const hex = (code: string): Rgb => {
  const n = parseInt(code, 16)
  return [((n >> 16) / 255) ** 2.2, (((n >> 8) & 255) / 255) ** 2.2, ((n & 255) / 255) ** 2.2]
}
export const dye = (c: Rgb, k: number): Rgb => [c[0] * k, c[1] * k, c[2] * k]
export const blend = (a: Rgb, b: Rgb, t: number): Rgb => [mix(a[0], b[0], t), mix(a[1], b[1], t), mix(a[2], b[2], t)]
export const polar = (r: number, a: number, y: number) => v3(r * Math.cos(a), y, r * Math.sin(a))

export class Mesh {
  position: number[] = []
  normal: number[] = []
  color: number[] = []
  phase: number[] = []
  uv: number[] = []
  index: number[] = []
  readonly pinned = new Map<number, Vector3>()

  get count() {
    return this.phase.length
  }

  vertex(p: Vector3, n: Vector3, c: Rgb, weight = 0, phase = 0, u = 0, v = 0): number {
    this.position.push(p.x, p.y, p.z)
    this.normal.push(n.x, n.y, n.z)
    this.color.push(c[0], c[1], c[2], weight)
    this.phase.push(phase)
    this.uv.push(u, v)
    return this.phase.length - 1
  }

  quad(a: number, b: number, c: number, d: number) {
    this.index.push(a, b, c, a, c, d)
  }

  tube(path: Vector3[], radii: number[], sides: number, tone: (i: number, a: number) => Rgb, options: { bark?: boolean; weight?: (i: number) => number; phase?: number; lobes?: (i: number, a: number) => number; cap?: boolean; lane?: number } = {}) {
    let axis = v3(0.31, 0.1, 0.94)
    let previous: number[] = []
    let run = 0
    path.forEach((p, i) => {
      const d = path[Math.min(path.length - 1, i + 1)].clone().sub(path[Math.max(0, i - 1)]).normalize()
      axis = axis.clone().addScaledVector(d, -axis.dot(d))
      if (axis.lengthSq() < 1e-4) axis = v3(0.7, 0.2, -0.6).addScaledVector(d, -d.x * 0.7 - d.y * 0.2 + d.z * 0.6)
      axis.normalize()
      const side = d.clone().cross(axis)
      if (i) run += p.distanceTo(path[i - 1])
      const ring: number[] = []
      for (let j = 0; j <= sides; j++) {
        const a = (j / sides) * TAU
        const n = axis.clone().multiplyScalar(Math.cos(a)).addScaledVector(side, Math.sin(a))
        const r = radii[i] * (options.lobes ? options.lobes(i, a) : 1)
        ring.push(
          this.vertex(p.clone().addScaledVector(n, r), n, tone(i, a), options.weight ? options.weight(i) : 0, options.phase ?? 0, options.bark ? -1 - (j / sides) * Math.max(1, Math.round(radii[0] * 14)) : (options.lane ?? 0) + j / sides, run),
        )
      }
      if (previous.length) for (let j = 0; j < sides; j++) this.quad(previous[j], previous[j + 1], ring[j + 1], ring[j])
      previous = ring
    })
    if (options.cap) {
      const tip = path[path.length - 1]
      const n = tip.clone().sub(path[path.length - 2]).normalize()
      const c = this.vertex(tip, n, tone(path.length - 1, 0), options.weight ? options.weight(path.length - 1) : 0, options.phase ?? 0, options.bark ? -1 : (options.lane ?? 0) + 0.5, run)
      for (let j = 0; j < sides; j++) this.index.push(previous[j], previous[j + 1], c)
    }
  }

  outward(base: number, start: number) {
    const spot = (i: number) => v3().fromArray(this.position, i * 3)
    const middle = v3()
    for (let i = base; i < this.count; i++) middle.add(spot(i))
    middle.divideScalar(this.count - base)
    let volume = 0
    for (let i = start; i < this.index.length; i += 3) {
      const [a, b, c] = [0, 1, 2].map((k) => spot(this.index[i + k]).sub(middle))
      volume += a.dot(b.cross(c))
    }
    if (volume > 0) return
    for (let i = start; i < this.index.length; i += 3) [this.index[i + 1], this.index[i + 2]] = [this.index[i + 2], this.index[i + 1]]
    for (let i = base * 3; i < this.normal.length; i++) this.normal[i] *= -1
  }

  smooth(): this {
    const n = new Float32Array(this.position.length)
    const p = this.position
    for (let i = 0; i < this.index.length; i += 3) {
      const [a, b, c] = [this.index[i] * 3, this.index[i + 1] * 3, this.index[i + 2] * 3]
      const e = [p[b] - p[a], p[b + 1] - p[a + 1], p[b + 2] - p[a + 2]]
      const f = [p[c] - p[a], p[c + 1] - p[a + 1], p[c + 2] - p[a + 2]]
      const m = [e[1] * f[2] - e[2] * f[1], e[2] * f[0] - e[0] * f[2], e[0] * f[1] - e[1] * f[0]]
      for (const k of [a, b, c]) for (let q = 0; q < 3; q++) n[k + q] += m[q]
    }
    for (let i = 0; i < n.length; i += 3) {
      const hint = n[i] * this.normal[i] + n[i + 1] * this.normal[i + 1] + n[i + 2] * this.normal[i + 2]
      const l = (Math.hypot(n[i], n[i + 1], n[i + 2]) || 1) * (hint < 0 ? -1 : 1)
      this.normal[i] = n[i] / l
      this.normal[i + 1] = n[i + 1] / l
      this.normal[i + 2] = n[i + 2] / l
    }
    this.pinned.forEach((normal, i) => normal.toArray(this.normal, i * 3))
    return this
  }
}

export interface Chisel {
  at: Vector3
  size: Vector3
  planes: { n: Vector3; h: number }[]
}

export function chisel(at: Vector3, size: Vector3, r: Rng, faces = 15): Chisel {
  const planes = []
  const turn = r() * TAU
  for (let i = 0; i < faces; i++) {
    const y = 1 - (2 * (i + 0.5)) / faces
    const a = i * 2.39996 + turn + (r() - 0.5) * 0.9
    planes.push({ n: v3(Math.sqrt(1 - y * y) * Math.cos(a), y + (r() - 0.5) * 0.35, Math.sqrt(1 - y * y) * Math.sin(a)).normalize(), h: 0.74 + 0.26 * r() })
  }
  return { at, size, planes }
}

export function gauge(c: Chisel, x: number, y: number, z: number): number {
  let sum = 0
  for (const { n, h } of c.planes) {
    const t = (n.x * x + n.y * y + n.z * z) / h
    if (t > 0) {
      const t2 = t * t
      const t4 = t2 * t2
      const t8 = t4 * t4
      sum += t8 * t8 * t4 * t2
    }
  }
  return sum ** (1 / 22)
}

const granite: Rgb[] = ['7b7f86', '8a877e', '6f757d', '908d88'].map(hex)

export function stoneTone(p: Vector3, seed: number): Rgb {
  const a = 0.5 + perlin(p.x * 0.9 + seed, p.z * 0.9 + p.y * 1.3, 256, 4)
  const b = 0.5 + perlin(p.x * 3.1 + seed, p.y * 3.3 + p.z * 2.7, 256, 9)
  return dye(blend(granite[seed % 4], granite[(seed + 1) % 4], clamp(a)), 0.74 + 0.46 * b)
}

const CHIP = 0.46
export function facet(x: number, y: number, z: number): number {
  const ix = Math.floor(x / CHIP)
  const iy = Math.floor(y / CHIP)
  const iz = Math.floor(z / CHIP)
  let best = 1e9
  let out = 0
  for (let k = -1; k <= 1; k++)
    for (let j = -1; j <= 1; j++)
      for (let i = -1; i <= 1; i++) {
        const h = hash2(hash2(ix + i, iy + j, 5), iz + k, 9)
        const dx = x / CHIP - (ix + i + (h & 255) / 255)
        const dy = y / CHIP - (iy + j + ((h >> 8) & 255) / 255)
        const dz = z / CHIP - (iz + k + ((h >> 16) & 255) / 255)
        const d = dx * dx + dy * dy * 1.5 + dz * dz
        if (d < best) {
          best = d
          const t = ((h >>> 24) / 255) * 6.283
          out = dx * Math.cos(t) * 0.5 + dz * Math.sin(t) * 0.5 + dy * (((h >> 4) & 255) / 255 - 0.5) + (((h >> 12) & 255) / 255 - 0.5) * 0.5
        }
      }
  return out
}

export function rock(r: Rng, detail: number, seed: number): Mesh {
  const m = new Mesh()
  const c = chisel(v3(), v3(1, 1, 1), r, 11 + Math.floor(r() * 5))
  const squash = v3(0.85 + 0.3 * r(), 0.58 + 0.22 * r(), 0.85 + 0.3 * r())
  const rows = detail
  const cols = detail * 2
  for (let j = 0; j <= rows; j++)
    for (let i = 0; i <= cols; i++) {
      const b = (j / rows) * Math.PI
      const a = (i / cols) * TAU
      const d = v3(Math.sin(b) * Math.cos(a), Math.cos(b), Math.sin(b) * Math.sin(a))
      const radius = (1 / gauge(c, d.x, d.y, d.z)) * (1 + 0.12 * facet(d.x * 0.9 + seed, d.y * 0.9, d.z * 0.9) + 0.03 * perlin(d.x * 3 + seed, d.y * 3 + d.z * 2.3, 256, 3) + 0.022 * perlin(d.x * 9 + seed, d.y * 9 + d.z * 7, 256, 5))
      const p = d.clone().multiplyScalar(radius).multiply(squash)
      m.vertex(p, d, dye(stoneTone(p, seed), 0.62 + 0.4 * clamp(p.y + 0.6)))
    }
  for (let j = 0; j < rows; j++)
    for (let i = 0; i < cols; i++) {
      const k = j * (cols + 1) + i
      m.quad(k, k + 1, k + cols + 2, k + cols + 1)
    }
  m.smooth()
  for (let j = 0; j <= rows; j++)
    for (let q = 0; q < 3; q++) {
      const a = (j * (cols + 1)) * 3 + q
      const b = a + cols * 3
      m.normal[a] = m.normal[b] = (m.normal[a] + m.normal[b]) / 2
    }
  return m
}

const BLOCK = 4
const STEEP = 2.5

export function surfaceNet(lo: Vector3, hi: Vector3, cell: number, field: (x: number, y: number, z: number) => number): { vertices: Vector3[]; faces: number[] } {
  const nx = Math.ceil((hi.x - lo.x) / cell) + 1
  const ny = Math.ceil((hi.y - lo.y) / cell) + 1
  const nz = Math.ceil((hi.z - lo.z) / cell) + 1
  const f = new Float32Array(nx * ny * nz)
  const at = (i: number, j: number, k: number) => (k * ny + j) * nx + i
  const half = (BLOCK - 1) / 2
  for (let c = 0; c < nz; c += BLOCK)
    for (let b = 0; b < ny; b += BLOCK)
      for (let a = 0; a < nx; a += BLOCK) {
        const middle = field(lo.x + (a + half) * cell, lo.y + (b + half) * cell, lo.z + (c + half) * cell)
        const far = Math.abs(middle) > (half + 1) * cell * Math.sqrt(3) * STEEP
        for (let k = c; k < Math.min(nz, c + BLOCK); k++)
          for (let j = b; j < Math.min(ny, b + BLOCK); j++)
            for (let i = a; i < Math.min(nx, a + BLOCK); i++) f[at(i, j, k)] = far ? middle : field(lo.x + i * cell, lo.y + j * cell, lo.z + k * cell)
      }
  const id = new Int32Array(nx * ny * nz).fill(-1)
  const vertices: Vector3[] = []
  const faces: number[] = []
  for (let k = 0; k < nz - 1; k++)
    for (let j = 0; j < ny - 1; j++)
      for (let i = 0; i < nx - 1; i++) {
        const o = at(i, j, k)
        const up = o + nx
        const back = o + nx * ny
        const below = f[o] < 0
        if (f[o + 1] < 0 === below && f[up] < 0 === below && f[up + 1] < 0 === below && f[back] < 0 === below && f[back + 1] < 0 === below && f[back + nx] < 0 === below && f[back + nx + 1] < 0 === below) continue
        let hits = 0
        const sum = v3()
        for (let e = 0; e < 12; e++) {
          const axis = e >> 2
          const p = [e & 1, (e >> 1) & 1]
          const a = axis === 0 ? [0, p[0], p[1]] : axis === 1 ? [p[0], 0, p[1]] : [p[0], p[1], 0]
          const b = [...a]
          b[axis] = 1
          const fa = f[at(i + a[0], j + a[1], k + a[2])]
          const fb = f[at(i + b[0], j + b[1], k + b[2])]
          if (fa < 0 === fb < 0) continue
          const t = fa / (fa - fb)
          sum.x += a[0] + (b[0] - a[0]) * t
          sum.y += a[1] + (b[1] - a[1]) * t
          sum.z += a[2] + (b[2] - a[2]) * t
          hits++
        }
        id[at(i, j, k)] = vertices.length
        vertices.push(v3(lo.x + (i + sum.x / hits) * cell, lo.y + (j + sum.y / hits) * cell, lo.z + (k + sum.z / hits) * cell))
      }
  for (let k = 1; k < nz - 1; k++)
    for (let j = 1; j < ny - 1; j++)
      for (let i = 1; i < nx - 1; i++) {
        const inside = f[at(i, j, k)] < 0
        const emit = (a: number, b: number, c: number, d: number) => (inside ? faces.push(a, b, c, a, c, d) : faces.push(a, c, b, a, d, c))
        if (inside !== f[at(i + 1, j, k)] < 0) emit(id[at(i, j - 1, k - 1)], id[at(i, j, k - 1)], id[at(i, j, k)], id[at(i, j - 1, k)])
        if (inside !== f[at(i, j + 1, k)] < 0) emit(id[at(i - 1, j, k - 1)], id[at(i - 1, j, k)], id[at(i, j, k)], id[at(i, j, k - 1)])
        if (inside !== f[at(i, j, k + 1)] < 0) emit(id[at(i - 1, j - 1, k)], id[at(i, j - 1, k)], id[at(i, j, k)], id[at(i - 1, j, k)])
      }
  return { vertices, faces }
}
