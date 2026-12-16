import { clamp } from './random'

export type Field = (x: number, y: number, z: number) => number
export type Triple = readonly [number, number, number]

export const ball = ([a, b, c]: Triple, r: number): Field => (x, y, z) => Math.hypot(x - a, y - b, z - c) - r

export const egg = ([a, b, c]: Triple, [p, q, s]: Triple): Field => (x, y, z) => {
  const dx = x - a
  const dy = y - b
  const dz = z - c
  const k = Math.hypot(dx / p, dy / q, dz / s)
  const g = Math.hypot(dx / (p * p), dy / (q * q), dz / (s * s))
  return g < 1e-9 ? -Math.min(p, q, s) : (k * (k - 1)) / g
}

export const limb = ([ax, ay, az]: Triple, [bx, by, bz]: Triple, r: number, s = r): Field => {
  const ex = bx - ax
  const ey = by - ay
  const ez = bz - az
  const l = ex * ex + ey * ey + ez * ez
  return (x, y, z) => {
    const t = clamp(((x - ax) * ex + (y - ay) * ey + (z - az) * ez) / l)
    return Math.hypot(x - ax - ex * t, y - ay - ey * t, z - az - ez * t) - r - (s - r) * t
  }
}

export const slab = ([a, b, c]: Triple, [p, q, s]: Triple, round: number): Field => (x, y, z) => {
  const dx = Math.abs(x - a) - p + round
  const dy = Math.abs(y - b) - q + round
  const dz = Math.abs(z - c) - s + round
  return Math.hypot(Math.max(dx, 0), Math.max(dy, 0), Math.max(dz, 0)) + Math.min(Math.max(dx, dy, dz), 0) - round
}

export const hoop = ([a, b, c]: Triple, rx: number, rz: number, wide: number, tall: number): Field => (x, y, z) => {
  const dx = x - a
  const dz = z - c
  const k = Math.hypot(dx / rx, dz / rz)
  const d = (k - 1) * Math.min(rx, rz)
  return (Math.hypot(d / wide, (y - b) / tall) - 1) * Math.min(wide, tall)
}

export const melt = (k: number, ...parts: Field[]): Field => (x, y, z) => {
  let d = parts[0](x, y, z)
  for (let i = 1; i < parts.length; i++) {
    const e = parts[i](x, y, z)
    const h = Math.max(k - Math.abs(d - e), 0) / k
    d = Math.min(d, e) - h * h * k * 0.25
  }
  return d
}

export const carve = (k: number, from: Field, ...tools: Field[]): Field => (x, y, z) => {
  let d = from(x, y, z)
  for (const tool of tools) {
    const e = -tool(x, y, z)
    const h = Math.max(k - Math.abs(d - e), 0) / k
    d = Math.max(d, e) + h * h * k * 0.25
  }
  return d
}

export const twin = (f: Field): Field => (x, y, z) => f(x, y, Math.abs(z))
export const press = (f: Field, dent: Field): Field => (x, y, z) => f(x, y, z) + dent(x, y, z)
