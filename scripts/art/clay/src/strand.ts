import { Vector3 } from 'three'
import { Bone } from './bones'
import type { Grip, Hold, Model } from './model'
import { smooth } from './random'

export interface Nature {
  hertz: number
  calm: number
  weight: number
  air: number
  swing: number
  girth: number
  meets: Bone[]
}

export interface Shape {
  bone: Bone
  center: Vector3
  size: Vector3
}

const TRUNK = [Bone.Torso, Bone.Head]
const BODY = [Bone.ArmLeft, Bone.ArmRight, Bone.ForeLeft, Bone.ForeRight, ...TRUNK]
const LEGS = [Bone.ThighLeft, Bone.ThighRight, Bone.ShinLeft, Bone.ShinRight]

export const FELT: Nature = { hertz: 2.6, calm: 0.2, weight: 0.3, air: 0.8, swing: 35, girth: 0.02, meets: [] }
export const POMPOM: Nature = { hertz: 3.4, calm: 0.16, weight: 0.2, air: 0.6, swing: 28, girth: 0.03, meets: [] }
export const QUILL: Nature = { hertz: 4.2, calm: 0.13, weight: 0.1, air: 4.5, swing: 26, girth: 0.01, meets: [] }
export const FLAP: Nature = { hertz: 2.1, calm: 0.3, weight: 1.6, air: 1, swing: 34, girth: 0.02, meets: TRUNK }
export const HAIR: Nature = { hertz: 2.7, calm: 0.36, weight: 1, air: 1.6, swing: 32, girth: 0.014, meets: TRUNK }
export const BEARD: Nature = { hertz: 2.4, calm: 0.3, weight: 1.2, air: 1.7, swing: 42, girth: 0.02, meets: BODY }
export const BRAID: Nature = { hertz: 1.8, calm: 0.22, weight: 2.6, air: 0.9, swing: 60, girth: 0.016, meets: BODY }
export const DROP: Nature = { hertz: 2.8, calm: 0.09, weight: 5, air: 0.2, swing: 75, girth: 0.008, meets: TRUNK }
export const TAIL: Nature = { hertz: 1.5, calm: 0.26, weight: 2, air: 1.7, swing: 75, girth: 0.012, meets: BODY }
export const CAPELET: Nature = { hertz: 2.1, calm: 0.36, weight: 1.6, air: 1.7, swing: 40, girth: 0.008, meets: TRUNK }
export const SKIRT: Nature = { hertz: 2, calm: 0.42, weight: 1.6, air: 1.1, swing: 80, girth: 0.042, meets: LEGS }

const SOFT = 0.3

export const arc = (start: Vector3, bend: Vector3, end: Vector3, steps = 24) =>
  Array.from({ length: steps + 1 }, (_, i) => start.clone().lerp(bend, i / steps).lerp(bend.clone().lerp(end, i / steps), i / steps))

export class Strand {
  readonly bones: number[]
  readonly joints: Vector3[]
  private readonly along: number[]

  constructor(model: Model, readonly holder: Bone, readonly spine: Vector3[], readonly marks: number[], readonly nature: Nature) {
    const first = Bone.Strand + model.strands.reduce((sum, strand) => sum + strand.bones.length, 0)
    this.bones = marks.map((_, i) => first + i)
    const run = spine.reduce<number[]>((sum, p, i) => [...sum, i ? sum[i - 1] + p.distanceTo(spine[i - 1]) : 0], [])
    this.along = run.map((s) => s / run[run.length - 1])
    this.joints = [...marks, 1].map((mark) => this.at(mark))
    model.strands.push(this)
  }

  private at(mark: number) {
    const k = Math.max(1, this.along.findIndex((s) => s >= mark - 1e-9))
    return this.spine[k - 1].clone().lerp(this.spine[k], (mark - this.along[k - 1]) / (this.along[k] - this.along[k - 1]))
  }

  find(p: Vector3) {
    let best = { mark: 0, gap: Infinity }
    for (let k = 1; k < this.spine.length; k++) {
      const [a, b] = [this.spine[k - 1], this.spine[k]]
      const d = b.clone().sub(a)
      const t = Math.min(1, Math.max(0, p.clone().sub(a).dot(d) / d.lengthSq()))
      const gap = a.clone().addScaledVector(d, t).distanceTo(p)
      if (gap < best.gap) best = { mark: this.along[k - 1] + (this.along[k] - this.along[k - 1]) * t, gap }
    }
    return best
  }

  hold: Grip = (p) => {
    const { mark } = this.find(p)
    const ends = [...this.marks, 1]
    const past = this.marks.map((at, k) => {
      const soft = SOFT * (ends[k + 1] - at)
      return smooth(at - soft, at + soft, mark)
    })
    return [[this.holder, 1 - past[0]], ...this.bones.map((bone, k): [number, number] => [bone, past[k] - (past[k + 1] ?? 0)])]
  }
}

export const merge = (...parts: [weight: number, hold: Hold][]): Hold => {
  const sum = new Map<number, number>()
  for (const [weight, hold] of parts) for (const [bone, w] of hold) sum.set(bone, (sum.get(bone) ?? 0) + weight * w)
  return [...sum]
}

export const comb = (strands: Strand[], tip?: Vector3): Grip => (p) => {
  const [a, b] = strands.map((strand) => ({ strand, pull: 1 / (strand.find(tip ?? p).gap ** 2 + 1e-7) })).sort((x, y) => y.pull - x.pull)
  return merge([a.pull / (a.pull + b.pull), a.strand.hold(p)], [b.pull / (a.pull + b.pull), b.strand.hold(p)])
}

export function rig(joints: Vector3[], strands: Strand[], shapes: Shape[]) {
  const out = (p: Vector3) => [p.z * 100, p.y * 100, p.x * 100]
  return {
    joints: [...joints, ...strands.flatMap((s) => s.joints.slice(0, -1))].map(out),
    shapes: shapes.map(({ bone, center, size }) => ({ bone, center: out(center), size: out(size) })),
    links: strands.flatMap(({ holder, bones, joints: spots, nature }) =>
      bones.map((bone, k) => {
        const { hertz, calm, weight, air, swing } = nature
        const legs = nature.meets === LEGS
        const tail = spots[k + 1]
        const reach = spots.slice(1).reduce((sum, p, i) => sum + p.distanceTo(spots[i]), 0)
        const near = shapes.flatMap(({ bone: wearer, center, size }, index) => {
          if (!nature.meets.includes(wearer) || spots[0].distanceTo(center) > reach + Math.max(size.x, size.y, size.z) + 0.03) return []
          return (legs ? [0.55, 1] : [1]).map((spot) => {
            const depth = spots[k].clone().lerp(tail, spot).sub(center).divide(size).length()
            return [index, Math.min(depth * 0.995, 1 + (nature.girth * 3) / (size.x + size.y + size.z)), spot]
          })
        }).sort(([a], [b]) => nature.meets.indexOf(shapes[a].bone) - nature.meets.indexOf(shapes[b].bone))
        return { bone, holder: k ? bones[k - 1] : holder, arm: out(tail.clone().sub(spots[k])), near, hertz, calm, weight, air, swing, legs }
      }),
    ),
  }
}
