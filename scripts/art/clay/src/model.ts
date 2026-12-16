import { mkdirSync, writeFileSync } from 'node:fs'
import { Vector3 } from 'three'
import { Mesh, surfaceNet, v3, type Rgb } from './mesh'
import type { Field, Triple } from './field'
import type { Strand } from './strand'
import { thin } from './thin'

export enum Kind {
  Wool,
  Leather,
  Hair,
  Skin,
  Metal,
  Wood,
  Glow,
  Face,
  Knit,
  Felt,
  Fur,
  Isle,
  Eye,
}

export type Hold = [bone: number, weight: number][]
export type Grip = (p: Vector3) => Hold
export const wrapped = (x: number, z: number, radius: number) => (p: Vector3): [number, number] => [Math.atan2(p.z - z, p.x - x) * radius, p.y * 100]
export const only = (bone: number): Grip => () => [[bone, 1]]

export interface Lump {
  lo: Triple
  hi: Triple
  cell: number
  field: Field
  tone: (p: Vector3, n: Vector3) => Rgb
  kind: Kind
  hold: Grip
  chart?: (p: Vector3) => [number, number]
}

const hollow = new Set([Kind.Glow, Kind.Hair, Kind.Fur, Kind.Eye])

export class Model {
  readonly position: number[] = []
  readonly normal: number[] = []
  readonly color: number[] = []
  readonly kind: number[] = []
  readonly hold: Hold[] = []
  readonly uv: number[] = []
  readonly index: number[] = []
  readonly strands: Strand[] = []

  get count() {
    return this.kind.length
  }

  private vertex(p: Vector3, n: Vector3, c: Rgb, kind: Kind, hold: Hold, u: number, v: number) {
    this.position.push(p.x, p.y, p.z)
    this.normal.push(n.x, n.y, n.z)
    this.color.push(...c)
    this.kind.push(kind)
    this.hold.push(hold)
    this.uv.push(u, v)
  }

  lump({ lo, hi, cell, field, tone, kind, hold, chart = () => [0, 0] }: Lump) {
    const { vertices, faces } = surfaceNet(v3(...lo), v3(...hi), cell, field)
    const base = this.count
    const e = cell * 0.5
    for (const p of vertices) {
      const n = v3(field(p.x + e, p.y, p.z) - field(p.x - e, p.y, p.z), field(p.x, p.y + e, p.z) - field(p.x, p.y - e, p.z), field(p.x, p.y, p.z + e) - field(p.x, p.y, p.z - e)).normalize()
      this.vertex(p, n, tone(p, n), kind, hold(p), ...chart(p))
    }
    for (const i of faces) this.index.push(base + i)
  }

  mesh(m: Mesh, kind: Kind, hold: Grip, seams: [number, number][] = [], layer = 0) {
    m.smooth()
    for (const [a, b] of seams) for (let q = 0; q < 3; q++) m.normal[a * 3 + q] = m.normal[b * 3 + q] = (m.normal[a * 3 + q] + m.normal[b * 3 + q]) / 2
    const base = this.count
    for (let i = 0; i < m.count; i++) {
      const p = v3(m.position[i * 3], m.position[i * 3 + 1], m.position[i * 3 + 2])
      this.vertex(p, v3(m.normal[i * 3], m.normal[i * 3 + 1], m.normal[i * 3 + 2]), [m.color[i * 4], m.color[i * 4 + 1], m.color[i * 4 + 2]], kind + layer * 0.9, hold(p), m.uv[i * 2], m.uv[i * 2 + 1])
    }
    for (const i of m.index) this.index.push(base + i)
  }

  add(other: Model) {
    const base = this.count
    for (const key of ['position', 'normal', 'color', 'uv', 'kind'] as const) for (const value of other[key]) this[key].push(value)
    for (const hold of other.hold) this.hold.push(hold)
    for (const i of other.index) this.index.push(base + i)
    return base
  }

  shade(cell: number, spread: (p: Vector3, hold: Hold) => void): Float32Array {
    const reach = 26
    const p = this.position.slice()
    const normals = this.normal.slice()
    const at3 = v3()
    const tip = v3()
    for (let i = 0; i < this.count; i++) {
      at3.fromArray(p, i * 3)
      tip.fromArray(normals, i * 3).add(at3)
      spread(at3, this.hold[i])
      spread(tip, this.hold[i])
      tip.sub(at3).normalize().toArray(normals, i * 3)
      at3.toArray(p, i * 3)
    }
    const lo = v3(1e9, 1e9, 1e9)
    const hi = v3(-1e9, -1e9, -1e9)
    for (let i = 0; i < p.length; i += 3) {
      lo.min(v3(p[i], p[i + 1], p[i + 2]))
      hi.max(v3(p[i], p[i + 1], p[i + 2]))
    }
    lo.subScalar(cell * 3)
    const nx = Math.ceil((hi.x - lo.x) / cell) + 4
    const ny = Math.ceil((hi.y - lo.y) / cell) + 4
    const nz = Math.ceil((hi.z - lo.z) / cell) + 4
    const solid = new Uint8Array(nx * ny * nz)
    const at = (x: number, y: number, z: number) => {
      const i = Math.floor((x - lo.x) / cell)
      const j = Math.floor((y - lo.y) / cell)
      const k = Math.floor((z - lo.z) / cell)
      return i < 0 || j < 0 || k < 0 || i >= nx || j >= ny || k >= nz ? -1 : (k * ny + j) * nx + i
    }
    for (let i = 0; i < this.index.length; i += 3) {
      const [a, b, c] = [this.index[i] * 3, this.index[i + 1] * 3, this.index[i + 2] * 3]
      if (hollow.has(Math.floor(this.kind[this.index[i]]))) continue
      const span = Math.max(Math.hypot(p[b] - p[a], p[b + 1] - p[a + 1], p[b + 2] - p[a + 2]), Math.hypot(p[c] - p[a], p[c + 1] - p[a + 1], p[c + 2] - p[a + 2]))
      const n = Math.ceil(span / (cell * 0.7))
      for (let u = 0; u <= n; u++)
        for (let v = 0; u + v <= n; v++) {
          const s = u / n
          const t = v / n
          solid[at(p[a] + (p[b] - p[a]) * s + (p[c] - p[a]) * t, p[a + 1] + (p[b + 1] - p[a + 1]) * s + (p[c + 1] - p[a + 1]) * t, p[a + 2] + (p[b + 2] - p[a + 2]) * s + (p[c + 2] - p[a + 2]) * t)] = 1
        }
    }
    const rays = Array.from({ length: 72 }, (_, i) => {
      const y = 1 - (2 * (i + 0.5)) / 72
      const a = i * 2.39996
      return v3(Math.sqrt(1 - y * y) * Math.cos(a), y, Math.sqrt(1 - y * y) * Math.sin(a))
    })
    const out = new Float32Array(this.count)
    for (let i = 0; i < this.count; i++) {
      const n = v3().fromArray(normals, i * 3)
      let open = 0
      let total = 0
      for (const d of rays) {
        const w = d.dot(n)
        if (w < 0.12) continue
        total += w
        let free = 1
        for (let s = 2; s < reach; s++) {
          const r = s * cell * 0.9
          const k = at(p[i * 3] + n.x * cell * 1.6 + d.x * r, p[i * 3 + 1] + n.y * cell * 1.6 + d.y * r, p[i * 3 + 2] + n.z * cell * 1.6 + d.z * r)
          if (k < 0) break
          if (solid[k]) {
            free = (s / reach) ** 1.5 * 0.8
            break
          }
        }
        open += w * free
      }
      out[i] = open / total
    }
    return out
  }

  save(name: string, unit: number, open: Float32Array, { center = v3(), finest = 0.03, least = 900, moods = [] as Model[] } = {}) {
    const n = this.count
    const p = this.position
    const index = new Uint32Array(this.index.length)
    let faces = 0
    const [a, b, c, e, f, g] = [v3(), v3(), v3(), v3(), v3(), v3()]
    for (let i = 0; i < this.index.length; i += 3) {
      const [x, y, z] = [this.index[i], this.index[i + 1], this.index[i + 2]]
      a.fromArray(p, x * 3)
      b.fromArray(p, y * 3)
      c.fromArray(p, z * 3)
      e.copy(b).sub(a).cross(f.copy(c).sub(a))
      if (e.lengthSq() < 1e-18) continue
      g.fromArray(this.normal, x * 3).add(f.fromArray(this.normal, y * 3)).add(f.fromArray(this.normal, z * 3))
      index.set(e.dot(g) > 0 ? [x, y, z] : [x, z, y], faces)
      faces += 3
    }
    const position = new Float32Array(n * 3)
    const normal = new Float32Array(n * 3)
    const color = new Uint8Array(n * 4)
    const rest = new Float32Array(n * 4)
    const bones = new Int32Array(n * 4)
    const weights = new Float32Array(n * 4)
    for (let i = 0; i < n; i++) {
      const spot = [p[i * 3 + 2] - center.z, p[i * 3 + 1] - center.y, p[i * 3] - center.x].map((v) => v * unit)
      position.set(spot, i * 3)
      rest.set([...spot, this.kind[i]], i * 4)
      normal.set([this.normal[i * 3 + 2], this.normal[i * 3 + 1], this.normal[i * 3]], i * 3)
      for (let k = 0; k < 3; k++) color[i * 4 + k] = Math.round(Math.min(1, Math.max(0, this.color[i * 3 + k] / 2)) ** (1 / 2.2) * 255)
      color[i * 4 + 3] = Math.round(open[i] * 255)
      const hold = this.hold[i].filter(([, w]) => w > 0.002).sort(([, a], [, b]) => b - a).slice(0, 4)
      const total = hold.reduce((s, [, w]) => s + w, 0)
      hold.forEach(([bone, w], k) => {
        bones[i * 4 + k] = bone
        weights[i * 4 + k] = w / total
      })
    }
    const moved = moods.flatMap((mood, k) => {
      const [spots, lean] = [new Float32Array(n * 3), new Float32Array(n * 3)]
      for (let i = 0; i < n; i++) {
        spots.set([mood.position[i * 3 + 2] - center.z, mood.position[i * 3 + 1] - center.y, mood.position[i * 3] - center.x].map((v) => v * unit), i * 3)
        lean.set([mood.normal[i * 3 + 2], mood.normal[i * 3 + 1], mood.normal[i * 3]], i * 3)
      }
      return [[`shape${k}`, spots], [`lean${k}`, lean]] as [string, Float32Array][]
    })
    const { shape, count, levels } = thin({ position, normal, color, rest, uv: Float32Array.from(this.uv), bones, weights, ...Object.fromEntries(moved) }, index.slice(0, faces), finest, least)
    const chunks = { ...shape, ...Object.fromEntries(levels.map((level, i) => [`index${i}`, level.index])) }
    mkdirSync('out', { recursive: true })
    const at: Record<string, [number, number]> = {}
    let size = 0
    const parts: Buffer[] = []
    for (const [key, data] of Object.entries(chunks)) {
      const bytes = Buffer.from(data.buffer, data.byteOffset, data.byteLength)
      at[key] = [size, bytes.length]
      size += bytes.length
      parts.push(bytes)
    }
    writeFileSync(`out/${name}.bin`, Buffer.concat(parts))
    writeFileSync(`out/${name}.json`, JSON.stringify({ count, at, shapes: moods.length, errors: levels.map((level) => level.error) }))
    console.log(`${name}: ${n} -> ${count} vertices, ${faces / 3} -> ${levels.map((level) => `${level.index.length / 3}@${level.error.toFixed(2)}`).join(' ')}`)
  }
}
