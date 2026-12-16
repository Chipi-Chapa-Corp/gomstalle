import { Vector3 } from 'three'
import { Bone } from './bones'
import { ball, carve, egg, limb, melt, press, slab, type Field } from './field'
import { grain } from './face'
import { fur } from './hair'
import { blend, dye, hex, Mesh, TAU, v3, type Rgb } from './mesh'
import { Kind, only, type Grip, type Model } from './model'
import { clamp, mix, perlin, seeded, smooth } from './random'
import { lattice, ring, shell, spline, strand } from './sheet'

const ochre = hex('c9933c')
const hide = hex('6e4327')
const brass = hex('d9a349')
const cream = hex('e6d8b8')

function nearest(spine: Vector3[], p: Vector3): number {
  let best = 1e9
  let at = 0
  spine.forEach((q, i) => {
    const d = q.distanceToSquared(p)
    if (d < best) {
      best = d
      at = i
    }
  })
  return at / (spine.length - 1)
}

export interface Cone {
  spine: [number, number, number][]
  base: number
  belly: number
  crumple: number
  brim: number
  droop: number
  wave: number
  felt: Rgb
  worn: Rgb
  band: Rgb
  thread: Rgb
  badge: 'buckle' | 'moon'
  patch: boolean
}

export function cone(model: Model, h: Cone) {
  const base = v3(-0.014, 0.068, 0)
  const spine = spline(h.spine.map(([x, y, z]) => v3(x, y, z).add(base)), 64)
  const wide = (v: number) => mix(h.base, 0.0075, smooth(-0.06, 1.02, v) ** h.belly) * (1 + 0.045 * Math.sin(v * 9))
  const hold: Grip = (p) => {
    const s = nearest(spine, p)
    const a = smooth(0.2, 0.5, s)
    const b = smooth(0.52, 0.85, s)
    return [[Bone.HatLow, 1 - a], [Bone.HatMid, a * (1 - b)], [Bone.HatTip, a * b]]
  }
  const frame = (v: number) => {
    const s = clamp(v) * 64
    const k = Math.min(63, Math.floor(s))
    const p = spine[k].clone().lerp(spine[k + 1], s - k)
    const d = spine[Math.min(64, k + 2)].clone().sub(spine[Math.max(0, k - 1)]).normalize()
    const z = v3(0, 0, 1).addScaledVector(d, -d.z).normalize()
    return { p, x: d.clone().cross(z).normalize().negate(), z }
  }
  const round = (v: number, a: number, lift: number) => {
    const { p, x, z } = frame(v)
    const inside = Math.max(0, -Math.cos(a - 0.2))
    const crumple = h.crumple * smooth(0.14, 0.3, v) * smooth(1, 0.8, v) * (Math.sin(v * 46 + 1.6 * Math.sin(a + v * 5)) * (0.35 + 0.65 * inside) + 0.7 * Math.sin(v * 23 - 2 * Math.cos(a * 2 + 1)))
    const dent = 0.016 * Math.exp(-(((v - 0.22) / 0.07) ** 2) - (Math.sin((a - 1.1) / 2) / 0.3) ** 2) + 0.013 * Math.exp(-(((v - 0.32) / 0.06) ** 2) - (Math.sin((a + 1.9) / 2) / 0.35) ** 2)
    const soft = 0.004 * perlin(Math.cos(a) * 2 + 7, Math.sin(a) * 2 + v * 9, 256, 31)
    const r = wide(v) + crumple * clamp(wide(v) / 0.07) - dent + soft + lift
    return p.clone().addScaledVector(x, r * Math.cos(a)).addScaledVector(z, r * Math.sin(a) * 1.02)
  }
  const crown = new Mesh()
  const seams = lattice(
    crown, 104, 76, (u, v) => round(v, u * TAU, 0),
    (u, v) => {
      const a = u * TAU
      const patched = h.patch && Math.hypot((a - 0.5) * 0.09, (v - 0.36) * 0.3) < 0.04
      const c = patched ? blend(h.worn, hex('c27a3a'), 0.5) : blend(h.felt, h.worn, 0.45 * smooth(0.45, 1, v) + 0.3 * clamp(perlin(u * 7, v * 9, 256, 33) + 0.2))
      return dye(c, 0.84 + 0.28 * perlin(Math.cos(a) * 3 + 9, v * 14 + Math.sin(a) * 3, 256, 32))
    },
    true,
  )
  model.mesh(crown, Kind.Felt, hold, seams)
  const stitches = new Mesh()
  const sew = (va: number, ua: number, vb: number, ub: number) => {
    const path = Array.from({ length: 7 }, (_, i) => round(mix(va, vb, i / 6), mix(ua, ub, i / 6), 0.0012 + 0.0018 * Math.sin((i / 6) * Math.PI)))
    stitches.tube(path, path.map(() => 0.0019), 5, () => h.thread, { cap: true })
  }
  for (let i = 0; i < 26; i++) sew(0.16 + i * 0.027, Math.PI + 0.06 - 0.02 * i / 26, 0.172 + i * 0.027, Math.PI - 0.06 + 0.02 * i / 26)
  if (h.patch)
    for (let i = 0; i < 18; i++) {
      const b = (i / 18) * TAU
      const at = (k: number): [number, number] => [0.36 + (Math.sin(b) * 0.04 * k) / 0.3, 0.5 + (Math.cos(b) * 0.04 * k) / 0.09]
      sew(...at(0.84), ...at(1.14))
    }
  model.mesh(stitches, Kind.Wool, hold)
  const outer = (a: number) => h.brim + 0.011 * Math.sin(3 * a + 0.6) + 0.006 * Math.sin(7 * a)
  const floppy = (a: number, r: number) => {
    const q = clamp((r - h.base * 0.96) / (h.brim - h.base * 0.96))
    const forward = Math.cos(a)
    return 0.014 * q + q * q * (0.052 * Math.max(0, forward) ** 1.5 - h.droop + 0.016 * forward - h.wave * (0.022 * Math.cos(2 * a + 0.9) + 0.014 * Math.sin(3 * a + 1.9))) + 0.003 * h.wave * Math.sin(11 * a) * q * q
  }
  const brim = new Mesh()
  const rolled = shell(
    brim, 20, 132,
    (u, v) => {
      const a = u * TAU
      const r = mix(h.base * 0.88, outer(a), v)
      return v3(base.x + r * Math.cos(a), base.y + 0.004 + floppy(a, r) + 0.0016 * perlin(Math.cos(a) * r * 30 + 5, Math.sin(a) * r * 30, 256, 35), r * Math.sin(a))
    },
    0.0075,
    (u, v, inner) => {
      const stitch = Math.abs(v - 0.9) < 0.024 && (u * 96) % 1 < 0.6
      const worn = smooth(0.88, 1, v) * 0.5 + 0.35 * clamp(perlin(Math.cos(u * TAU) * 4 + 3, Math.sin(u * TAU) * 4 + v * 3, 256, 34) + 0.1)
      return stitch ? h.thread : dye(blend(h.felt, h.worn, worn), (inner ? 0.72 : 1) * (0.88 + 0.2 * perlin(Math.cos(u * TAU) * 9 + 9, Math.sin(u * TAU) * 9 + v * 5, 256, 36)))
    },
    true,
  )
  model.mesh(brim, Kind.Felt, only(Bone.HatLow), rolled)
  const strap = new Mesh()
  const loop = lattice(
    strap, 12, 76,
    (u, v) => {
      const a = u * TAU
      const b = v * TAU
      return round(0.085 + 0.036 * Math.sign(Math.sin(b)) * Math.abs(Math.sin(b)) ** 0.5, a, 0.0032 + 0.0026 * Math.sign(Math.cos(b)) * Math.abs(Math.cos(b)) ** 0.5)
    },
    (u, v) => dye(Math.abs(Math.sin(v * TAU)) > 0.72 && (u * 84) % 1 < 0.55 && Math.cos(v * TAU) > 0 ? h.thread : h.band, 0.85 + 0.2 * perlin(u * 40, v * 3, 256, 39)),
    true,
  )
  model.mesh(strap, Kind.Leather, only(Bone.HatLow), loop)
  const trim = new Mesh()
  const turn = h.badge === 'moon' ? 0.0 : -0.75
  const c = round(0.085, turn, 0.0075)
  const out = v3(Math.cos(turn), 0.1, Math.sin(turn)).normalize()
  const across = v3(0, 1, 0).cross(out).normalize()
  const up = out.clone().cross(across)
  if (h.badge === 'buckle') {
    trim.tube(ring(c, across.clone().multiplyScalar(0.0205), up.clone().multiplyScalar(0.0185), 28, 5), Array.from({ length: 29 }, () => 0.0034), 8, () => brass)
    trim.tube([c.clone().addScaledVector(across, -0.02), c.clone().addScaledVector(across, 0.021)], [0.0026, 0.0021], 6, () => brass)
    model.mesh(trim, Kind.Metal, only(Bone.HatLow))
  } else {
    const moon: Field = (x, y, z) => {
      const p = v3(x, y, z).sub(c)
      const [a, b, t] = [p.dot(across), p.dot(up), p.dot(out)]
      return Math.max(Math.hypot(a, b) - 0.024, 0.0195 - Math.hypot(a - 0.0095, b - 0.004), Math.abs(t) - 0.0034) * 0.9
    }
    model.lump({ lo: [c.x - 0.03, c.y - 0.03, c.z - 0.03], hi: [c.x + 0.03, c.y + 0.03, c.z + 0.03], cell: 0.0017, field: moon, kind: Kind.Metal, hold: only(Bone.HatLow), tone: () => hex('e6bf62') })
    const gem = c.clone().addScaledVector(across, 0.008).addScaledVector(out, 0.001)
    model.lump({ lo: [gem.x - 0.012, gem.y - 0.012, gem.z - 0.012], hi: [gem.x + 0.012, gem.y + 0.012, gem.z + 0.012], cell: 0.0015, field: ball([gem.x, gem.y, gem.z], 0.0062), kind: Kind.Eye, hold: only(Bone.HatLow), tone: () => hex('58c7c0') })
  }
}

export function charms(model: Model) {
  const at = v3(-0.014 + 0.112 * Math.cos(2.0), 0.094, 0.112 * Math.sin(2.0))
  for (const [dx, dy, dz, size] of [[0, 0, 0, 1.15], [0.026, -0.004, 0.008, 0.75], [-0.022, -0.004, -0.002, 0.6]] as const) {
    const foot = at.clone().add(v3(dx, dy - 0.016, dz))
    const lean = v3(-0.28, 1, 0.5).normalize()
    const top = foot.clone().addScaledVector(lean, 0.036 * size)
    const cap: Field = (x, y, z) => {
      const p = v3(x, y, z).sub(top)
      const h = p.dot(lean)
      const q = p.addScaledVector(lean, -h).length()
      return Math.max(Math.hypot(q, (h + 0.004 * size) * 1.25) - 0.022 * size, -h - 0.002 + 0.1 * q) * 0.8
    }
    const stem = limb([foot.x, foot.y, foot.z], [top.x, top.y, top.z], 0.0055 * size, 0.0045 * size)
    const box = 0.05 * size
    model.lump({
      lo: [top.x - box, top.y - box, top.z - box], hi: [top.x + box, top.y + box, top.z + box], cell: 0.002, kind: Kind.Skin, hold: only(Bone.HatLow), field: melt(0.002, cap, stem),
      tone: (p) => {
        if (stem(p.x, p.y, p.z) < 0.001) return cream
        const q = p.clone().sub(top).normalize()
        return Math.sin(q.x * 11 + size * 9) * Math.sin(q.z * 12 + 2) * Math.sin(q.y * 8 + 1) > 0.34 ? hex('f0e6d0') : hex('d8862c')
      },
    })
  }
  const sprig = new Mesh()
  const stalk = spline([at.clone().add(v3(-0.028, -0.012, -0.006)), at.clone().add(v3(-0.048, 0.04, 0.004)), at.clone().add(v3(-0.086, 0.074, 0.002))], 20)
  sprig.tube(stalk, stalk.map((_, i) => mix(0.0022, 0.0009, i / 20)), 5, () => hide)
  for (let i = 2; i <= 20; i++)
    for (let k = 0; k < 7; k++) {
      const a = k * 2.4 + i
      const out = v3(Math.cos(a), 0.65, Math.sin(a)).normalize()
      strand(sprig, [stalk[i], stalk[i].clone().addScaledVector(out, 0.01), stalk[i].clone().addScaledVector(out, 0.02).add(v3(0, 0.002, 0))], 0.0013, 4, (t) => dye(blend(hex('2f5a34'), hex('7da55a'), t), 0.95), 0.5)
    }
  model.mesh(sprig, Kind.Hair, only(Bone.HatLow))
}

export function beanie(model: Model, wool: Rgb, pale: Rgb) {
  const dome = (u: number, v: number) => {
    const a = u * TAU
    const t = v * 1.5
    const slouch = smooth(0.5, 1, v) * 0.018
    const r = 0.115 * Math.cos(t) ** 0.66 * (1 + 0.01 * Math.sin(a * 5 + v * 6))
    return v3(-0.012 + r * Math.cos(a) - slouch, 0.062 + 0.128 * Math.sin(t) ** 0.94, r * Math.sin(a) * 1.0)
  }
  const diamond = (u: number, v: number) => {
    const s = ((u * 12) % 1) * 2 - 1
    const t = (v - 0.36) / 0.14
    const d = Math.abs(Math.abs(s) + Math.abs(t) - 0.82)
    return Math.abs(t) < 1 && (d < 0.17 || Math.abs(s) + Math.abs(t) < 0.24)
  }
  const m = new Mesh()
  const seams = lattice(m, 74, 144, dome, (u, v) => {
    const stripe = Math.abs(v - 0.185) < 0.014 || Math.abs(v - 0.535) < 0.014 || (Math.abs(v - 0.6) < 0.016 && (u * 36) % 1 < 0.5)
    return dye(diamond(u, v) || stripe ? pale : wool, 0.96)
  }, true, [44, 24])
  const hold: Grip = (p) => {
    const a = smooth(0.12, 0.19, p.y)
    return [[Bone.HatLow, 1 - a], [Bone.HatMid, a]]
  }
  model.mesh(m, Kind.Knit, hold, seams)
  const cuff = new Mesh()
  const loop = lattice(cuff, 20, 150, (u, v) => {
    const a = u * TAU
    const b = v * TAU
    const rib = 0.003 * Math.abs(Math.sin(a * 27))
    const r = 0.1185 + (0.0105 + rib) * Math.sign(Math.cos(b)) * Math.abs(Math.cos(b)) ** 0.6
    return v3(-0.012 + r * Math.cos(a), 0.065 + 0.026 * Math.sin(b) + 0.005 * Math.cos(a), r * Math.sin(a))
  }, (u) => dye(wool, 0.86 + 0.2 * Math.abs(Math.sin(u * TAU * 27))), true, [54, 12])
  model.mesh(cuff, Kind.Knit, only(Bone.HatLow), loop)
  const top = dome(0, 1).clone().add(v3(0.004, 0.026, 0))
  const pom = new Mesh()
  const r = seeded(71)
  fur(pom, (u, v) => {
    const y = 1 - 2 * v
    const a = u * TAU
    const n = v3(Math.sqrt(1 - y * y) * Math.cos(a), y, Math.sqrt(1 - y * y) * Math.sin(a))
    return { p: top.clone().addScaledVector(n, 0.018), n }
  }, 560, 0.021, 0.0034, 0.1, [pale, hex('f6ecd6')], r)
  model.mesh(pom, Kind.Fur, only(Bone.HatTip))
  model.lump({ lo: [top.x - 0.03, top.y - 0.03, top.z - 0.03], hi: [top.x + 0.03, top.y + 0.03, top.z + 0.03], cell: 0.005, field: ball([top.x, top.y, top.z], 0.024), kind: Kind.Fur, hold: only(Bone.HatTip), tone: () => dye(pale, 0.6) })
}

export function archer(model: Model, felt: Rgb, worn: Rgb) {
  const crown: Field = press(
    melt(0.03, egg([-0.022, 0.092, 0], [0.12, 0.074, 0.112]), egg([-0.07, 0.126, 0], [0.056, 0.04, 0.056])),
    (x, y, z) => 0.0075 * Math.exp(-((z / 0.018) ** 2)) * smooth(0.11, 0.15, y) + 0.0022 * Math.sin(x * 60 + Math.abs(z) * 40) * smooth(0.1, 0.15, y),
  )
  model.lump({
    lo: [-0.16, 0.05, -0.135], hi: [0.12, 0.195, 0.135], cell: 0.0044, kind: Kind.Felt, hold: only(Bone.HatLow),
    field: (x, y, z) => Math.max(crown(x, y, z), 0.058 - y),
    tone: (p) => dye(blend(felt, worn, clamp(0.3 + 0.5 * grain(p, 22, 8))), 0.9 + 0.18 * grain(p, 40, 9)),
  })
  const brim = new Mesh()
  const seams = shell(
    brim, 18, 132,
    (u, v) => {
      const a = -u * TAU
      const front = Math.max(0, Math.cos(a))
      const beak = front ** 5
      const foldUp = mix(1, 0.12, beak)
      const r = 0.117 + 0.004 * v + beak * 0.092 * v + 0.026 * (1 - foldUp) * v
      const flare = v * (0.01 + 0.01 * Math.sin(a * 3 + 0.8))
      return v3(-0.018 + (r + flare) * Math.cos(a) * 1.03, 0.066 + 0.058 * v * foldUp - 0.016 * beak * v + 0.006 * Math.sin(a * 4) * v, (r + flare) * Math.sin(a) * (1 - 0.18 * beak * v) * 0.98)
    },
    0.0068,
    (u, v, inner) => (Math.abs(v - 0.9) < 0.026 && (u * 92) % 1 < 0.58 ? ochre : dye(blend(felt, worn, (inner ? 0.2 : 0.55) + 0.4 * perlin(u * 30, v * 4, 256, 12)), 0.94)),
    true,
  )
  model.mesh(brim, Kind.Felt, only(Bone.HatLow), seams)
  const cord = new Mesh()
  for (const s of [0, 1]) {
    const path = Array.from({ length: 121 }, (_, i) => {
      const a = (i / 120) * TAU
      const b = a * 26 + s * Math.PI
      return v3(-0.02 + (0.119 + 0.003 * Math.cos(b)) * Math.cos(a) * 1.02, 0.093 + 0.0032 * Math.sin(b), (0.119 + 0.003 * Math.cos(b)) * Math.sin(a) * 0.95)
    })
    cord.tube(path, path.map(() => 0.0031), 5, () => (s ? ochre : hide))
  }
  model.mesh(cord, Kind.Wool, only(Bone.HatLow))
  const plume = new Mesh()
  const root = v3(-0.02, 0.09, 0.122)
  const quill = spline([root, root.clone().add(v3(-0.034, 0.066, 0.018)), root.clone().add(v3(-0.098, 0.13, 0.022)), root.clone().add(v3(-0.19, 0.15, 0.012))], 40)
  plume.tube(quill, quill.map((_, i) => mix(0.0027, 0.0007, i / 40)), 6, () => hex('efe0bd'))
  const r = seeded(77)
  for (let i = 5; i < 40; i++)
    for (const s of [1, -1])
      for (let k = 0; k < 3; k++) {
        const t = (i + k / 3) / 40
        const p = quill[i].clone().lerp(quill[Math.min(40, i + 1)], k / 3)
        const d = quill[Math.min(40, i + 1)].clone().sub(quill[i - 1]).normalize()
        const n = d.clone().cross(v3(0, 0, 1)).normalize()
        const long = 0.04 * Math.sin(Math.PI * clamp(0.1 + 0.92 * t)) ** 0.55 * (s > 0 ? 1 : 0.74) * (r() < 0.05 ? 0.5 : 1)
        const end = p.clone().addScaledVector(n, s * long * 0.78).addScaledVector(d, long * 0.85).add(v3(0, 0, 0.006 * Math.sin(t * 9)))
        const tint = blend(hex('a52a1c'), hex('e0602c'), clamp(t + 0.3 * r()))
        strand(plume, [p, p.clone().lerp(end, 0.5).add(v3(0, 0, 0.002)), end], 0.0024, 4, (q) => dye(tint, 0.75 + 0.45 * q), 0.4)
      }
  model.mesh(plume, Kind.Hair, (p) => {
    const a = smooth(0.1, 0.2, p.y)
    return [[Bone.HatLow, 1 - a], [Bone.HatMid, a]]
  })
  const pin = v3(0.0, 0.094, 0.117)
  model.lump({ lo: [pin.x - 0.022, pin.y - 0.022, pin.z - 0.014], hi: [pin.x + 0.022, pin.y + 0.022, pin.z + 0.018], cell: 0.0018, kind: Kind.Metal, hold: only(Bone.HatLow), tone: (p) => (Math.hypot(p.x - pin.x, p.y - pin.y) < 0.0085 ? hex('8c2f24') : brass), field: melt(0.002, egg([pin.x, pin.y, pin.z], [0.0155, 0.0155, 0.005]), ball([pin.x, pin.y, pin.z + 0.003], 0.0075)) })
}

export function trapper(model: Model, leather: Rgb, pelt: [Rgb, Rgb]) {
  const r = seeded(133)
  const shape: Field = press(
    (x, y, z) => {
      const q = Math.hypot((x + 0.014) / 1.0, z / 0.98)
      return carve(0.026, (px, py) => px - 0.117 - 0.009 * smooth(0.06, 0.13, py), (_, py) => 0.157 - 1.6 * q * q - py)(q, y, 0)
    },
    (x, y, z) => 0.004 * Math.exp(-((Math.sin(2 * Math.atan2(z, x + 0.014)) / 0.11) ** 2)) + 0.0022 * Math.sin(y * 130 + 3 * Math.atan2(z, x)),
  )
  model.lump({
    lo: [-0.16, 0.035, -0.145], hi: [0.13, 0.19, 0.145], cell: 0.0046, kind: Kind.Leather, hold: only(Bone.HatLow), field: (x, y, z) => Math.max(shape(x, y, z), 0.04 - y) * 0.9,
    tone: (p) => {
      const seam = Math.abs(Math.abs(Math.sin(2 * Math.atan2(p.z, p.x + 0.014))) - 0.13) < 0.02 && Math.sin(p.y * 700 + Math.hypot(p.x, p.z) * 700) > 0
      return seam ? ochre : dye(blend(leather, hex('a5713f'), clamp(0.4 + 0.6 * grain(p, 16, 11))), 0.9)
    },
  })
  const pad = (center: Vector3, out: Vector3, up: Vector3, w: number, t: number, thick: number, bend: number, hold: Grip, count: number) => {
    const across = up.clone().cross(out).normalize()
    const at = (a: number, b: number, lift: number) => center.clone().addScaledVector(across, a * w).addScaledVector(up, b * t).addScaledVector(out, lift - bend * a * a)
    const field: Field = (x, y, z) => {
      const p = v3(x, y, z).sub(center)
      const a = p.dot(across)
      return slab([0, 0, 0], [w, t, thick], Math.min(thick * 0.95, w * 0.5))(a, p.dot(up), p.dot(out) + bend * (a / w) ** 2)
    }
    const box = Math.max(w, t) + thick + bend
    model.lump({ lo: [center.x - box, center.y - box, center.z - box], hi: [center.x + box, center.y + box, center.z + box], cell: 0.006, kind: Kind.Fur, hold, field, tone: () => dye(pelt[0], 0.55) })
    const m = new Mesh()
    fur(m, (u, v) => {
      const [a, b] = [u * 2 - 1, v * 2 - 1]
      const edge = Math.max(Math.abs(a), Math.abs(b)) ** 6
      const n = out.clone().multiplyScalar(1 - 0.6 * edge).addScaledVector(across, a * edge).addScaledVector(up, b * edge).normalize()
      return { p: at(a * 0.95, b * 0.95, thick * (1 - 0.6 * edge)), n }
    }, count, 0.021, 0.0036, 0.45, pelt, r)
    model.mesh(m, Kind.Fur, hold)
  }
  pad(v3(0.112, 0.095, 0), v3(1, 0.12, 0).normalize(), v3(-0.12, 1, 0).normalize(), 0.084, 0.039, 0.015, 0.034, only(Bone.HatLow), 900)
  for (const side of [1, -1]) {
    const c = v3(-0.016, -0.012, side * 0.121)
    const out = v3(0.1, 0.06, side).normalize()
    const up = v3(0.08, 1, -side * 0.06).normalize()
    const hold: Grip = (p) => {
      const s = smooth(0.05, -0.04, p.y) * 0.7
      return [[Bone.HatLow, 1 - s], [Bone.HatMid, s]]
    }
    const across = up.clone().cross(out).normalize()
    const flap: Field = (x, y, z) => {
      const p = v3(x, y, z).sub(c)
      const b = p.dot(up)
      return slab([0, 0, 0], [0.047, 0.078, 0.0075], 0.007)(p.dot(across) * (1 + 0.16 * smooth(0.0, -0.08, b)), b, p.dot(out) - 0.008)
    }
    model.lump({ lo: [c.x - 0.09, c.y - 0.1, c.z - 0.05], hi: [c.x + 0.09, c.y + 0.1, c.z + 0.05], cell: 0.0044, kind: Kind.Leather, hold, field: flap, tone: (p) => dye(blend(leather, hex('a5713f'), clamp(0.4 + 0.6 * grain(p, 18, 14))), 0.9) })
    const m = new Mesh()
    fur(m, (u, v) => {
      const t = u * 4
      const k = Math.floor(t)
      const s = (t - k) * 2 - 1
      const [a, b] = k === 0 ? [s, 1] : k === 1 ? [1, s] : k === 2 ? [s, -1] : [-1, s]
      const n = across.clone().multiplyScalar(a).addScaledVector(up, b).addScaledVector(out, -0.5 + v).normalize()
      return { p: c.clone().addScaledVector(across, a * 0.046 * (1 - 0.12 * smooth(0, -1, b))).addScaledVector(up, b * 0.076).addScaledVector(out, 0.004 - 0.012 * v), n }
    }, 620, 0.019, 0.0034, 0.3, pelt, r)
    model.mesh(m, Kind.Fur, hold)
    const tie = new Mesh()
    const end = c.clone().addScaledVector(up, -0.078).addScaledVector(out, 0.01)
    const cord = spline([end, end.clone().add(v3(0.004, -0.02, side * 0.004)), end.clone().add(v3(-0.002, -0.044, 0))], 10)
    tie.tube(cord, cord.map(() => 0.0026), 6, () => hide, { cap: true })
    model.mesh(tie, Kind.Leather, hold)
  }
}

export const bell = (model: Model, at: Vector3, size: number, bone: Bone) =>
  model.lump({
    lo: [at.x - 0.022 * size, at.y - 0.022 * size, at.z - 0.022 * size], hi: [at.x + 0.022 * size, at.y + 0.026 * size, at.z + 0.022 * size], cell: 0.0017, kind: Kind.Metal, hold: only(bone), tone: () => brass,
    field: carve(0.001, melt(0.003, ball([at.x, at.y, at.z], 0.0145 * size), limb([at.x, at.y + 0.012 * size, at.z], [at.x, at.y + 0.021 * size, at.z], 0.003)), slab([at.x, at.y - 0.012 * size, at.z], [0.03, 0.007 * size, 0.0016], 0.0006)),
  })
