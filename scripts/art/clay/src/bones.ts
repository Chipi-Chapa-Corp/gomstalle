export enum Bone {
  Torso,
  Head,
  Hat,
  BrowLeft,
  BrowRight,
  ArmLeft,
  ArmRight,
  ForeLeft,
  ForeRight,
  HandLeft,
  HandRight,
  TipLeft,
  TipRight,
  ThighLeft,
  ThighRight,
  ShinLeft,
  ShinRight,
  BootLeft,
  BootRight,
  Strand,
}

export const sided = (left: Bone, z: number): Bone => left + (z > 0 ? 1 : 0)
