import { Vector3 } from 'three'
import { Mesh, TAU, v3, type Rgb } from './mesh'
import { clamp } from './random'

export function spline(points: Vector3[], steps: number): Vector3[] {
  return Array.from({ length: steps + 1 }, (_, i) => {
    const s = (i / steps) * (points.length - 1)
    const k = Math.min(points.length - 2, Math.floor(s))
    const t = s - k
    const q = (j: number) => points[clamp(j, 0, points.length - 1)]
    const [a, b, c, d] = [q(k - 1), q(k), q(k + 1), q(k + 2)]
    return b.clone().multiplyScalar(2).addScaledVector(c.clone().sub(a), t).addScaledVector(a.clone().multiplyScalar(2).addScaledVector(b, -5).addScaledVector(c, 4).sub(d), t * t).addScaledVector(b.clone().multiplyScalar(3).sub(a).addScaledVector(c, -3).add(d), t * t * t).multiplyScalar(0.5)
  })
}

export function strand(m: Mesh, path: Vector3[], thick: number, sides: number, tone: (t: number) => Rgb, belly = 0.35) {
  const n = path.length - 1
  m.tube(path, path.map((_, i) => thick * Math.max(0.06, Math.sin(Math.PI * clamp(belly + (1 - belly) * (i / n)) ** 1.1) ** 0.8)), sides, (i) => tone(i / n), { cap: true, lane: (m.count * 7) % 61 })
}

export function lattice(m: Mesh, rows: number, cols: number, at: (u: number, v: number) => Vector3, tone: (u: number, v: number) => Rgb, closed: boolean, loops: [number, number] = [1, 1]): [number, number][] {
  const base = m.count
  const start = m.index.length
  const up = v3(0, 1, 0)
  for (let j = 0; j <= rows; j++)
    for (let i = 0; i <= cols; i++) {
      const u = i / cols
      const v = j / rows
      const p = at(u, v)
      const n = at(u + 1e-3, v).sub(p).cross(at(u, v + 1e-3).sub(p))
      m.vertex(p, n.lengthSq() > 1e-16 ? n.normalize() : up, tone(u, v), 0, 0, u * loops[0], v * loops[1])
    }
  for (let j = 0; j < rows; j++)
    for (let i = 0; i < cols; i++) {
      const k = base + j * (cols + 1) + i
      m.quad(k, k + 1, k + cols + 2, k + cols + 1)
    }
  m.outward(base, start)
  return closed ? Array.from({ length: rows + 1 }, (_, j) => [base + j * (cols + 1), base + j * (cols + 1) + cols]) : []
}

export function shell(m: Mesh, rows: number, cols: number, at: (u: number, v: number) => Vector3, thick: number, tone: (u: number, v: number, inner: boolean) => Rgb, closed: boolean, loops: [number, number] = [1, 1]): [number, number][] {
  const fold = 0.06
  const seams = lattice(
    m, rows * 2 + 4, cols,
    (u, w) => {
      const v = w < 0.5 - fold ? w / (0.5 - fold) : w > 0.5 + fold ? (1 - w) / (0.5 - fold) : 1
      const p = at(u, v)
      const n = at(u + 1e-3, v).sub(p).cross(at(u, v + (v > 0.998 ? -1e-3 : 1e-3)).sub(p)).multiplyScalar(v > 0.998 ? -1 : 1).normalize()
      const turn = clamp((w - 0.5 + fold) / (2 * fold)) * Math.PI
      const along = at(u, 1).sub(at(u, 0.98)).normalize()
      return p.addScaledVector(n, thick * 0.5 * Math.cos(turn)).addScaledVector(along, thick * 0.5 * Math.sin(turn))
    },
    (u, w) => tone(u, w < 0.5 - fold ? w / (0.5 - fold) : w > 0.5 + fold ? (1 - w) / (0.5 - fold) : 1, w > 0.5),
    closed, loops,
  )
  return seams
}

export const ring = (center: Vector3, x: Vector3, y: Vector3, steps: number, square = 2) =>
  Array.from({ length: steps + 1 }, (_, i) => {
    const a = (i / steps) * TAU
    const k = (Math.abs(Math.cos(a)) ** square + Math.abs(Math.sin(a)) ** square) ** (-1 / square)
    return center.clone().addScaledVector(x, k * Math.cos(a)).addScaledVector(y, k * Math.sin(a))
  })
