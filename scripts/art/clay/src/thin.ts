import { MeshoptSimplifier } from 'meshoptimizer'

await MeshoptSimplifier.ready

const HUE = 0.4
const BEND = 0.01

export interface Skeletal {
  position: Float32Array
  normal: Float32Array
  color: Uint8Array
  rest: Float32Array
  uv: Float32Array
  bones: Int32Array
  weights: Float32Array
}

const widths: Record<keyof Skeletal, number> = { position: 3, normal: 3, color: 4, rest: 4, uv: 2, bones: 4, weights: 4 }

const traits = (mesh: Skeletal, count: number) => {
  const out = new Float32Array(count * 7)
  for (let i = 0; i < count; i++) {
    for (let k = 0; k < 4; k++) out[i * 7 + k] = mesh.color[i * 4 + k] / 255
    for (let k = 0; k < 3; k++) out[i * 7 + 4 + k] = mesh.normal[i * 3 + k]
  }
  return out
}

export function thin(mesh: Skeletal, index: Uint32Array, finest: number, least: number) {
  const weights = [HUE, HUE, HUE, HUE * 0.5, BEND, BEND, BEND]
  const coarse = (shape: Skeletal, faces: Uint32Array, share: number, error: number) =>
    MeshoptSimplifier.simplifyWithAttributes(faces, shape.position, 3, traits(shape, shape.position.length / 3), 7, weights, null, Math.floor((faces.length * share) / 3) * 3, error, ['ErrorAbsolute'])
  const base = coarse(mesh, index, 0, finest)[0]
  const [remap, count] = MeshoptSimplifier.compactMesh(base)
  const shape = Object.fromEntries(
    Object.entries(widths).map(([key, width]) => {
      const from = mesh[key as keyof Skeletal]
      const to = new (from.constructor as Float32ArrayConstructor)(count * width)
      for (let i = 0; i < remap.length; i++) if (remap[i] !== 0xffffffff) for (let k = 0; k < width; k++) to[remap[i] * width + k] = from[i * width + k]
      return [key, to]
    }),
  ) as unknown as Skeletal
  const levels: { error: number; index: Uint32Array }[] = [{ error: 0, index: base }]
  while (levels.at(-1)!.index.length / 3 > least) {
    const last = levels.at(-1)!
    const [faces, error] = coarse(shape, last.index, 0.45, 4)
    if (faces.length > last.index.length * 0.85) break
    levels.push({ error: Math.max(finest, last.error * 1.2, error), index: faces })
  }
  return { shape, count, levels }
}
