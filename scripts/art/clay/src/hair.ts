import { Vector3 } from 'three'
import { Bone } from './bones'
import { dark, light, lock, paint, type Form, type Lock, type Paint } from './form'
import { Mesh, TAU, v3 } from './mesh'
import { Kind, only } from './model'
import { smooth } from './random'
import { arc, BEARD, BRAID, comb, HAIR, type Strand } from './strand'

const WOOD = paint('e0a860')
const BACK = [-1.5, -0.8, 0, 0.8, 1.5]
const JAW = [-0.85, 0, 0.85]

export function mane(form: Form, hair: Paint, { long, thin }: { long: boolean; thin: boolean }) {
  const strands = BACK.map((a) => {
    const at = (reach: number, high: number) => v3(Math.sin(a) * reach, high, -Math.cos(a) * reach)
    return form.hang(Bone.Head, arc(at(13.4, 8), at(17.2, -1), at(15.4, long ? -17 : -9)), long ? [0.12, 0.5] : [0.15], HAIR)
  })
  const locks: Lock[] = []
  form.oval(Kind.Hair, only(Bone.Head), v3(0, 9.55, 0), v3(14.6, 3.2, 14.1), dark(hair, 0.2), { square: 0.86 })
  form.oval(Kind.Hair, only(Bone.Head), v3(0, 3, -4.5), v3(14.5, 14, 11.4), dark(hair, 0.42))
  const count = thin ? 27 : 15
  for (let i = 0; i < count; i++) {
    const a = ((i - (count - 1) / 2) * 3.164) / (count - 1)
    const root = v3(Math.sin(a), 0, -Math.cos(a)).multiplyScalar(12.6)
    const drop = (long ? 17 : 9.4) + 1.4 * Math.sin(i * 8.15)
    locks.push({ start: root.clone().add(v3(0, 11, 0)), bend: v3(root.x * 1.22, -5, root.z * 1.22 + 1.1), end: v3(root.x * 1.21 + 1.1, -drop, root.z * 1.21 - 0.63), wide: thin ? 2.13 : 3.22, deep: thin ? 1.6 : 2.16, color: dark(hair, 0.09 + 0.09 * Math.cos(i)), taper: thin ? 0.7 : 0.25 })
  }
  for (let layer = 0; layer < 2; layer++)
    for (let i = 0, total = 9 + 6 * layer; i < total; i++) {
      const spread = (2 * i) / (total - 1) - 1
      const a = spread * (0.872 - 0.04 * layer) + 0.052 * Math.sin(1.38 * i + 2.3 * layer)
      const out = v3(Math.sin(a), 0, -Math.cos(a))
      const sweep = v3(Math.cos(a), 0, Math.sin(a)).multiplyScalar(Math.sign(a + 0.27))
      const drop = 4.6 + 1.81 * Math.sin(i * 1.64 + 1.9 * layer) + 1.7 * layer * Math.cos(2.7 * i) + (long ? 4.11 : 0)
      locks.push({
        start: out.clone().multiplyScalar(13.79 + 0.55 * layer).addScaledVector(sweep, -1.46).add(v3(0, 9.38, 0)),
        bend: out.clone().multiplyScalar(18.59 + 0.62 * layer).addScaledVector(sweep, 2.81 + 0.7 * layer).add(v3(0, 0.71 + Math.cos(i), 0)),
        end: out.clone().multiplyScalar(15.92 + 0.9 * layer).addScaledVector(sweep, 1.83 + 1.1 * layer).add(v3(0, -drop, 0)),
        wide: 2.31 - 0.6 * layer, deep: 1.23 - 0.3 * layer, color: dark(hair, 0.24 - 0.13 * layer + 0.09 * Math.sin(1.76 * i + layer)), taper: 0.3 + 0.5 * layer,
      })
    }
  for (const side of [-1, 1]) {
    locks.push({ start: v3(side * 10.56, 12.12, 3.98), bend: v3(side * 14.77, 3.23, 4.27), end: v3(side * 14.01, -7.74, 2.7), wide: 3.22, deep: 3.1, color: dark(hair, 0.13), taper: 0.25 })
    locks.push({ start: v3(side * 10.54, 9.12, 6.36), bend: v3(side * 14.23, 1.34, 6.51), end: v3(side * 12.57, -5.7, 7.72), wide: 2.58, deep: 2.3, color: hair, taper: 0.25 })
    locks.push({ start: v3(side * 9.29, 11.35, 9.32), bend: v3(side * 10.66, 5.78, 10.21), end: v3(side * 13.36, 2.25, 8.75), wide: 1.71, deep: 1.54, color: light(hair, 0.08), strands: 2 })
  }
  form.comb(strands, locks)
  return strands
}

type Curl = [start: number[], bend: number[], end: number[], wide: number, deep: number, color: Paint, strands?: number]
export function fringe(form: Form, roots: Strand[], curls: Curl[]) {
  form.comb(roots, curls.map(([start, bend, end, wide, deep, color, strands = 3]) => ({ start: v3(...start), bend: v3(...bend), end: v3(...end), wide, deep, color, strands, taper: 0.2, rows: 18 })))
}

const jaw = (form: Form, fall: (arch: number) => Pick<Lock, 'start' | 'bend' | 'end'>) =>
  JAW.map((arch) => {
    const { start, bend, end } = fall(arch)
    return form.hang(Bone.Head, arc(start, bend, end), [0.1, 0.5], BEARD)
  })

export function whiskers(form: Form, hair: Paint) {
  const fall = (arch: number, layer = 1, jitter = 0) => {
    const spread = Math.sin(arch)
    const start = v3(12.5 * spread, -7.6 + 3.8 * Math.abs(arch) + 0.5 * layer, (14.1 + 1.0 * layer) * Math.cos(arch))
    const end = v3(spread * (10.6 + 0.8 * layer) - 3.4 * Math.cos(arch) + 0.9 * jitter, -24.6 + 10.6 * Math.abs(arch) + 2.3 * layer + 1.5 * jitter, (16.4 + 1.1 * layer) * Math.cos(arch))
    return { start, end, bend: start.clone().add(end).multiplyScalar(0.5).add(v3(spread * 4.6 + 1.4 + 0.6 * jitter, -2.2, (5.4 + 0.7 * layer) * Math.cos(arch))) }
  }
  const strands = jaw(form, fall)
  form.oval(Kind.Hair, comb(strands), v3(0, -11.4, 9.3), v3(12.2, 6.4, 6.9), dark(hair, 0.42))
  const locks: Lock[] = []
  for (let layer = 0; layer < 3; layer++)
    for (let i = 0, count = [13, 16, 17][layer]; i < count; i++) {
      const arch = (i / (count - 1) - 0.5) * (2.62 - 0.32 * layer) + 0.06 * Math.sin(i * 2.3 + layer)
      const thick = [2.7, 2.1, 1.5][layer] * (0.9 + 0.2 * Math.sin(i * 7.31 + layer))
      locks.push({ ...fall(arch, layer, Math.sin(i * 5.17 + layer * 1.9)), wide: thick, deep: thick * 0.8, color: dark(hair, 0.28 - 0.13 * layer + 0.06 * Math.sin(i * 3.71 + layer)), taper: 0.72, strands: 4 - layer, rows: 16 })
    }
  const whisk = new Mesh()
  for (const side of [-1, 1]) {
    for (let i = 0; i < 4; i++)
      locks.push({ start: v3(10.6 * side, -0.8 - 1.4 * i, 7.2 + 0.9 * i), bend: v3((15 - 0.6 * i) * side, -6 - 1.4 * i, 10.4 + 0.7 * i), end: v3((15 - 1.2 * i) * side, -13.6 - 1.4 * i, 6.4 + 1.6 * i), wide: 2.1 - 0.3 * i, deep: 1.9 - 0.3 * i, color: dark(hair, 0.12 - 0.05 * i), taper: 0.75 })
    for (let i = 0; i < 6; i++) {
      const s = i / 5
      lock(whisk, {
        start: v3(side * (0.3 + 0.8 * s), -5.7 - 1.3 * s, 17.3 - 0.5 * s), bend: v3(side * (6.2 + 0.4 * s), -9.2 - 2.6 * s, 21.8 - 1.5 * s), end: v3(side * (17.2 - 2.6 * s), -4.2 - 5.2 * s + 0.5 * side, 12.6 + 0.5 * s),
        wide: 1.5 - 0.3 * s, deep: 1.4 - 0.3 * s, color: light(dark(hair, 0.05 * (i % 2)), 0.16 - 0.14 * s), taper: 0.6, strands: 2, rows: 18,
      })
    }
  }
  form.comb(strands, locks)
  form.place(whisk, Kind.Hair, only(Bone.Head))
}

export function beard(form: Form, hair: Paint) {
  const fall = (arch: number) => {
    const spread = Math.sin(arch)
    const start = v3(12.63 * spread, -8.39 + 4 * Math.abs(arch), 14.58 * Math.cos(arch))
    const end = v3(spread * 17.48, -19.4 + 3.81 * Math.abs(arch) + Math.sin(15.8 * arch), 16.6 * Math.cos(arch))
    return { start, end, bend: start.clone().add(end).multiplyScalar(0.5).add(v3(spread * 4.74 + 1.53, -2.34, 5.61 * Math.cos(arch))) }
  }
  const strands = jaw(form, fall)
  form.oval(Kind.Hair, comb(strands), v3(0, -11.7, 9.1), v3(12.4, 6.1, 6.9), dark(hair, 0.4))
  const locks: Lock[] = [{ start: v3(-1.36, -7.12, 14.99), bend: v3(-0.53, -10.32, 20.78), end: v3(2.26, -15.4, 19.43), wide: 3.0, deep: 1.85, color: light(hair, 0.06), strands: 4 }]
  for (let i = 0; i < 11; i++) {
    const { start, bend, end } = fall((i - 5) * 0.252)
    locks.push({ start, bend, end, wide: 3.5, deep: 3.0, color: dark(hair, 0.14 + 0.09 * Math.cos(i * 8)), strands: 5, taper: 0.5 })
    locks.push({ start: start.clone().add(v3(0, 0, 1.37)), bend: bend.clone().add(v3(0, 0, 2.92)), end: end.clone().add(v3(0.91, -0.84, 0)), wide: 2.1, deep: 1.62, color: light(hair, 0.03), strands: 3, taper: 0.5 })
  }
  const whisk = new Mesh()
  for (const side of [-1, 1]) {
    locks.push({ start: v3(10.43 * side, -1.43, 7.72), bend: v3(14.91 * side, -5.96, 10.57), end: v3(15.52 * side, -14.2, 6.23), wide: 3.38, deep: 3.1, color: hair, strands: 4, taper: 0.45 })
    lock(whisk, { start: v3(0, -5.18, 16.88), bend: v3(side * 6.32, -4.25, 20.14), end: v3(side * 15.2, -12.9, 12.16), wide: 2.91, deep: 2.52, color: light(hair, 0.09), strands: 5, taper: 0.25, rows: 20 })
    lock(whisk, { start: v3(0, -5.45, 17.49), bend: v3(side * 6.32, -2.89, 23.55), end: v3(side * 13.56, -10.83, 12.16), wide: 1.38, deep: 1.53, color: light(hair, 0.16), strands: 2, taper: 0.25, rows: 20 })
  }
  form.comb(strands, locks)
  form.place(whisk, Kind.Hair, only(Bone.Head))
}

export function braids(form: Form, hair: Paint) {
  for (const side of [-1, 1]) {
    const root = v3(side * 13.47, -0.75, 7.27)
    const [start, bend, knot] = [v3(-side * 0.93, 2.81, -0.51), v3(side * 2.69, -8.73, 4.61), v3(-side * 5.63, -17.48, 7.72)].map((p) => p.add(root))
    const { hold } = form.hang(Bone.Head, [...arc(start, bend, knot), knot.clone().add(v3(-side * 0.7, -7.5, -0.4))], [0.03, 0.33, 0.62], BRAID)
    const mesh = new Mesh()
    for (let s = 0; s < 3; s++)
      for (let k = 0; k < 4; k++) {
        const path: Vector3[] = []
        const thick: number[] = []
        for (let i = 0; i <= 84; i++) {
          const t = i / 84
          const twist = TAU * (t * 1.56 + s / 3)
          const size = (1 - 0.18 * t - 0.24 * smooth(0.92, 1, t)) * Math.max(0.002, smooth(0, 0.11, t))
          const roll = (k / 4) * TAU + t * 5
          path.push(start.clone().lerp(bend, t).lerp(bend.clone().lerp(knot, t), t).add(v3((side * 1.95 * Math.sin(twist) + 0.62 * Math.cos(roll)) * size, 0, (1.21 * Math.sin(2 * twist) + 0.55 * Math.sin(roll)) * size)))
          thick.push(0.92 * size)
        }
        mesh.tube(path, thick, 8, (i) => linearRow(dark(light(hair, 0.05 * (k % 2)), 0.07 * s), i), { lane: 0 })
      }
    for (let i = 0; i < mesh.count; i++) {
      mesh.uv[i * 2] = mesh.uv[i * 2] * 2.4 + Math.floor(i / 766) * 5
      mesh.uv[i * 2 + 1] *= 0.01
    }
    for (let i = 0; i < 5; i++) {
      const a = (i / 5) * TAU + 0.4
      lock(mesh, { start: knot.clone(), bend: knot.clone().add(v3(1.9 * Math.cos(a), -3.4, 1.9 * Math.sin(a))), end: knot.clone().add(v3(1.3 * Math.cos(a) - side * 0.7, -6.9 - 0.8 * Math.sin(i * 3), 1.3 * Math.sin(a) - 0.4)), wide: 1.3, deep: 1.2, color: dark(hair, 0.05 * (i % 3)), strands: 2, taper: 0.3 })
    }
    form.place(mesh, Kind.Hair, hold)
    const tilt = (p: Vector3) => p.applyAxisAngle(v3(0, 0, 1), -side * 0.41).applyAxisAngle(v3(1, 0, 0), -0.2)
    form.turn(Kind.Wood, hold, 22, 30, (a, v) => {
      const b = v * TAU
      const r = 1.85 + 0.72 * Math.sign(Math.cos(b)) * Math.abs(Math.cos(b)) ** 0.7
      return tilt(v3(r * Math.sin(a), 1.35 * Math.sign(Math.sin(b)) * Math.abs(Math.sin(b)) ** 0.7, r * 0.94 * Math.cos(a))).add(knot)
    }, (_, v) => dark(WOOD, 0.18 * Math.abs(Math.sin(v * TAU))))
  }
}

const linearRow = (c: Paint, i: number) => dark(c, 0.1 + 0.1 * Math.sin(i * 0.23)).map((x) => x ** 2.2) as [number, number, number]
