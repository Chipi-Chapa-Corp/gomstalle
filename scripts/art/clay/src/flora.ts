import { mkdirSync, writeFileSync } from 'node:fs'
import { MeshoptSimplifier } from 'meshoptimizer'
import { pressed, sparse, type Press } from './herbarium'
import { dye, Mesh, rock, v3 } from './mesh'
import { pack } from './pack'
import { clay, foliage, litter, moss, noise } from './paint'
import { crown, fir, leafCard, Tuft, tuft, tufts, type CrownSpec, type FirSpec } from './plants'
import { seeded } from './random'

await MeshoptSimplifier.ready

const PIXEL = 0.00105

interface Level {
  mesh: Mesh
  beyond: number
  index?: number[]
}

const order: Record<string, { skinned: boolean; path: string }> = {}

function press(name: string, levels: Level[], span = 0) {
  order[name] = { skinned: false, path: `res://scenes/dawn/flora/${name}.res` }
  const shapes = [...new Set(levels.map((level) => level.mesh))]
  const base = new Map<Mesh, number>()
  let count = 0
  for (const shape of shapes) {
    base.set(shape, count)
    count += shape.count
  }
  const color = new Uint8Array(count * 4)
  const rest = new Float32Array(count * 4)
  shapes.forEach((shape) => {
    const start = base.get(shape)!
    for (let i = 0; i < shape.count; i++) {
      for (let k = 0; k < 3; k++) color[(start + i) * 4 + k] = Math.round(Math.min(1, Math.max(0, shape.color[i * 4 + k] / 2)) ** (1 / 2.2) * 255)
      color[(start + i) * 4 + 3] = Math.round(shape.color[i * 4 + 3] * 255)
      rest.set(shape instanceof Tuft ? shape.blade.slice(i * 4, i * 4 + 4) : [shape.phase[i], span, 0, 0], (start + i) * 4)
    }
  })
  const faces = levels.map(({ mesh, index = mesh.index }) => {
    const out = new Uint32Array(index.length)
    for (let i = 0; i < index.length; i += 3) [out[i], out[i + 1], out[i + 2]] = [index[i], index[i + 2], index[i + 1]].map((v) => v + base.get(mesh)!)
    return out
  })
  const gather = (key: 'position' | 'normal' | 'uv') => Float32Array.from(shapes.flatMap((shape) => shape[key]))
  pack(name, { position: gather('position'), normal: gather('normal'), color, uv: gather('uv'), rest, ...Object.fromEntries(faces.map((index, i) => [`index${i}`, index])) }, { count, shapes: 0, errors: levels.map((level) => level.beyond * PIXEL) })
  console.log(`${name}: ${count} vertices, ${faces.map((index) => index.length / 3).join(' ')} faces`)
}

const grasses = ['sedge', 'fescue', 'fescue', 'sedge', 'fescue', 'sedge', 'fescue', 'stubble']

const coarser = (mesh: Mesh, share: number) => [...MeshoptSimplifier.simplifySloppy(Uint32Array.from(mesh.index), Float32Array.from(mesh.position), 3, null, Math.floor((mesh.index.length * share) / 3) * 3, 1)[0]]

type Grove<T> = Omit<T, 'seed' | 'steps' | 'sides' | 'sprays' | 'cards'>

const needled = (spec: Grove<FirSpec>) => (seed: number) =>
  [0, 1, 2].map((level) =>
    fir({
      ...spec,
      seed: seed * 71 + 5,
      tiers: [spec.tiers, Math.round(spec.tiers * 0.55), 7][level],
      around: [spec.around, spec.around * 0.8, 4][level],
      steps: [3, 2, 1][level],
      sprays: [5, 0, 0][level],
      sides: [12, 6, 4][level],
    }),
  )

const leafed = (spec: Grove<CrownSpec>) => (seed: number) =>
  [0, 1, 2].map((level) => crown({ ...spec, seed: seed * 37 + 11, clusters: [spec.clusters, Math.round(spec.clusters * 0.5), 26][level], size: spec.size * [1, 1.35, 2][level], cards: [2, 1, 1][level], sides: [10, 6, 3][level] }))

const trees: Record<string, (seed: number) => Mesh[]> = {
  fir: needled({ reach: 0.225, base: 0.09, trunk: 0.0135, tiers: 27, around: 8, droop: 0.34 }),
  spire: needled({ reach: 0.14, base: 0.07, trunk: 0.0115, tiers: 33, around: 7, droop: 0.5 }),
  giant: needled({ reach: 0.165, base: 0.36, trunk: 0.023, tiers: 27, around: 9, droop: 0.42 }),
  amber: leafed({ clusters: 120, size: 0.074, limbs: 9, trunk: 0.022, center: 0.64, radius: v3(0.36, 0.34, 0.36), bark: '4a3a32', tile: 2 }),
  rust: leafed({ clusters: 130, size: 0.07, limbs: 9, trunk: 0.02, center: 0.62, radius: v3(0.33, 0.36, 0.33), bark: '453430', tile: 3 }),
  birch: leafed({ clusters: 105, size: 0.062, limbs: 8, trunk: 0.013, center: 0.66, radius: v3(0.23, 0.33, 0.23), bark: 'b5aea2', tile: 3 }),
}

const leafy: Press = { tone: [1.1, 1, 1.2] }
const herbs: Record<string, { plant: string; count: number; press: Press; span: number; thin?: number }> = {
  fern: { plant: 'Wood fern', count: 3, press: { tone: [0.92, 0.95, 1.1], weigh: [0.9, 1.4] }, span: 0.4, thin: 9 },
  hazel: { plant: 'Hazel', count: 2, press: { tone: [0.95, 0.9, 1], weigh: [0.9, 1.6] }, span: 0.4 },
  flower: { plant: 'Starflowers', count: 2, press: { tone: [1.35, 1.3, 1.5], weigh: [0.4, 1.4] }, span: 0.1 },
  sorrel: { plant: 'Wood sorrel', count: 4, press: leafy, span: 0.16 },
  seedling: { plant: 'Seedling', count: 4, press: leafy, span: 0.16 },
  hawkweed: { plant: 'Hawkweed', count: 4, press: leafy, span: 0.16 },
  oats: { plant: 'Wild oats', count: 4, press: leafy, span: 0.16 },
  moss: { plant: 'Velvet moss', count: 4, press: { tone: [0.85, 0.9, 0.8] }, span: 0.03 },
  leaf: { plant: 'Oak leaf', count: 6, press: { tone: [2.3, 1.35, 0.8] }, span: 0.004 },
}

function bough(seed: number, cards: number, size: number): Mesh {
  const r = seeded(seed * 53 + 3)
  const m = new Mesh()
  for (let i = 0; i < cards; i++) {
    const y = 1 - (2 * (i + 0.5)) / cards
    const a = i * 2.39996 + r()
    const ring = Math.sqrt(1 - y * y)
    const out = v3(ring * Math.cos(a), y, ring * Math.sin(a))
    const deep = 0.35 + 0.85 * r()
    const tone = 0.3 + 0.7 * deep * (0.7 + 0.3 * y)
    leafCard(m, r, out.clone().multiply(v3(1, 0.6, 1)).multiplyScalar(deep), size * (0.65 + 0.85 * r() * (1.25 - 0.6 * deep)), out.clone().add(v3(0, 0.3, 0)).normalize(), 2, dye([1, 1, 1], tone), 0.5, r())
  }
  return m
}

const sheets = { foliage, clay, litter, moss, noise }

const jobs: Record<string, () => void> = {
  grass: () =>
    grasses.forEach((kind, i) =>
      press(`grass_${i}`, [
        { mesh: tuft(tufts[kind], i, 8, 1, 1), beyond: 0 },
        { mesh: tuft(tufts[kind], i, 4, 0.62, 1.45), beyond: 5 },
        { mesh: tuft(tufts[kind], i, 2, 0.34, 2.9), beyond: 15 },
      ]),
    ),
  herbs: () => {
    for (const [name, { plant, count, press: how, span, thin }] of Object.entries(herbs))
      for (let i = 0; i < count; i++) {
        const mesh = pressed(`${plant}/${i}`, how)
        const far = thin ? [{ mesh, beyond: thin, index: sparse(mesh.index) }] : [{ mesh, beyond: 4.5, index: coarser(mesh, 0.35) }, { mesh, beyond: 10, index: coarser(mesh, 0.12) }]
        press(`${name}_${i}`, [{ mesh, beyond: 0 }, ...far], span)
      }
  },
  stones: () => {
    for (let i = 0; i < 4; i++) press(`pebble_${i}`, [{ mesh: rock(seeded(404 + i), 7, i + 1), beyond: 0 }])
    for (let i = 0; i < 5; i++) press(`rock_${i}`, [26, 12].map((detail, level) => ({ mesh: rock(seeded(410 + i), detail, i + 10), beyond: 13 * level })))
  },
  trees: () =>
    Object.entries(trees).forEach(([name, grow], species) => {
      for (let v = 0; v < 2; v++) press(`${name}_${v}`, grow(v + species * 7 + 1).map((mesh, i) => ({ mesh, beyond: [0, 16, 42][i] })))
    }),
  boughs: () => {
    for (let i = 0; i < 3; i++) press(`bough_${i}`, [{ mesh: bough(i, 52, 0.31), beyond: 0 }, { mesh: bough(i, 24, 0.42), beyond: 24 }])
  },
  sheets: () => {
    mkdirSync('out', { recursive: true })
    for (const [name, paint] of Object.entries(sheets)) {
      const { size, data } = paint()
      writeFileSync(`out/${name}.rgba`, data)
      console.log(`${name}: ${size}`)
    }
  },
}

export async function bake(names: string[]) {
  for (const name of names.length ? names : Object.keys(jobs)) jobs[name]()
  writeFileSync('out/flora.json', JSON.stringify(order))
}
