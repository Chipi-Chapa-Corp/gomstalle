import { writeFileSync } from 'node:fs'
import { Vector3 } from 'three'
import { ANKLE, brooch, cloak, coat, ELBOW, HIP, KNEE, KNUCKLE, knapsack, legs, pouch, ruff, satchel, scarf, SHOULDER, sleeves, tail, TIP, type Garb } from './body'
import { Bone } from './bones'
import { eyeAt, face, type Face } from './face'
import { beard, braids, mane } from './hair'
import { archer, beanie, bell, charms, cone, trapper } from './hats'
import { blend, dye, hex, TAU, v3, type Rgb } from './mesh'
import { Kind, Model, type Hold } from './model'


interface Folk {
  seat: Vector3
  size: number
  face: Face
  garb: Garb
  head: (model: Model, f: Face) => void
  hat: (model: Model) => void
  body: (model: Model, g: Garb) => void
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
    size: 1.25,
    face: {
      skin: hex('e3ab87'), blush: hex('cf6248'), width: 1.02, jaw: 1, chin: 0, cheek: 0.96, age: 1,
      nose: { long: 0.014, tip: 0.0132, wing: 0.0068, lift: 0.001, bridge: 0.82 },
      eye: { size: 1.06, apart: 1.02, tall: 0.0088, low: 0.0062, slant: -0.12, inner: hex('1e3f56'), outer: hex('7fb4c9'), lash: 0, shadow: hex('b4705a') },
      brow: { ridge: 1.1, hair: hex('e2dccf'), thick: 1.3, count: 54, arch: 0.009, high: 0.001, slant: 0.012, long: 1.5 },
      ear: { long: 0.7, wide: 1.05 }, freckles: false, mole: false, glasses: true,
    },
    garb: {
      coat: hex('33564a'), faded: hex('55745a'), trim: hex('8a4a2c'), thread: ochre, lining: hex('5c3626'), belt: hex('5e3822'), trousers: hex('4a3b3c'), boots: hex('7c4a2a'),
      stoop: 1, belly: 0.9, hem: 0.128, flare: 0.04, split: true, border: zig(ochre, 0.72, 0.1, 22), hand: 'bare', glove: hex('8d8069'), skin: hex('e3ab87'), blush: hex('cf6248'),
    },
    head: (model, f) => {
      beard(model, f, { long: 0.235, wide: 1, wedge: 1, thick: 1.15, count: 560, curl: 0.0035, moustache: 1.05, ring: true }, hex('e6dfd2'), hex('c2a47c'), 411)
      mane(model, f, { long: 0.105, count: 220, thick: 1, flip: 0.02, wave: 1, front: 0.6, bangs: 0, sweep: 0 }, hex('e0d9cb'), hex('bfa482'), 412)
    },
    hat: (model) => {
      cone(model, { spine: [[0, 0.004, 0], [0.004, 0.06, 0], [0.002, 0.125, 0.004], [-0.022, 0.185, 0.012], [-0.066, 0.228, 0.018], [-0.118, 0.232, 0.014], [-0.15, 0.2, 0.006], [-0.158, 0.164, 0]], base: 0.1125, belly: 0.82, crumple: 0.0085, brim: 0.2, droop: 0.034, wave: 1, felt: hex('a82a1e'), worn: hex('c4562f'), band: hex('5e3822'), thread: ochre, badge: 'buckle', patch: true })
      bell(model, v3(-0.174, 0.206, 0.002), 0.95, Bone.HatTip)
      charms(model)
    },
    body: (model, g) => {
      cloak(model, { x: -0.004, top: 0.489, low: 0.362, neck: 0.072, reach: 0.162, open: 1.0, scallop: 0.12, felt: hex('3f6350'), faded: hex('63805c'), edge: hex('b3602c'), lining: hex('6b3f2c'), sign: sprout(hex('d9b25a'), hex('c8703a')) })
      scarf(model, { x: 0.024, y: 0.466, wide: 0.084, thick: 0.0245, tone: (u) => ((u * 9) % 1 < 0.24 ? cream : hex('c8692e')) })
      pouch(model, g, 1.0, 0.034, 0.034, hex('6e4327'))
      pouch(model, g, -0.95, 0.027, 0.029, hex('6e4327'))
    },
  },
  bluecap: {
    seat: v3(0, 0.637, 0),
    size: 1.27,
    face: {
      skin: hex('e8b08a'), blush: hex('e0705a'), width: 1.05, jaw: 1.14, chin: 0, cheek: 1.12, age: 0,
      nose: { long: -0.003, tip: 0.0148, wing: 0.0072, lift: 0.003, bridge: 0.82 },
      eye: { size: 1.24, apart: 1.1, tall: 0.0128, low: 0.0092, slant: -0.06, inner: hex('5a2e12'), outer: hex('c98a3c'), lash: 0, shadow: hex('d99a78') },
      brow: { ridge: 0.8, hair: hex('6a3c22'), thick: 1.15, count: 40, arch: 0.013, high: 0.006, slant: -0.004, long: 1 },
      ear: { long: 0.75, wide: 1.1 }, mouth: { wide: 0.0265, high: -0.06, smile: 0.0075, full: 0.85, tint: hex('c8674e') }, freckles: true, mole: false, glasses: false,
    },
    garb: {
      coat: hex('46647f'), faded: hex('7690a3'), trim: hex('2c4468'), thread: cream, lining: hex('8a6a4a'), belt: hex('7a4a2c'), trousers: hex('6b5a48'), boots: hex('8a5632'),
      stoop: 0, belly: 0.35, hem: 0.138, flare: 0.036, split: true, border: none, hand: 'mitten', glove: hex('d98a2e'), skin: hex('e8b08a'), blush: hex('e0705a'),
    },
    head: (model, f) => mane(model, f, { long: 0.095, count: 250, thick: 1.15, flip: 0.018, wave: 1.6, front: 0.44, bangs: 84, sweep: 0 }, hex('6a3c22'), hex('9a5c30'), 512),
    hat: (model) => beanie(model, hex('4a769c'), hex('eadfc4')),
    body: (model, g) => {
      const wool = (u: number) => ((u * 11) % 1 < 0.2 ? cream : hex('dc8f2c'))
      scarf(model, { x: 0.004, y: 0.472, wide: 0.086, thick: 0.027, tone: wool })
      tail(model, [v3(-0.098, 0.478, 0.035), v3(-0.13, 0.452, 0.032), v3(-0.137, 0.41, 0.026), v3(-0.142, 0.36, 0.022), v3(-0.152, 0.345, 0.02)], 0.032, 0.0085, (_, v) => dye((v * 5.2) % 1 < 0.2 ? cream : hex('dc8f2c'), 0.95), v3(-1, 0, 0))
      pouch(model, g, 1.05, 0.034, 0.034, hex('8a5832'))
    },
  },
  scout: {
    seat: v3(0, 0.637, 0),
    size: 1.25,
    face: {
      skin: hex('efbd9a'), blush: hex('e67a64'), width: 0.97, jaw: 0.9, chin: 0.001, cheek: 0.96, age: 0,
      nose: { long: -0.002, tip: 0.0122, wing: 0.0056, lift: 0.004, bridge: 0.68 },
      eye: { size: 1.32, apart: 1.08, tall: 0.0142, low: 0.0094, slant: 0.1, inner: hex('1d4a34'), outer: hex('6fc08a'), lash: 1, shadow: hex('d08a6c') },
      brow: { ridge: 0.62, hair: hex('b0501f'), thick: 0.75, count: 32, arch: 0.012, high: 0.011, slant: 0.0, long: 0.85 },
      ear: { long: 0.95, wide: 0.85 }, mouth: { wide: 0.021, high: -0.059, smile: 0.006, full: 0.85, tint: hex('cf5a50') }, freckles: true, mole: false, glasses: false,
    },
    garb: {
      coat: hex('46693f'), faded: hex('7a9256'), trim: hex('d8c69a'), thread: hex('d8c69a'), lining: hex('8c6b46'), belt: hex('7a4a2c'), trousers: hex('5c4636'), boots: hex('8a5632'),
      stoop: 0, belly: 0.1, hem: 0.126, flare: 0.05, split: false, border: zig(hex('c9662f'), 0.74, 0.08, 26), hand: 'fingerless', glove: hex('7a4a2c'), skin: hex('efbd9a'), blush: hex('e67a64'),
    },
    head: (model, f) => {
      mane(model, f, { long: 0.1, count: 240, thick: 1.05, flip: 0.004, wave: 0.8, front: 0.44, bangs: 80, sweep: 1 }, hex('c25a22'), hex('e8913e'), 612)
      braids(model, f, 0.17, hex('c25a22'), hex('e8913e'), hex('3f7a5c'))
    },
    hat: (model) => archer(model, hex('2f5b3a'), hex('5c8046')),
    body: (model, g) => {
      ruff(model, 0.002, 0.492, 0.424, 0.142, [hex('e9dfcb'), hex('bda98a')], 2300, 0.026)
      knapsack(model, g, hex('7a4a2a'), hex('b8a27c'), hex('9c3a2a'))
      brooch(model, v3(0.118, 0.447, 0), 1, hex('3a9a78'))
    },
  },
  trapper: {
    seat: v3(0, 0.637, 0),
    size: 1.29,
    face: {
      skin: hex('d69a74'), blush: hex('c05a40'), width: 1.07, jaw: 1.2, chin: 0.002, cheek: 1.04, age: 0.45,
      nose: { long: 0.008, tip: 0.0152, wing: 0.0084, lift: 0, bridge: 1.1 },
      eye: { size: 1.06, apart: 1.08, tall: 0.0092, low: 0.0066, slant: -0.1, inner: hex('2c1a0e'), outer: hex('8a5c30'), lash: 0, shadow: hex('a8664a') },
      brow: { ridge: 1.35, hair: hex('4c2614'), thick: 1.5, count: 60, arch: 0.005, high: 0.001, slant: 0.004, long: 1.15 },
      ear: { long: 0.4, wide: 1.1 }, freckles: false, mole: false, glasses: false,
    },
    garb: {
      coat: hex('6e4a2c'), faded: hex('9a6f42'), trim: hex('4e3420'), thread: cream, lining: hex('c9b48c'), belt: hex('42281a'), trousers: hex('464238'), boots: hex('5c3a24'),
      stoop: 0, belly: 1, hem: 0.132, flare: 0.04, split: true, border: none, hand: 'fingerless', glove: hex('5a4a38'), skin: hex('d69a74'), blush: hex('c05a40'),
    },
    head: (model, f) => {
      beard(model, f, { long: 0.175, wide: 0.92, wedge: 0.55, thick: 1.25, count: 640, curl: 0.0065, moustache: 1.0, ring: false }, hex('7a3517'), hex('c06a2c'), 711)
      mane(model, f, { long: 0.1, count: 170, thick: 1.2, flip: 0.02, wave: 1.4, front: 0.55, bangs: 0, sweep: 0 }, hex('6a2e15'), hex('a85a28'), 712)
    },
    hat: (model) => trapper(model, hex('8a5730'), [hex('d8c3a0'), hex('93744e')]),
    body: (model, g) => {
      ruff(model, 0.002, 0.494, 0.404, 0.152, [hex('b08a5c'), hex('6e4e30')], 2600, 0.032)
      satchel(model, g, hex('6a3f24'))
      pouch(model, g, -1.0, 0.03, 0.031, hex('5c3822'))
    },
  },
  witch: {
    seat: v3(0, 0.637, 0),
    size: 1.24,
    face: {
      skin: hex('dda27e'), blush: hex('c85a58'), width: 0.96, jaw: 0.84, chin: 0.004, cheek: 0.92, age: 0,
      nose: { long: 0.005, tip: 0.0118, wing: 0.0058, lift: -0.001, bridge: 0.75 },
      eye: { size: 1.24, apart: 1.06, tall: 0.0112, low: 0.0076, slant: 0.2, inner: hex('3c2060'), outer: hex('b48ae0'), lash: 1.25, shadow: hex('8a4a78') },
      brow: { ridge: 0.7, hair: hex('1c1420'), thick: 0.72, count: 34, arch: 0.01, high: 0.009, slant: 0.012, long: 0.95 },
      ear: { long: 1.0, wide: 0.85 }, mouth: { wide: 0.0215, high: -0.061, smile: 0.0042, full: 0.95, tint: hex('9c2f4c') }, freckles: false, mole: true, glasses: false,
    },
    garb: {
      coat: hex('524163'), faded: hex('756184'), trim: hex('b08a3c'), thread: hex('d9b25a'), lining: hex('7a2f52'), belt: hex('3c2430'), trousers: hex('2e2636'), boots: hex('4a2e34'),
      stoop: 0, belly: 0, hem: 0.112, flare: 0.056, split: false, border: zig(hex('c9a04a'), 0.76, 0.07, 30), hand: 'glove', glove: hex('3a2850'), skin: hex('dda27e'), blush: hex('c85a58'),
    },
    head: (model, f) => mane(model, f, { long: 0.165, count: 330, thick: 1.1, flip: 0.002, wave: 0.5, front: 0.43, bangs: 92, sweep: -1 }, hex('221826'), hex('4c3a66'), 812),
    hat: (model) =>
      cone(model, { spine: [[0, 0.004, 0], [0.002, 0.066, 0], [-0.004, 0.138, -0.004], [-0.03, 0.2, -0.012], [-0.05, 0.25, -0.004], [-0.04, 0.292, 0.016], [-0.064, 0.322, 0.036], [-0.1, 0.318, 0.05]], base: 0.1105, belly: 0.74, crumple: 0.0075, brim: 0.208, droop: 0.026, wave: 0.8, felt: hex('54396f'), worn: hex('80649c'), band: hex('2c1c36'), thread: hex('d9b25a'), badge: 'moon', patch: false }),
    body: (model, g) => {
      cloak(model, { x: -0.004, top: 0.49, low: 0.352, neck: 0.074, reach: 0.158, open: 0.95, scallop: 0.2, felt: hex('5d4378'), faded: hex('836a9e'), edge: hex('d0a650'), lining: hex('8c3560'), sign: sunrise(hex('d9b25a'), hex('e8dcc0')) })
      scarf(model, { x: 0.004, y: 0.472, wide: 0.083, thick: 0.0225, tone: () => hex('a3506f') })
      brooch(model, v3(0.11, 0.449, 0), 1.15, hex('43c0b4'))
      pouch(model, g, 1.05, 0.03, 0.032, hex('4a2c3c'))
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

function joints(f: Folk): Record<string, number[]> {
  const at = (p: Vector3) => p.clone().multiplyScalar(f.size).add(f.seat)
  const eye = eyeAt(f.face)
  const mouth = f.face.mouth ?? { wide: 0.025, high: -0.06, smile: 0 }
  const sides = (name: string, p: Vector3): [string, Vector3][] => [[`${name}Left`, v3(p.x, p.y, -p.z)], [`${name}Right`, p]]
  const spine = v3(0, 0.2584, 0)
  const spots: [string, Vector3][] = [
    ['Torso', spine],
    ['Head', f.seat],
    ['HatLow', at(v3(-0.014, 0.068, 0))],
    ['HatMid', at(v3(-0.02, 0.17, 0))],
    ['HatTip', at(v3(-0.05, 0.25, 0))],
    ['Beard', at(v3(0.07, -0.05, 0))],
    ...sides('Brow', at(v3(0.09, 0.037 + f.face.brow.high, 0.034))),
    ...sides('Lid', at(eye)),
    ...sides('Eye', at(eye)),
    ...sides('Mouth', at(v3(0.08, mouth.high + mouth.smile, mouth.wide))),
    ...sides('Arm', SHOULDER),
    ...sides('Fore', v3(0, ELBOW, SHOULDER.z)),
    ...sides('Hand', v3(0.0013, KNUCKLE, SHOULDER.z)),
    ...sides('Tip', v3(0.0013, TIP, SHOULDER.z)),
    ...sides('Thigh', HIP),
    ...sides('Shin', v3(0.003, KNEE, ANKLE.z)),
    ...sides('Boot', ANKLE),
    ['Cape', v3(-0.0886, 0.4856, 0)],
    ['CapeTip', v3(-0.13, 0.41, 0)],
    ...sides('Braid', at(v3(0.034, -0.018, 0.1 * f.face.width))),
    ...sides('BraidTip', at(v3(0.056, -0.1, 0.115 * f.face.width))),
  ]
  return Object.fromEntries(spots.map(([name, p]) => [name, [p.z * 100, p.y * 100, p.x * 100]]))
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
    part('face', () => model.within(f.size, f.seat, () => face(model, f.face)))
    part('hair', () => model.within(f.size, f.seat, () => f.head(model, f.face)))
    part('hat', () => model.within(f.size, f.seat, () => f.hat(model)))
    const rest = joints(f)
    const hat = new Model()
    hat.within(f.size, f.seat, () => f.hat(hat))
    part('coat', () => coat(model, f.garb))
    part('body', () => f.body(model, f.garb))
    part('legs', () => legs(model, f.garb))
    const arms = new Model()
    sleeves(arms, f.garb, name === 'trapper' || name === 'scout' ? Kind.Fur : Kind.Felt, (a, t) => {
      if (name === 'trapper') return blend(hex('b08a5c'), hex('6e4e30'), 0.5 + 0.5 * Math.sin(a * 9 + t * 4))
      if (name === 'scout') return blend(hex('e9dfcb'), hex('bda98a'), 0.5 + 0.5 * Math.sin(a * 11 + t * 5))
      const wave = Math.abs(t - 0.45 * Math.sin(a * 9)) < 0.17
      return wave ? f.garb.thread : f.garb.trim
    })
    const armBase = model.count
    for (let i = 0; i < arms.count; i++) {
      model.position.push(...arms.position.slice(i * 3, i * 3 + 3))
      model.normal.push(...arms.normal.slice(i * 3, i * 3 + 3))
      model.color.push(...arms.color.slice(i * 3, i * 3 + 3))
      model.kind.push(arms.kind[i])
      model.hold.push(arms.hold[i])
      model.uv.push(...arms.uv.slice(i * 2, i * 2 + 2))
    }
    for (const i of arms.index) model.index.push(armBase + i)
    const open = model.shade(0.0058, spreadArms)
    model.save(`${name}`, 100, open)
    arms.save(`${name}_arms`, 100, open.subarray(armBase))
    const center = v3(rest.HatLow[2] / 100, rest.HatLow[1] / 100, rest.HatLow[0] / 100)
    hat.save(`${name}_hat`, 100, hat.shade(0.0058, () => {}), { center })
    writeFileSync(`out/${name}_joints.json`, JSON.stringify(rest))
    console.log(`${name} in ${((Date.now() - started) / 1000).toFixed(1)} s`)
  }
}

