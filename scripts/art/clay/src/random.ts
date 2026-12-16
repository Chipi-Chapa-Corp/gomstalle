export type Rng = () => number

export function seeded(seed: number): Rng {
  let a = seed >>> 0
  return () => {
    a = (a + 0x6d2b79f5) >>> 0
    let t = a
    t = Math.imul(t ^ (t >>> 15), t | 1)
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61)
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296
  }
}

export const hash2 = (x: number, y: number, salt: number) =>
  (Math.imul(x, 374761393) ^ Math.imul(y, 668265263) ^ Math.imul(salt, 1274126177)) >>> 0

export const clamp = (x: number, a = 0, b = 1) => Math.min(b, Math.max(a, x))
export const mix = (a: number, b: number, t: number) => a + (b - a) * t
export const smooth = (a: number, b: number, x: number) => {
  const t = clamp((x - a) / (b - a))
  return t * t * (3 - 2 * t)
}

const GRADS = 256
const gx = new Float32Array(GRADS)
const gy = new Float32Array(GRADS)
const perm = new Uint8Array(512)
{
  const r = seeded(9176)
  for (let i = 0; i < GRADS; i++) {
    const a = r() * Math.PI * 2
    gx[i] = Math.cos(a)
    gy[i] = Math.sin(a)
    perm[i] = i
  }
  for (let i = 255; i > 0; i--) {
    const j = Math.floor(r() * (i + 1))
    const t = perm[i]
    perm[i] = perm[j]
    perm[j] = t
  }
  for (let i = 0; i < 256; i++) perm[256 + i] = perm[i]
}

export function perlin(x: number, y: number, wrap = 256, salt = 0): number {
  const xi = Math.floor(x)
  const yi = Math.floor(y)
  const fx = x - xi
  const fy = y - yi
  let x0 = xi & 255
  let x1 = (xi + 1) & 255
  let y0 = yi & 255
  let y1 = (yi + 1) & 255
  if (wrap !== 256) {
    x0 = xi - wrap * Math.floor(xi / wrap)
    y0 = yi - wrap * Math.floor(yi / wrap)
    x1 = x0 + 1 === wrap ? 0 : x0 + 1
    y1 = y0 + 1 === wrap ? 0 : y0 + 1
  }
  const left = perm[(x0 + salt) & 255]
  const right = perm[(x1 + salt) & 255]
  const a = perm[(left + y0) & 255]
  const b = perm[(right + y0) & 255]
  const c = perm[(left + y1) & 255]
  const d = perm[(right + y1) & 255]
  const u = fx * fx * fx * (fx * (fx * 6 - 15) + 10)
  const v = fy * fy * fy * (fy * (fy * 6 - 15) + 10)
  const low = gx[a] * fx + gy[a] * fy
  const high = gx[c] * fx + gy[c] * (fy - 1)
  const near = low + (gx[b] * (fx - 1) + gy[b] * fy - low) * u
  return 1.5 * (near + (high + (gx[d] * (fx - 1) + gy[d] * (fy - 1) - high) * u - near) * v)
}

export function fbm(x: number, y: number, octaves: number, wrap = 256, salt = 0): number {
  let sum = 0
  let amp = 0.5
  let f = 1
  for (let i = 0; i < octaves; i++) {
    sum += amp * perlin(x * f, y * f, Math.min(256, wrap * f), salt + i * 17)
    amp *= 0.5
    f *= 2
  }
  return sum
}
