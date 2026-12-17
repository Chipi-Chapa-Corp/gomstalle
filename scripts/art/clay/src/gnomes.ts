import { writeFileSync } from 'node:fs'
import { Vector3 } from 'three'
import { ANKLE, brooch, cloak, coat, ELBOW, HIP, hugging, KNEE, KNUCKLE, knapsack, legs, pouch, ruff, satchel, scarf, SHOULDER, sleeves, tail, TIP, type Garb } from './body'
import { Bone, sided } from './bones'
import { brow, MOODS, trimmings, visage, type Face } from './face'
import { dark, Form, light, paint } from './form'
import { beard, braids, fringe, mane, whiskers } from './hair'
import { elder, scout, tracker, trapper, witch } from './hats'
import { blend, dye, hex, TAU, v3, type Rgb } from './mesh'
import { Kind, Model, type Grip, type Hold } from './model'
import { rig, type Shape } from './strand'

interface Folk {
  seat: Vector3
  face: Face
  garb: Garb
  head: (form: Form) => void
  hat: (form: Form) => void
  collar: Omit<Shape, 'bone'>
  body: (model: Model, g: Garb, drape: Grip) => void
}

const ochre = hex('c9933c')
const cream = hex('e6d8b8')
const none = () => undefined

const zig = (tone: Rgb, at: number, tall: number, count: number) => (u: number, v: number) => (Math.abs(v - at - tall * (Math.abs(((u * count) % 1) * 2 - 1) - 0.5)) < 0.02 ? tone : undefined)

const sprout = (tone: Rgb, other: Rgb) => (u: number, v: number) => {
  const x = Math.abs(u - 0.5) * 2.4
  const y = v
  if (y > 0.3 && y < 0.82 && x < 0.012) return tone
  for (let i = 0; i < 4; i++) {
    const cy = 0.74 - i * 0.115
    const lean = (x - 0.012) * 1.5
    const along = x / (0.125 - i * 0.012)
    if (along < 1 && Math.abs(y - cy + lean) < 0.052 * Math.sin(Math.PI * Math.min(1, along + 0.08)) ** 0.8) return i % 2 ? other : tone
  }
  if (Math.hypot(x * 1.1, y - 0.26) < 0.052) return other
  const s = Math.abs(((u * 24) % 1) - 0.5)
  if (Math.abs(v - 0.8 - 0.03 * Math.cos(s * TAU)) < 0.013 && x > 0.3) return tone
  return undefined
}

const sunrise = (tone: Rgb, other: Rgb) => (u: number, v: number) => {
  const x = (u - 0.5) * 2.3
  const y = (v - 0.55) * 0.95
  const r = Math.hypot(x, y)
  const a = Math.atan2(y, x)
  if (r < 0.072) return other
  if (Math.abs(r - 0.105) < 0.014) return tone
  const ray = Math.abs(((a / TAU) * 12 + 12) % 1 - 0.5) * 2
  if (r > 0.125 && r < 0.25 && ray > 0.45 + (r - 0.125) * 4) return Math.round((a / TAU) * 12 + 12) % 2 ? tone : other
  if (Math.abs(r - 0.28) < 0.01) return tone
  const star = Math.hypot(((u * 14) % 1) - 0.5, ((v * 4 + Math.floor(u * 14) * 0.5) % 1) - 0.5)
  return star < 0.1 && Math.abs(x) > 0.36 ? tone : undefined
}

const folk: Record<string, Folk> = {
  redcap: {
    seat: v3(0.086, 0.5924, 0),
    face: {
      skin: paint('d49a7f'), hair: paint('e8cf9f'), brow: paint('e2d2b4'), jaw: 1.32, chin: 0, bridge: 6.8, tip: -4.3, breadth: 2.91, crooked: -0.39, overhang: 1.05, hollow: 1.12, pouch: 0.38,
      brows: { thick: 1.23, inner: -1.21, arch: 0.74, outer: 2.52 },
      eye: { span: 5.65, high: 1.38, wide: 2.62, open: 1.04, lean: 0.05, iris: 1.06, hue: paint('61b0c7'), low: 0, lash: 0.08, wing: false },
      mouth: { high: -7.82, wide: 3.13, slant: 0.06, full: 0.36, bow: 0, rouge: paint('a8382e'), teeth: false },
      glasses: true, drops: false,
    },
    garb: {
      coat: hex('33564a'), faded: hex('55745a'), trim: hex('8a4a2c'), thread: ochre, lining: hex('5c3626'), belt: hex('5e3822'), trousers: hex('4a3b3c'), boots: hex('7c4a2a'),
      stoop: 1, belly: 0.9, hem: 0.128, flare: 0.04, split: true, border: zig(ochre, 0.72, 0.1, 22), hand: 'bare', glove: hex('8d8069'), skin: hex('e3ab87'), blush: hex('cf6248'),
    },
    head: (form) => {
      const hair = paint('e8d6b0')
      mane(form, hair, { long: false, thin: true })
      whiskers(form, hair)
    },
    hat: elder,
    collar: { center: v3(0.024, 0.478, 0), size: v3(0.108, 0.04, 0.112) },
    body: (model, g, drape) => {
      cloak(model, { x: -0.004, top: 0.489, low: 0.362, neck: 0.072, reach: 0.162, open: 0.62, scallop: 0.12, felt: hex('3f6350'), faded: hex('63805c'), edge: hex('b3602c'), lining: hex('6b3f2c'), sign: sprout(hex('d9b25a'), hex('c8703a')) })
      scarf(model, { x: 0.024, y: 0.466, wide: 0.084, thick: 0.0245, tone: (u) => ((u * 9) % 1 < 0.24 ? cream : hex('c8692e')) })
      pouch(model, g, drape, 1.0, 0.034, 0.034, hex('6e4327'))
      pouch(model, g, drape, -0.95, 0.027, 0.029, hex('6e4327'))
    },
  },
  bluecap: {
    seat: v3(0, 0.637, 0),
    face: {
      skin: paint('d88760'), hair: paint('613323'), brow: dark(paint('613323'), 0.3), jaw: 1.38, chin: 0.78, bridge: 4.43, tip: -2.94, breadth: 2.55, crooked: 0.12, overhang: 0, hollow: 0.64, pouch: 0,
      brows: { thick: 0.94, inner: -0.96, arch: 0.91, outer: -0.17 },
      eye: { span: 5.22, high: 0.72, wide: 2.54, open: 1.55, lean: -0.13, iris: 1.51, hue: paint('f79c42'), low: 0, lash: 0.08, wing: false },
      mouth: { high: -7.22, wide: 3.03, slant: 0.42, full: 0.36, bow: 0, rouge: paint('a8382e'), teeth: true },
      glasses: false, drops: false,
    },
    garb: {
      coat: hex('46647f'), faded: hex('7690a3'), trim: hex('2c4468'), thread: cream, lining: hex('8a6a4a'), belt: hex('7a4a2c'), trousers: hex('6b5a48'), boots: hex('8a5632'),
      stoop: 0, belly: 0.35, hem: 0.138, flare: 0.036, split: true, border: none, hand: 'mitten', glove: hex('d98a2e'), skin: hex('e8b08a'), blush: hex('e0705a'),
    },
    head: (form) => {
      const hair = paint('613323')
      fringe(form, mane(form, hair, { long: false, thin: false }), [
        [[-5.5, 10.7, 10.8], [-0.52, 5.62, 16.17], [5.42, 7.19, 13.38], 1.88, 1.57, hair],
        [[-4.6, 9.81, 11.1], [-2.1, 4.68, 16.16], [0.23, 4.35, 15.2], 1.36, 1.42, light(hair, 0.08), 2],
        [[-8.1, 9.84, 8.82], [-7.23, 5.75, 12.57], [-10.87, 2.6, 10.35], 1.71, 1.61, hair],
        [[7.9, 9.63, 9.4], [7.2, 5.6, 12.63], [11.9, 3.93, 10.37], 1.72, 1.37, hair],
      ])
    },
    hat: tracker,
    collar: { center: v3(0.004, 0.484, 0), size: v3(0.112, 0.044, 0.116) },
    body: (model, g, drape) => {
      const wool = (u: number) => ((u * 11) % 1 < 0.2 ? cream : hex('dc8f2c'))
      scarf(model, { x: 0.004, y: 0.472, wide: 0.086, thick: 0.027, tone: wool })
      tail(model, [v3(-0.098, 0.478, 0.035), v3(-0.13, 0.452, 0.032), v3(-0.137, 0.41, 0.026), v3(-0.142, 0.36, 0.022), v3(-0.152, 0.345, 0.02)], 0.032, 0.0085, (_, v) => wool(v * 0.47), v3(-1, 0, 0))
      tail(model, [v3(0.112, 0.478, -0.034), v3(0.126, 0.452, -0.04), v3(0.124, 0.415, -0.046), v3(0.129, 0.372, -0.05)], 0.029, 0.0085, (_, v) => wool(v * 0.36), v3(1, 0, 0))
      pouch(model, g, drape, 1.05, 0.034, 0.034, hex('8a5832'))
    },
  },
  scout: {
    seat: v3(0, 0.637, 0),
    face: {
      skin: paint('e8a77c'), hair: paint('be5728'), brow: dark(paint('be5728'), 0.3), jaw: -0.81, chin: 1.22, bridge: 3.18, tip: -2.84, breadth: 1.92, crooked: -0.08, overhang: 0, hollow: 0.64, pouch: 0,
      brows: { thick: 0.65, inner: -0.68, arch: 1.19, outer: 0.06 },
      eye: { span: 5.83, high: 1.38, wide: 3.34, open: 1.72, lean: 0.39, iris: 1.72, hue: paint('47c28c'), low: 0, lash: 0.18, wing: true },
      mouth: { high: -7.05, wide: 3.13, slant: -0.29, full: 0.53, bow: 1, rouge: paint('a8382e'), teeth: false },
      glasses: false, drops: false,
    },
    garb: {
      coat: hex('46693f'), faded: hex('7a9256'), trim: hex('d8c69a'), thread: hex('d8c69a'), lining: hex('8c6b46'), belt: hex('7a4a2c'), trousers: hex('5c4636'), boots: hex('8a5632'),
      stoop: 0, belly: 0.1, hem: 0.126, flare: 0.05, split: false, border: zig(hex('c9662f'), 0.74, 0.08, 26), hand: 'fingerless', glove: hex('7a4a2c'), skin: hex('efbd9a'), blush: hex('e67a64'),
    },
    head: (form) => {
      const hair = paint('be5728')
      fringe(form, mane(form, hair, { long: false, thin: false }), [
        [[7.69, 10.4, 9.34], [-0.89, 9.03, 17.99], [-10.71, 6.09, 10.84], 1.86, 2.09, hair],
        [[6.6, 10.3, 11.12], [3.1, 6.29, 15.84], [-2.46, 5.86, 14.9], 1.53, 1.73, light(hair, 0.09)],
      ])
      braids(form, hair)
    },
    hat: scout,
    collar: { center: v3(0, 0.47, 0), size: v3(0.152, 0.058, 0.19) },
    body: (model, g) => {
      ruff(model, 17.61, 2.1, paint('a8967c'), paint('f4ead6'))
      knapsack(model, g, hex('7a4a2a'), hex('b8a27c'), hex('9c3a2a'))
      brooch(model, v3(0.118, 0.447, 0), 1, hex('3a9a78'))
    },
  },
  trapper: {
    seat: v3(0, 0.637, 0),
    face: {
      skin: paint('c17b57'), hair: paint('763521'), brow: dark(paint('763521'), 0.3), jaw: 2.85, chin: 0, bridge: 5.75, tip: -3.49, breadth: 3.22, crooked: 0.57, overhang: 0, hollow: 0.64, pouch: 0,
      brows: { thick: 1.32, inner: -0.05, arch: 0.62, outer: -0.32 },
      eye: { span: 6.01, high: 1.06, wide: 2.93, open: 1.32, lean: -0.12, iris: 1.47, hue: paint('c98f57'), low: 0.26, lash: 0.08, wing: false },
      mouth: { high: -7.82, wide: 3.13, slant: 0.06, full: 0.36, bow: 0, rouge: paint('a8382e'), teeth: false },
      glasses: false, drops: false,
    },
    garb: {
      coat: hex('6e4a2c'), faded: hex('9a6f42'), trim: hex('4e3420'), thread: cream, lining: hex('c9b48c'), belt: hex('42281a'), trousers: hex('464238'), boots: hex('5c3a24'),
      stoop: 0, belly: 1, hem: 0.132, flare: 0.04, split: true, border: none, hand: 'glove', glove: hex('6f4a2e'), skin: hex('d69a74'), blush: hex('c05a40'),
    },
    head: (form) => {
      const hair = paint('763521')
      mane(form, hair, { long: false, thin: false })
      beard(form, hair)
    },
    hat: trapper,
    collar: { center: v3(0, 0.468, 0), size: v3(0.158, 0.066, 0.238) },
    body: (model, g, drape) => {
      ruff(model, 21.93, 2.7, paint('6f5236'), paint('c9a273'))
      satchel(model, g, drape, hex('6a3f24'))
      pouch(model, g, drape, -1.0, 0.03, 0.031, hex('5c3822'))
    },
  },
  witch: {
    seat: v3(0, 0.637, 0),
    face: {
      skin: paint('b96f55'), hair: paint('302239'), brow: dark(paint('302239'), 0.3), jaw: -0.53, chin: -0.34, bridge: 4.12, tip: -3.73, breadth: 2.09, crooked: 0.1, overhang: 0, hollow: 0.64, pouch: 0,
      brows: { thick: 0.58, inner: -0.84, arch: 1.82, outer: 0.37 },
      eye: { span: 5.72, high: 1.38, wide: 3.57, open: 1.39, lean: 0.58, iris: 1.54, hue: paint('d48aeb'), low: 0, lash: 0.18, wing: true },
      mouth: { high: -7.82, wide: 3.59, slant: 0.47, full: 0.53, bow: 1, rouge: paint('96213b'), teeth: false },
      glasses: false, drops: true,
    },
    garb: {
      coat: hex('524163'), faded: hex('756184'), trim: hex('b08a3c'), thread: hex('d9b25a'), lining: hex('7a2f52'), belt: hex('3c2430'), trousers: hex('2e2636'), boots: hex('4a2e34'),
      stoop: 0, belly: 0, hem: 0.112, flare: 0.056, split: false, border: zig(hex('c9a04a'), 0.76, 0.07, 30), hand: 'glove', glove: hex('3a2850'), skin: hex('dda27e'), blush: hex('c85a58'),
    },
    head: (form) => {
      const hair = paint('302239')
      fringe(form, mane(form, hair, { long: true, thin: false }), [
        [[6, 11.54, 11.62], [-0.52, 6.3, 18.9], [-13.65, 2.14, 8.21], 2.38, 2.51, hair, 4],
        [[4.17, 10.1, 13.46], [-1.86, 6.32, 22.41], [-12.15, 3.4, 9.3], 0.46, 0.73, paint('856683'), 1],
        [[10.27, 10.65, 7.47], [8.76, 4.91, 13.35], [13.71, -1.43, 9.17], 1.86, 2.23, light(hair, 0.08)],
        [[-11.78, 7.12, 7.27], [-16.42, -7.7, 9.22], [-10.62, -14.62, 7.79], 2.41, 2.73, light(hair, 0.07), 4],
      ])
    },
    hat: witch,
    collar: { center: v3(0.004, 0.482, 0), size: v3(0.105, 0.038, 0.11) },
    body: (model, g, drape) => {
      cloak(model, { x: -0.004, top: 0.49, low: 0.352, neck: 0.074, reach: 0.158, open: 0.4, scallop: 0.2, felt: hex('5d4378'), faded: hex('836a9e'), edge: hex('d0a650'), lining: hex('8c3560'), sign: sunrise(hex('d9b25a'), hex('e8dcc0')) })
      scarf(model, { x: 0.004, y: 0.472, wide: 0.083, thick: 0.0225, tone: () => hex('a3506f') })
      brooch(model, v3(0.11, 0.449, 0), 1.15, hex('43c0b4'))
      pouch(model, g, drape, 1.05, 0.03, 0.032, hex('4a2c3c'))
    },
  },
}

const spreadArms = (p: Vector3, hold: Hold) => {
  const arm = hold.reduce((s, [bone, w]) => s + (bone >= Bone.ArmLeft && bone <= Bone.TipRight ? w : 0), 0)
  if (!arm) return
  const side = Math.sign(p.z)
  const a = 0.62 * arm
  const [y, z] = [p.y - SHOULDER.y, p.z * side - SHOULDER.z]
  p.y = SHOULDER.y + y * Math.cos(a) + z * Math.sin(a)
  p.z = side * (SHOULDER.z + z * Math.cos(a) - y * Math.sin(a))
}

const skull = (seat: Vector3) => (p: Vector3) => v3(p.z * 0.00878, p.y * 0.00896, p.x * 0.00878).add(seat)
const brim = (head: Form) => new Form(head.model, (p) => head.frame(v3(p.x * 0.95, p.y + 9.4, p.z * 0.96)))

const pair = (p: Vector3) => [v3(p.x, p.y, -p.z), p]

const joints = (seat: Vector3) => {
  const at = skull(seat)
  return [
    v3(0, 0.2584, 0), seat, at(v3(0, 9.4, 0)), at(brow(-1)), at(brow(1)),
    ...[SHOULDER, v3(0, ELBOW, SHOULDER.z), v3(0.0013, KNUCKLE, SHOULDER.z), v3(0.0013, TIP, SHOULDER.z), HIP, v3(0.003, KNEE, ANKLE.z), ANKLE].flatMap(pair),
  ]
}

const shapes = (seat: Vector3, g: Garb, collar: Omit<Shape, 'bone'>): Shape[] => {
  const hug = hugging(g)
  const bulk = (y: number, high: number): Shape => {
    const [front, back, side] = [0, Math.PI, Math.PI / 2].map((a) => Math.hypot(hug(y, a, 0).x, hug(y, a, 0).z))
    return { bone: Bone.Torso, center: v3((front - back) / 2, y, 0), size: v3((front + back) / 2, high, side) }
  }
  return [
    { bone: Bone.Head, center: seat.clone().add(v3(0.004, 0, 0)), size: v3(0.118, 0.118, 0.124) },
    { bone: Bone.Torso, ...collar },
    bulk(0.41, 0.09),
    bulk(0.335, 0.1),
    ...[-1, 1].flatMap((side) => [
      { bone: sided(Bone.ArmLeft, side), center: v3(0, (SHOULDER.y + ELBOW) / 2, side * SHOULDER.z), size: v3(0.052, 0.075, 0.052) },
      { bone: sided(Bone.ForeLeft, side), center: v3(0, 0.268, side * SHOULDER.z), size: v3(0.05, 0.078, 0.05) },
      { bone: sided(Bone.ThighLeft, side), center: v3(0.0015, (HIP.y + KNEE) / 2, side * HIP.z), size: v3(0.06, 0.108, 0.06) },
      { bone: sided(Bone.ShinLeft, side), center: v3(0.0015, (KNEE + ANKLE.y) / 2, side * ANKLE.z), size: v3(0.054, 0.096, 0.054) },
    ]),
  ]
}

export async function bake(names: string[]) {
  for (const name of names.length ? names : Object.keys(folk)) {
    const started = Date.now()
    const f = folk[name]
    const model = new Model()
    const part = (label: string, build: () => void) => {
      const before = model.count
      build()
      console.log(`  ${label} ${model.count - before}`)
    }
    const form = new Form(model, skull(f.seat))
    part('face', () => trimmings(form, f.face))
    part('hair', () => f.head(form))
    const hat = new Model()
    f.hat(brim(new Form(hat, skull(f.seat))))
    part('hat', () => f.hat(brim(form)))
    part('coat and body', () => f.body(model, f.garb, coat(model, f.garb)))
    part('legs', () => legs(model, f.garb))
    const arms = new Model()
    sleeves(arms, f.garb, name === 'trapper' || name === 'scout' ? Kind.Fur : Kind.Felt, (a, t) => {
      if (name === 'trapper') return blend(hex('b08a5c'), hex('6e4e30'), 0.5 + 0.5 * Math.sin(a * 9 + t * 4))
      if (name === 'scout') return blend(hex('e9dfcb'), hex('bda98a'), 0.5 + 0.5 * Math.sin(a * 11 + t * 5))
      const wave = Math.abs(t - 0.45 * Math.sin(a * 9)) < 0.17
      return wave ? f.garb.thread : f.garb.trim
    })
    const armBase = model.add(arms)
    const look = (mood: Record<string, number>) => {
      const front = new Model()
      visage(new Form(front, skull(f.seat)), f.face, mood)
      return front
    }
    const front = look({})
    const whole = new Model()
    whole.add(model)
    const frontBase = whole.add(front)
    const open = whole.shade(0.0058, spreadArms)
    model.save(name, 100, open.subarray(0, frontBase))
    arms.save(`${name}_arms`, 100, open.subarray(armBase, frontBase))
    front.save(`${name}_face`, 100, open.subarray(frontBase), { center: f.seat, finest: 0.015, moods: MOODS.map((mood) => look({ [mood]: 1 })) })
    const rest = joints(f.seat)
    hat.save(`${name}_hat`, 100, hat.shade(0.0058, () => {}), { center: rest[Bone.Hat] })
    writeFileSync(`out/${name}_rig.json`, JSON.stringify(rig(rest, model.strands, shapes(f.seat, f.garb, f.collar))))
    console.log(`${name} in ${((Date.now() - started) / 1000).toFixed(1)} s`)
  }
}

