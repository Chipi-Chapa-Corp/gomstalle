import { Vector3 } from 'three'
import { Bone, sided } from './bones'
import { ball, carve, egg, limb, melt, press, twin, type Field, type Triple } from './field'
import { blend, dye, hex, Mesh, TAU, v3, type Rgb } from './mesh'
import { Kind, only, type Grip, type Model } from './model'
import { clamp, hash2, mix, perlin, smooth } from './random'
import { lattice, spline, strand } from './sheet'

export interface Face {
  skin: Rgb
  blush: Rgb
  width: number
  jaw: number
  chin: number
  cheek: number
  age: number
  nose: { long: number; tip: number; wing: number; lift: number; bridge: number }
  eye: { size: number; apart: number; tall: number; low: number; slant: number; inner: Rgb; outer: Rgb; lash: number; shadow: Rgb }
  brow: { ridge: number; hair: Rgb; thick: number; count: number; arch: number; high: number; slant: number; long: number }
  ear: { long: number; wide: number }
  mouth?: { wide: number; high: number; smile: number; full: number; tint: Rgb }
  freckles: boolean
  mole: boolean
  glasses: boolean
}

export const grain = (p: Vector3, k: number, seed: number) => perlin(p.x * k + p.y * k * 0.7 + seed, p.z * k + p.y * k * 0.6, 256, seed) + perlin(p.x * k - p.y * k * 0.8, p.z * k * 0.8 + p.y * k + seed, 256, seed + 1)

export const eyeAt = (f: Face) => v3(0.081 - (f.eye.size - 1) * 0.018, 0.008, 0.0365 * f.eye.apart)

export function skull(f: Face): Field {
  return melt(
    0.03,
    egg([-0.005, 0.012, 0], [0.097, 0.104, 0.092 * f.width]),
    egg([0.03, -0.045 - f.chin * 0.4, 0], [0.066, 0.056 + f.chin * 0.5, 0.066 * f.jaw]),
    egg([0.052, -0.078 - f.chin, 0], [0.034, 0.022, 0.03 * f.jaw]),
    limb([-0.03, -0.16, 0], [-0.012, -0.06, 0], 0.05, 0.05),
  )
}

export function face(model: Model, f: Face) {
  const base = skull(f)
  const eye = eyeAt(f)
  const r = 0.0198 * f.eye.size
  const half = 0.0185 * f.eye.size
  const cheeks = twin(egg([0.072, -0.02, 0.048], [0.029 * f.cheek, 0.025 * f.cheek, 0.03 * f.cheek]))
  const ridge = twin(limb([0.092, 0.036 + f.brow.high, 0.008], [0.073, 0.036 + f.brow.high, 0.062 * f.width], 0.012 * f.brow.ridge, 0.0095 * f.brow.ridge))
  const n = f.nose
  const tip = v3(0.112 + n.long, -0.02 + n.lift, 0)
  const bridge = melt(
    0.012,
    limb([0.088, 0.022, 0], [tip.x - 0.008, tip.y + 0.009, 0], 0.0088 * n.bridge, 0.0115 * n.bridge),
    egg([tip.x, tip.y, 0], [n.tip * 1.02, n.tip * 0.92, n.tip]),
    twin(egg([tip.x - 0.014, tip.y - 0.004, n.tip * 0.5 + n.wing * 0.62], [n.wing * 1.15, n.wing * 0.9, n.wing * 0.8])),
  )
  const socket = twin(egg([0.1, eye.y + 0.002, eye.z], [0.015, 0.0165 * f.eye.size, 0.02 * f.eye.size]))
  const nostril = twin(egg([tip.x - 0.011, tip.y - n.tip * 0.86, n.tip * 0.42 + 0.0015], [0.0055, 0.004, 0.0038]))
  const ear = twin(
    carve(
      0.006,
      melt(0.012, egg([-0.022, -0.002, 0.096 * f.width], [0.02 * f.ear.wide, 0.031, 0.012]), limb([-0.026, 0.014, 0.1 * f.width], [-0.044 - 0.03 * f.ear.long, 0.034 + 0.03 * f.ear.long, 0.1 * f.width + 0.04 * f.ear.long], 0.013 * f.ear.wide, 0.0022)),
      egg([-0.013, 0.002, 0.1 * f.width + 0.008], [0.011 * f.ear.wide, 0.021, 0.0075]),
    ),
  )
  const upper = (z: number) => {
    const q = (z - eye.z) / half
    return eye.y + 0.0018 + f.eye.tall * Math.sqrt(Math.max(0, 1 - Math.abs(q) ** 2.3)) + f.eye.slant * (z - eye.z)
  }
  const lower = (z: number) => {
    const q = (z - eye.z) / half
    return eye.y - 0.0015 - f.eye.low * Math.sqrt(Math.max(0, 1 - Math.abs(q) ** 2.2)) + f.eye.slant * (z - eye.z)
  }
  const opening: Field = (x, y, z) => (x < eye.x + 0.003 ? 1 : 0) + Math.max(y - upper(z), lower(z) - y, Math.abs(z - eye.z) - half) * 0.8
  const lids = twin(carve(0.0012, ball([eye.x, eye.y, eye.z], r + 0.0032), opening))
  const crease = (x: number, y: number, z: number) => 0.0018 * Math.exp(-(((y - upper(z) - 0.0054 * f.eye.size) / 0.0015) ** 2)) * smooth(r + 0.009, r + 0.004, Math.hypot(x - eye.x, y - eye.y, z - eye.z)) * (x > eye.x ? 1 : 0)
  const bags = f.age ? twin(limb([eye.x + 0.017, eye.y - 0.017 * f.eye.size, eye.z - 0.0145], [eye.x + 0.009, eye.y - 0.0145 * f.eye.size, eye.z + 0.0175], 0.0036 + 0.0012 * f.age, 0.0026 + 0.001 * f.age)) : () => 1
  const wrinkle: Field = (x, y, z) => {
    if (!f.age) return 0
    const a = Math.abs(z)
    const crow = 0.0011 * Math.sin((y - 0.006) * 900 + (a - 0.06) * 260) * smooth(0.056, 0.066, a) * smooth(0.084, 0.074, a) * smooth(0.03, 0.012, Math.abs(y - 0.004)) * (x > 0.03 ? 1 : 0)
    const fold = 0.0035 * Math.exp(-(((a - 0.033 - (-0.028 - y) * 0.35) / 0.0035) ** 2)) * smooth(-0.018, -0.03, y) * (x > 0.05 ? 1 : 0)
    const forehead = 0.0009 * Math.sin((y - 0.05) * 820 + Math.cos(z * 30)) * smooth(0.045, 0.055, y) * (x > 0.06 ? 1 : 0)
    return (crow + fold + forehead) * f.age
  }
  const shape = melt(0.045 - 0.025 * f.age, base, cheeks, ridge)
  const muzzle = f.mouth ? melt(0.018, shape, egg([0.07, f.mouth.high + 0.002, 0], [0.03, 0.021, 0.028])) : shape
  const reach = (y: number, z: number) => {
    let x = 0.2
    while (muzzle(x, y, z) > 0 && x > 0) x -= 0.0005
    return x
  }
  const lips: Field[] = []
  let corner = v3(0, -1, 0)
  if (f.mouth) {
    const m = f.mouth
    const curve = (t: number, lift: number, out: number): Triple => {
      const z = m.wide * t
      const y = m.high + m.smile * t ** 1.8 + lift * (1 - t ** 1.6)
      return [reach(y, z) + out * (1 - t ** 2), y, z]
    }
    const bow = (t: number) => 0.0038 * m.full * (1 + 0.28 * Math.sin(t * 5) - 0.22 * Math.exp(-((t / 0.12) ** 2)))
    const steps = [0, 0.14, 0.32, 0.52, 0.74, 1]
    for (let i = 0; i < steps.length - 1; i++) {
      const [a, b] = [steps[i], steps[i + 1]]
      const thick = (t: number, full: number) => mix(full, 0.0013, t ** 1.5)
      lips.push(limb(curve(a, bow(a), -0.0002), curve(b, bow(b), -0.0002), thick(a, 0.0033 * m.full), thick(b, 0.0033 * m.full)))
      lips.push(limb(curve(a, -0.0046 * m.full, 0.0002), curve(b, -0.0046 * m.full, 0.0002), thick(a, 0.0043 * m.full), thick(b, 0.0043 * m.full)))
    }
    corner = v3(...curve(1, 0, 0))
  }
  const seam: Field = f.mouth ? (x, y, z) => (x < 0.05 ? 0 : Math.exp(-(((y - f.mouth!.high - f.mouth!.smile * clamp(Math.abs(z) / f.mouth!.wide) ** 1.8) / 0.0015) ** 2)) * smooth(f.mouth!.wide, f.mouth!.wide * 0.82, Math.abs(z))) : () => 0
  const dimple = f.mouth ? twin(ball([corner.x + 0.001, corner.y + 0.0005, corner.z + 0.0022], 0.0032)) : () => 1
  const soft = carve(0.012, melt(0.016, muzzle, bridge), socket)
  const open = carve(0.004, soft, nostril, dimple)
  const field = press(melt(0.004, open, melt(0.008, ear, base), lids, bags), (x, y, z) => wrinkle(x, y, z) + crease(x, y, Math.abs(z)))
  const lipped = lips.length ? press(melt(0.0028, field, twin(melt(0.0018, ...lips))), (x, y, z) => 0.0026 * seam(x, y, z)) : field
  const mouthHold: Grip = (p) => {
    if (!f.mouth) return [[Bone.Head, 1]]
    const w = 0.9 * Math.exp(-((Math.hypot(p.y - corner.y, Math.abs(p.z) - corner.z) / 0.019) ** 2)) * smooth(0.02, 0.05, p.x)
    return w < 0.01 ? [[Bone.Head, 1]] : [[Bone.Head, 1 - w], [sided(Bone.MouthLeft, p.z), w]]
  }
  const spots = Array.from({ length: 30 }, (_, i) => {
    const h = hash2(i, 5, 77)
    const s = i % 2 ? 1 : -1
    return v3(0.0009 + 0.0009 * (((h >> 16) & 255) / 255), -0.012 - 0.024 * ((h & 255) / 255), s * (0.018 + 0.048 * (((h >> 8) & 255) / 255)))
  })
  model.lump({
    lo: [-0.125, -0.125 - f.chin, -0.17], hi: [0.17, 0.095, 0.17], cell: 0.0021, field: lipped, kind: Kind.Skin,
    hold: (p) => (p.y < -0.095 - f.chin ? [[Bone.Head, 0.5], [Bone.Torso, 0.5]] : mouthHold(p)),
    tone: (p, normal) => {
      const a = Math.abs(p.z)
      const nose = smooth(0.034, 0.008, Math.hypot(p.x - tip.x, p.y - tip.y, p.z))
      const cheek = smooth(0.038, 0.006, Math.hypot(p.x - 0.088, p.y + 0.021, a - 0.047))
      const ears = smooth(0.092, 0.115, a / f.width)
      const around = Math.hypot(p.x - eye.x, p.y - eye.y, a - eye.z)
      const rim = smooth(r + 0.011, r + 0.004, around) * (p.x > 0.05 ? 1 : 0)
      let c = blend(f.skin, f.blush, clamp(0.55 * nose + 0.5 * cheek + 0.5 * ears))
      c = blend(c, f.eye.shadow, rim * smooth(eye.y - 0.012, eye.y + 0.012, p.y) * 0.7)
      const edge = smooth(0.0022, 0.0004, Math.min(Math.abs(p.y - upper(a)), Math.abs(p.y - lower(a)) + 0.001)) * (around < r + 0.005 && a > eye.z - half && a < eye.z + half && p.x > eye.x ? 1 : 0)
      c = blend(c, hex('3a1c16'), edge * 0.75)
      if (lips.length) {
        const d = twin(melt(0.0018, ...lips))(p.x, p.y, p.z)
        c = blend(c, f.mouth!.tint, smooth(0.0016, -0.0004, d) * 0.85)
        c = blend(c, hex('3b1512'), seam(p.x, p.y, p.z) * 0.8)
      }
      return dye(c, 0.95 + 0.09 * grain(p, 60, 3) + 0.05 * normal.y)
    },
  })
  const marks = new Mesh()
  const mark = (y: number, z: number, size: number, tone: Rgb) => {
    const on = (a: number, k: number) => v3(reach(y + k * size * Math.sin(a), z + k * size * Math.cos(a)) + 0.0008 * (1 - k) + 0.0001, y + k * size * Math.sin(a), z + k * size * Math.cos(a))
    lattice(marks, 3, 10, (u, v) => on(u * TAU, v), () => tone, false)
  }
  if (f.freckles) for (const s of spots) mark(s.y, s.z, s.x, dye(blend(f.skin, hex('8a3f22'), 0.6), 0.9))
  if (f.mole) mark(-0.036, 0.036, 0.0021, hex('2c1512'))
  if (marks.count) model.mesh(marks, Kind.Skin, (p) => mouthHold(p))
  for (const side of [-1, 1]) {
    const c = v3(eye.x, eye.y, side * eye.z)
    const bone = sided(Bone.EyeLeft, side)
    const iris = 0.62 * (0.92 + 0.08 * f.eye.size)
    model.lump({
      lo: [c.x - r - 0.004, c.y - r - 0.004, c.z - r - 0.004], hi: [c.x + r + 0.006, c.y + r + 0.004, c.z + r + 0.004], cell: 0.0014, kind: Kind.Eye, hold: only(bone),
      field: melt(0.003, ball([c.x, c.y, c.z], r), ball([c.x + r * 0.5, c.y, c.z], r * 0.56)),
      tone: () => f.eye.outer,
      chart: (p) => {
        const d = p.clone().sub(c).normalize()
        const reach = Math.acos(clamp(d.x, -1, 1)) / (iris * Math.max(1e-5, Math.hypot(d.y, d.z)))
        return [d.z * reach, d.y * reach]
      },
    })
    const lid = new Mesh()
    const shellR = r + 0.0016
    const edge = Math.asin(clamp((f.eye.tall + 0.0018) / shellR, -1, 1)) + 0.1
    lattice(lid, 14, 26, (u, v) => {
      const across = mix(-1.32, 1.32, u)
      const a = mix(edge, edge + 1.7, v)
      return c.clone().add(v3(Math.cos(a) * Math.cos(across), Math.sin(a) * Math.cos(across), Math.sin(across)).multiplyScalar(shellR))
    }, (_, v) => blend(blend(f.skin, f.eye.shadow, 0.6), hex('3a1c16'), smooth(0.12, 0, v)), false)
    model.mesh(lid, Kind.Skin, only(sided(Bone.LidLeft, side)))
    if (f.eye.lash) {
      const lash = new Mesh()
      const path = Array.from({ length: 15 }, (_, i) => {
        const z = mix(-0.94, 1, i / 14) * half + eye.z
        const y = upper(z) - 0.0006
        const x = eye.x + Math.sqrt(Math.max(0, (r + 0.004) ** 2 - (y - eye.y) ** 2 - (z - eye.z) ** 2))
        return v3(x + 0.0006, y, side * z)
      })
      lash.tube(path, path.map((_, i) => 0.0011 * f.eye.lash * mix(0.5, 1.5, i / 14)), 5, () => hex('1a0d0e'), { cap: true })
      for (let i = 4; i < 15; i++) {
        const t = i / 14
        const root = path[i]
        const out = v3(0.7, 0.75, side * mix(-0.2, 1.5, t)).normalize()
        const long = 0.0085 * f.eye.lash * mix(0.5, 1.25, t)
        strand(lash, [root, root.clone().addScaledVector(out, long * 0.5).add(v3(0.001, -0.0005, 0)), root.clone().addScaledVector(out, long).add(v3(0, 0.0016, 0))], 0.00095 * f.eye.lash, 4, () => hex('1a0d0e'), 0.5)
      }
      model.mesh(lash, Kind.Hair, only(sided(Bone.LidLeft, side)))
    }
    const tuft = new Mesh()
    const b = f.brow
    for (let i = 0; i < b.count; i++) {
      const q = i / (b.count - 1)
      const row = ((i * 7) % 5) / 4 - 0.5
      const z = mix(0.011, 0.064 * f.width, q)
      const y = 0.037 + b.high + b.arch * Math.sin(q * 2.5) + b.slant * (q - 0.4) + row * 0.0065 * b.thick
      const root = v3(reach(y, z) + 0.0015, y, side * z)
      const long = 0.017 * b.long * mix(0.8, 1.15, ((i * 13) % 7) / 6)
      const path = spline([root, root.clone().add(v3(0.0045, 0.002 + row * 0.002, side * long * 0.42)), root.clone().add(v3(0.0002 - 0.006 * q, -0.0015 - 0.005 * q, side * long))], 6)
      const warm = 0.7 + 0.5 * (((i * 31) % 11) / 10)
      strand(tuft, path, 0.0024 * b.thick, 4, (t) => dye(b.hair, warm * mix(0.75, 1.1, t)), 0.4)
    }
    model.mesh(tuft, Kind.Hair, only(sided(Bone.BrowLeft, side)))
  }
  if (f.glasses) {
    const wire = new Mesh()
    const brass = hex('d9a349')
    for (const side of [1, -1]) {
      const c = v3(eye.x + r + 0.011, eye.y - 0.003, side * (eye.z + 0.001))
      const path = Array.from({ length: 41 }, (_, i) => {
        const a = (i / 40) * TAU
        return c.clone().add(v3(-0.009 * ((Math.cos(a) + 1) / 2) ** 2, 0.0245 * Math.sin(a), side * 0.0265 * Math.cos(a)))
      })
      wire.tube(path, path.map(() => 0.00135), 7, () => brass)
      const arm = spline([c.clone().add(v3(-0.009, 0.003, side * 0.0265)), v3(0.06, 0.013, side * 0.094 * f.width), v3(-0.012, 0.014, side * 0.1 * f.width)], 10)
      wire.tube(arm, arm.map(() => 0.00125), 6, () => brass)
    }
    const nosepiece = spline([v3(eye.x + r + 0.0105, eye.y + 0.003, -eye.z + 0.026), v3(tip.x - 0.004, eye.y + 0.0045, 0), v3(eye.x + r + 0.0105, eye.y + 0.003, eye.z - 0.026)], 12)
    wire.tube(nosepiece, nosepiece.map(() => 0.0014), 7, () => brass)
    model.mesh(wire, Kind.Metal, only(Bone.Head))
  }
}
