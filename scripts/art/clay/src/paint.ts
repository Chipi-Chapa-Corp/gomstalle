import { createCanvas, type SKRSContext2D } from '@napi-rs/canvas'
import { clamp, fbm, mix, perlin, seeded, type Rng } from './random'
import { TAU } from './mesh'

const TILE = 1024

const css = (r: number, g: number, b: number, a = 1) => `rgba(${r | 0},${g | 0},${b | 0},${a})`

interface Twig {
  x: number
  y: number
  a: number
  l: number
  curve: number
  age: number
}

function bough(ctx: SKRSContext2D, r: Rng, pairs: number) {
  const mid = TILE / 2
  const twigs: Twig[] = []
  const along = (t: Twig, f: number) => {
    const a = t.a + t.curve * f * 0.5
    return [t.x + Math.cos(a) * t.l * f, t.y + Math.sin(a) * t.l * f, t.a + t.curve * f] as const
  }
  const spine: Twig = { x: TILE * 0.015, y: mid, a: 0, l: TILE * 0.93, curve: (r() - 0.5) * 0.12, age: 0 }
  twigs.push(spine)
  for (let i = 0; i < pairs * 2; i++) {
    const s = 0.05 + 0.9 * ((i + 0.6 * r()) / (pairs * 2))
    const [x, y, base] = along(spine, s)
    const side = i % 2 ? 1 : -1
    const l = TILE * 0.47 * (1 - s) ** 0.72 * Math.min(1, 0.5 + s * 2.6) * (0.62 + 0.5 * r())
    const twig: Twig = { x, y, a: base + side * (1.02 - 0.34 * s) * (0.85 + 0.3 * r()), l, curve: -side * (0.2 + 0.3 * r()), age: 1 }
    twigs.push(twig)
    const forks = Math.floor(l / 62)
    for (let k = 0; k < forks; k++) {
      const f = 0.22 + (0.66 * (k + 0.7 * r())) / forks
      const [fx, fy, fa] = along(twig, f)
      const hand = k % 2 ? 1 : -1
      twigs.push({ x: fx, y: fy, a: fa + hand * (0.62 + 0.25 * r()), l: l * (0.46 - 0.26 * f) * (0.7 + 0.6 * r()), curve: -hand * 0.3, age: 2 })
    }
  }
  const needles = (pass: number) => {
    for (const t of twigs) {
      const n = Math.max(6, Math.floor(t.l / (pass ? 2.7 : 4)))
      for (let i = 0; i < n; i++) {
        const f = (i + r()) / n
        if (t.age === 0 && f < 0.06) continue
        const [px, py, heading] = along(t, f)
        for (const side of [-1, 1]) {
          const a = heading + side * (0.95 - 0.5 * f + 0.35 * (r() - 0.5))
          const len = (pass ? 19 : 22) * (0.65 + 0.6 * r()) * (1 - 0.3 * f)
          const tip = t.age > 0 && f > 0.7 ? (f - 0.7) / 0.3 : 0
          const lit = pass ? 0.56 + 0.34 * f + 0.1 * t.age + 0.36 * (r() - 0.5) : 0.34
          ctx.strokeStyle = css(mix(64, 112, tip) * lit, mix(88, 134, tip) * lit, mix(78, 98, tip) * lit)
          ctx.lineWidth = pass ? 2.1 : 3.1
          ctx.beginPath()
          ctx.moveTo(px, py)
          ctx.lineTo(px + Math.cos(a) * len, py + Math.sin(a) * len)
          ctx.stroke()
        }
      }
    }
  }
  needles(0)
  for (const t of twigs) {
    ctx.strokeStyle = css(70, 50, 40)
    ctx.lineWidth = [9, 4, 2.4][t.age]
    ctx.beginPath()
    ctx.moveTo(t.x, t.y)
    for (let k = 1; k <= 8; k++) {
      const [x, y] = along(t, (k / 8) * 0.96)
      ctx.lineTo(x, y)
    }
    ctx.stroke()
  }
  needles(1)
}

function lobedLeaf(ctx: SKRSContext2D, x: number, y: number, a: number, size: number, tone: [number, number, number], lobes: number, r: Rng) {
  ctx.save()
  ctx.translate(x, y)
  ctx.rotate(a)
  ctx.scale(size, size * (0.82 + 0.3 * r()))
  const edge = (side: number) => {
    for (let i = 0; i <= 26; i++) {
      const s = side > 0 ? i / 26 : 1 - i / 26
      const body = Math.sin(Math.PI * s ** 0.8) ** 0.8 * (lobes ? 0.3 : 0.27)
      const lobe = lobes ? 0.62 + 0.46 * Math.cos(TAU * lobes * s + 2.4) : 1 + 0.05 * Math.cos(60 * s)
      ctx.lineTo(s, side * (body * lobe + 0.012))
    }
  }
  const g = ctx.createLinearGradient(0, -0.3, 0.6, 0.35)
  const k = 0.84 + 0.3 * r()
  g.addColorStop(0, css(tone[0] * 1.14 * k, tone[1] * 1.16 * k, tone[2] * 1.1 * k))
  g.addColorStop(0.52, css(tone[0] * k, tone[1] * k, tone[2] * k))
  g.addColorStop(1, css(tone[0] * 0.7 * k, tone[1] * 0.64 * k, tone[2] * 0.62 * k))
  ctx.fillStyle = g
  ctx.beginPath()
  edge(1)
  edge(-1)
  ctx.closePath()
  ctx.fill()
  ctx.strokeStyle = css(tone[0] * 0.62, tone[1] * 0.5, tone[2] * 0.45, 0.8)
  ctx.lineWidth = 0.016
  ctx.beginPath()
  ctx.moveTo(-0.12, 0)
  ctx.lineTo(0.95, 0)
  for (let i = 1; i < 5; i++)
    for (const side of [-1, 1]) {
      ctx.moveTo(i * 0.18, 0)
      ctx.lineTo(i * 0.18 + 0.15, side * 0.17)
    }
  ctx.stroke()
  ctx.restore()
}

function cluster(ctx: SKRSContext2D, r: Rng, lobes: number, count: number, size: number, palette: [number, number, number][]) {
  const c = TILE / 2
  for (let i = 0; i < 9; i++) {
    const a = (i / 9) * TAU + r()
    ctx.strokeStyle = css(62, 44, 38)
    ctx.lineWidth = 7
    ctx.beginPath()
    ctx.moveTo(c, c)
    ctx.lineTo(c + Math.cos(a) * 330, c + Math.sin(a) * 330)
    ctx.stroke()
  }
  for (let i = 0; i < count; i++) {
    const layer = i / count
    const a = r() * TAU
    const d = Math.sqrt(r()) * TILE * mix(0.37, 0.3, layer)
    const tone = palette[Math.floor(r() * palette.length)]
    const k = mix(0.34, 1.06, layer ** 0.8)
    const l = size * (0.7 + 0.55 * r())
    lobedLeaf(ctx, c + Math.cos(a) * d, c + Math.sin(a) * d, a + (r() - 0.5) * 1.9, l, [tone[0] * k, tone[1] * k, tone[2] * k], lobes, r)
  }
}

export interface Painting {
  size: number
  data: Uint8ClampedArray
}

export function foliage(): Painting {
  const canvas = createCanvas(TILE * 2, TILE * 2)
  const ctx = canvas.getContext('2d')
  ctx.lineCap = 'round'
  const tile = (x: number, y: number, draw: () => void) => {
    ctx.save()
    ctx.beginPath()
    ctx.rect(x * TILE, y * TILE, TILE, TILE)
    ctx.clip()
    ctx.translate(x * TILE, y * TILE)
    draw()
    ctx.restore()
  }
  tile(0, 0, () => bough(ctx, seeded(11), 15))
  tile(1, 0, () => bough(ctx, seeded(12), 11))
  tile(0, 1, () => cluster(ctx, seeded(13), 3.4, 74, 235, [[232, 148, 44], [214, 112, 32], [240, 176, 66], [196, 88, 30], [226, 134, 34]]))
  tile(1, 1, () => cluster(ctx, seeded(14), 0, 240, 112, [[214, 206, 190], [232, 222, 200], [190, 180, 168], [222, 200, 176]]))
  const image = ctx.getImageData(0, 0, canvas.width, canvas.height)
  const mean = [0, 1, 2, 3].map((t) => {
    let [a, b, c, n] = [0, 0, 0, 0]
    for (let y = 0; y < TILE; y += 8)
      for (let x = 0; x < TILE; x += 8) {
        const i = ((y + (t >> 1) * TILE) * canvas.width + x + (t & 1) * TILE) * 4
        if (image.data[i + 3] > 200) {
          a += image.data[i]
          b += image.data[i + 1]
          c += image.data[i + 2]
          n++
        }
      }
    return [a / n, b / n, c / n]
  })
  const w = canvas.width
  for (let y = 0; y < w; y++)
    for (let x = 0; x < w; x++) {
      const i = (y * w + x) * 4
      const alpha = image.data[i + 3] / 255
      const m = mean[(y < TILE ? 0 : 2) + (x < TILE ? 0 : 1)]
      for (let c = 0; c < 3; c++) image.data[i + c] = mix(m[c] * 0.8, image.data[i + c], alpha > 0.05 ? 1 : 0)
    }
  return { size: w, data: image.data }
}

function tiled(size: number, paint: (ctx: SKRSContext2D, wrap: (x: number, y: number, reach: number, draw: (x: number, y: number) => void) => void) => void, base: (u: number, v: number) => [number, number, number, number], relief: (lum: number, base: number) => number): Painting {
  const canvas = createCanvas(size, size)
  const ctx = canvas.getContext('2d')
  ctx.lineCap = 'round'
  const image = ctx.createImageData(size, size)
  const ground = new Float32Array(size * size)
  for (let y = 0; y < size; y++)
    for (let x = 0; x < size; x++) {
      const i = y * size + x
      const c = base(x / size, y / size)
      for (let k = 0; k < 3; k++) image.data[i * 4 + k] = c[k]
      image.data[i * 4 + 3] = 255
      ground[i] = c[3]
    }
  ctx.putImageData(image, 0, 0)
  paint(ctx, (x, y, reach, draw) => {
    for (const ox of [-size, 0, size]) for (const oy of [-size, 0, size]) if (x + ox > -reach && x + ox < size + reach && y + oy > -reach && y + oy < size + reach) draw(x + ox, y + oy)
  })
  const out = ctx.getImageData(0, 0, size, size)
  for (let i = 0; i < size * size; i++) out.data[i * 4 + 3] = 255 * clamp(relief((out.data[i * 4] + out.data[i * 4 + 1] + out.data[i * 4 + 2]) / 765, ground[i]))
  return { size, data: out.data }
}

const pebble = (ctx: SKRSContext2D, x: number, y: number, r: number, tone: number[], turn: number) => {
  ctx.fillStyle = css(24, 17, 12, 0.5)
  ctx.beginPath()
  ctx.ellipse(x + r * 0.2, y + r * 0.28, r * 1.14, r * 0.92, turn, 0, TAU)
  ctx.fill()
  const g = ctx.createRadialGradient(x - r * 0.3, y - r * 0.4, r * 0.1, x, y, r * 1.1)
  g.addColorStop(0, css(tone[0] * 1.2, tone[1] * 1.2, tone[2] * 1.18))
  g.addColorStop(1, css(tone[0] * 0.66, tone[1] * 0.66, tone[2] * 0.7))
  ctx.fillStyle = g
  ctx.beginPath()
  ctx.ellipse(x, y, r, r * 0.8, turn, 0, TAU)
  ctx.fill()
}

export const clay = () =>
  tiled(
    1024,
    (ctx, wrap) => {
      const r = seeded(301)
      for (let i = 0; i < 9000; i++) {
        const k = 0.6 + 0.75 * r()
        const s = 1 + 3.6 * r() ** 3
        const turn = r() * 3
        wrap(r() * 1024, r() * 1024, 8, (x, y) => {
          ctx.fillStyle = css(112 * k, 84 * k, 62 * k, 0.75)
          ctx.beginPath()
          ctx.ellipse(x, y, s, s * 0.72, turn, 0, TAU)
          ctx.fill()
        })
      }
      for (let i = 0; i < 260; i++) {
        const size = 3 + 13 * r() ** 4
        const k = 0.8 + 0.4 * r()
        const turn = r() * 3
        wrap(r() * 1024, r() * 1024, 30, (x, y) => pebble(ctx, x, y, size, [128 * k, 116 * k, 104 * k], turn))
      }
      for (let i = 0; i < 420; i++) {
        const a = r() * TAU
        const l = 14 + 26 * r()
        const k = 0.5 + 0.7 * r()
        wrap(r() * 1024, r() * 1024, 50, (x, y) => {
          ctx.strokeStyle = css(132 * k, 82 * k, 44 * k, 0.85)
          ctx.lineWidth = 1.7
          ctx.beginPath()
          ctx.moveTo(x, y)
          ctx.lineTo(x + Math.cos(a) * l, y + Math.sin(a) * l)
          ctx.stroke()
        })
      }
    },
    (u, v) => {
      const a = fbm(u * 6, v * 6, 6, 6, 8)
      const b = fbm(u * 28, v * 28, 3, 28, 19)
      const k = 0.94 + 0.55 * a + 0.5 * b
      return [112 * k, 83 * k, 60 * k, 0.5 + a * 0.6 + b * 0.5]
    },
    (lum, base) => 0.42 * base + lum * 0.9,
  )

export const litter = () =>
  tiled(
    1024,
    (ctx, wrap) => {
      const r = seeded(77)
      const strokes = (n: number, pick: () => [number[], number, number], curve: number) => {
        for (let i = 0; i < n; i++) {
          const [c, l, w] = pick()
          const a = r() * TAU
          const k = 0.45 + 0.85 * (i / n) * (0.7 + 0.6 * r())
          wrap(r() * 1024, r() * 1024, 70, (x, y) => {
            ctx.strokeStyle = css(c[0] * k, c[1] * k, c[2] * k)
            ctx.lineWidth = w
            ctx.beginPath()
            ctx.moveTo(x, y)
            ctx.quadraticCurveTo(x + Math.cos(a + curve) * l * 0.5, y + Math.sin(a + curve) * l * 0.5, x + Math.cos(a) * l, y + Math.sin(a) * l)
            ctx.stroke()
          })
        }
      }
      strokes(5200, () => [r() < 0.6 ? [112, 76, 46] : [84, 66, 44], 22 + 26 * r(), 2.2], 0.3)
      for (let i = 0; i < 150; i++) {
        const tone = ([[138, 82, 38], [112, 64, 34], [150, 104, 48], [94, 70, 44]] as [number, number, number][])[Math.floor(r() * 4)]
        const a = r() * TAU
        const s = 34 + 40 * r()
        const k = 0.6 + 0.4 * r()
        wrap(r() * 1024, r() * 1024, 80, (x, y) => lobedLeaf(ctx, x, y, a, s, [tone[0] * k, tone[1] * k, tone[2] * k], 3.4, seeded(i)))
      }
      strokes(2600, () => [r() < 0.5 ? [142, 98, 58] : [98, 104, 58], 18 + 24 * r(), 1.8], 0.4)
    },
    (u, v) => {
      const a = fbm(u * 8, v * 8, 5, 8, 28)
      const k = 0.62 + 0.5 * a
      return [78 * k, 62 * k, 44 * k, 0.5 + a]
    },
    (lum, base) => lum * 1.25 + 0.12 * base,
  )

export const moss = () =>
  tiled(
    512,
    (ctx, wrap) => {
      const r = seeded(9)
      for (let i = 0; i < 15000; i++) {
        const u = r() * 512
        const v = r() * 512
        const lump = 0.5 + fbm(u / 64, v / 64, 3, 8, 63)
        const k = (0.34 + 0.9 * clamp(lump)) * (0.6 + 0.6 * (i / 15000)) * (0.8 + 0.4 * r())
        const a = r() * TAU
        const gold = r() < 0.14 ? 1.22 : 1
        wrap(u, v, 10, (x, y) => {
          ctx.strokeStyle = css(98 * k * gold, 116 * k * gold, 50 * k)
          ctx.lineWidth = 1.9
          ctx.beginPath()
          ctx.moveTo(x, y)
          ctx.lineTo(x + Math.cos(a) * 6, y + Math.sin(a) * 6)
          ctx.stroke()
        })
      }
    },
    (u, v) => {
      const k = 0.4 + 0.4 * perlin(u * 8, v * 8, 8, 63)
      return [58 * k, 72 * k, 32 * k, 0.5]
    },
    (lum) => lum * 1.9,
  )

const N = 256
export function noise(): Painting {
  const texels = new Uint8ClampedArray(N * N * 4)
  const r = seeded(51)
  const cells = Array.from({ length: 256 }, () => [r(), r()])
  for (let y = 0; y < N; y++)
    for (let x = 0; x < N; x++) {
      const i = (y * N + x) * 4
      const u = (x / N) * 4
      const v = (y / N) * 4
      texels[i] = 255 * clamp(0.5 + 0.95 * fbm(u, v, 5, 4, 3))
      texels[i + 1] = 255 * clamp(0.5 + 0.95 * fbm(u * 2, v * 2, 4, 8, 91))
      let best = 9
      const cx = (x / N) * 16
      const cy = (y / N) * 16
      for (let oy = -1; oy <= 1; oy++)
        for (let ox = -1; ox <= 1; ox++) {
          const ix = Math.floor(cx) + ox
          const iy = Math.floor(cy) + oy
          const c = cells[(((iy + 16) % 16) * 16 + ((ix + 16) % 16)) & 255]
          best = Math.min(best, Math.hypot(ix + c[0] - cx, iy + c[1] - cy))
        }
      texels[i + 2] = 255 * clamp(best)
      texels[i + 3] = 255 * r()
    }
  return { size: N, data: texels }
}
