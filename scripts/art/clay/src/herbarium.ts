import { readFileSync } from 'node:fs'
import { Mesh, type Rgb, v3 } from './mesh'
import { clamp } from './random'

interface Entry {
  name: string
  n: number
  t: number
  lo: number[]
  span: number[]
  pos: number
  nor: number
  col: number
  pha: number
  idx: number
}

const bytes = readFileSync('assets/herbarium.bin')
const entries: Entry[] = JSON.parse(readFileSync('assets/herbarium.json', 'utf8'))

export interface Press {
  tone: Rgb
  weigh?: [span: number, power: number]
}

export function pressed(name: string, { tone, weigh }: Press): Mesh {
  const entry = entries.find((e) => e.name === name)
  if (!entry) throw new Error(`Missing plant ${name}`)
  const m = new Mesh()
  for (let i = 0; i < entry.n; i++) {
    const spot = [0, 1, 2].map((k) => entry.lo[k] + (bytes.readUInt16LE(entry.pos + i * 8 + k * 2) / 65535) * entry.span[k])
    const lean = [0, 1, 2].map((k) => bytes.readInt8(entry.nor + i * 4 + k) / 127)
    const hue = [0, 1, 2].map((k) => 4 * (bytes[entry.col + i * 4 + k] / 255) ** 2.2 * tone[k]) as Rgb
    const weight = weigh ? clamp(spot[1] / weigh[0]) ** weigh[1] : bytes[entry.col + i * 4 + 3] / 255
    m.vertex(v3(...spot), v3(...lean), hue, weight, bytes[entry.pha + i] / 255)
  }
  for (let i = 0; i < entry.t * 3; i++) m.index.push(bytes.readUInt16LE(entry.idx + i * 2))
  return m
}

export function sparse(index: number[]): number[] {
  const out: number[] = []
  for (let i = 0; i + 12 <= index.length; ) {
    const hub = index[i] + 4
    const leaf = [0, 3, 6, 9].every((k) => index.slice(i + k, i + k + 3).includes(hub))
    if (leaf) {
      out.push(hub - 4, hub - 3, hub - 2, hub - 4, hub - 2, hub - 1)
      i += 12
    } else i += 3
  }
  return out
}
