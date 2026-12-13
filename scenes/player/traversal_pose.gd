extends RefCounted

const Traversal := CharacterMovement.Traversal

static func apply(character: CharacterBody3D, rig: CharacterRig) -> void:
	var movement: CharacterMovement = character.movement
	if movement.traversal == Traversal.NONE or character.is_dead or character.is_stunned:
		return
	var phase := movement.progress
	var weight := smoothstep(0.0, 0.18, phase) * (1.0 - smoothstep(0.78, 1.0, phase))
	match movement.traversal:
		Traversal.ROLL:
			_roll(rig, phase, weight)
		Traversal.SLIDE:
			_slide(rig, phase, weight)
		Traversal.DASH:
			_dash(rig, phase, weight)
		Traversal.VAULT:
			_vault(rig, phase, weight, rig.skeleton.to_local(movement.handhold))

static func _roll(rig: CharacterRig, phase: float, weight: float) -> void:
	var spin := Basis(Vector3.RIGHT, TAU * smoothstep(0.03, 0.97, phase))
	var center := Vector3(0.0, 0.60, 0.0)
	rig.shift(center + spin * Vector3(0.0, -0.22, -0.28), spin.get_euler(), weight)
	rig.orient(rig.spine, (spin * Basis(Vector3.RIGHT, 0.61)).get_rotation_quaternion(), weight)
	rig.orient(rig.chest, (spin * Basis(Vector3.RIGHT, 1.11)).get_rotation_quaternion(), weight)
	rig.orient(rig.head, (spin * Basis(Vector3.RIGHT, 2.45)).get_rotation_quaternion(), weight)
	for side: CharacterRig.Limbs in [rig.left, rig.right]:
		rig.aim(side.thigh, spin * Vector3(side.sign * 0.32, 0.29, 1.0), weight)
		rig.aim(side.shin, spin * Vector3(0.0, -1.0, -0.55), weight)
		rig.aim(side.arm, spin * Vector3(side.sign * 0.54, -0.68, 0.32), weight)
		rig.aim(side.forearm, spin * Vector3(-side.sign * 0.84, -0.36, -0.48), weight)

static func _slide(rig: CharacterRig, phase: float, weight: float) -> void:
	var bank := sin(phase * PI)
	rig.shift(Vector3(0.0, 0.098, -0.062), Vector3(-0.2, 0.36, 0.18), weight)
	rig.plant(rig.left, Vector3(0.26, 0.155, 0.29), 0.60, weight)
	rig.plant(rig.right, Vector3(-0.29, 0.14, -0.30), -0.68, weight)
	rig.orient(rig.spine, Quaternion.from_euler(Vector3(-0.70, 0.4, 0.42)), weight)
	rig.orient(rig.chest, Quaternion.from_euler(Vector3(-0.81, 0.56, 0.57 + 0.24 * bank)), weight)
	rig.orient(rig.head, Quaternion.from_euler(Vector3(-0.15, -0.36, 0.22)), weight)
	rig.aim(rig.left.arm, Vector3(0.36, -0.27, 0.96), weight)
	rig.aim(rig.left.forearm, Vector3(-0.39, 0.52, 1.0), weight)
	rig.reach(rig.right, Vector3(-0.57, 0.075, -0.23 - bank * 0.12), Vector3.LEFT, Basis(Vector3.RIGHT, 1.76), weight)

static func _dash(rig: CharacterRig, phase: float, weight: float) -> void:
	var lift := sin(PI * phase)
	rig.shift(Vector3(0.0, 0.32, -0.33), Vector3(1.47, 0.0, -0.2), weight)
	rig.orient(rig.spine, Quaternion.from_euler(Vector3(1.5, 0.0, -0.25)), weight)
	rig.orient(rig.chest, Quaternion.from_euler(Vector3(1.37, 0.05, -0.24)), weight)
	rig.orient(rig.head, Quaternion.from_euler(Vector3(0.31, 0.04, -0.12)), weight)
	for side: CharacterRig.Limbs in [rig.left, rig.right]:
		rig.aim(side.thigh, Vector3(side.sign * 0.31, 0.16 * side.sign, -1.0), weight)
		rig.aim(side.shin, Vector3(0.0, 0.34 + 0.43 * lift, -1.0), weight)
		rig.aim(side.arm, Vector3(side.sign * (0.42 + 0.49 * lift), -0.29, -1.0), weight)
		rig.aim(side.forearm, Vector3(side.sign * 0.16, 0.08, -1.0), weight)

static func _vault(rig: CharacterRig, phase: float, weight: float, contact: Vector3) -> void:
	var kick := smoothstep(0.17, 0.81, phase)
	rig.shift(Vector3(0.48, 0.165, 0.14 - 0.36 * kick), Vector3(0.38, -0.68, 0.76), weight)
	rig.orient(rig.spine, Quaternion.from_euler(Vector3(0.93, -0.37, 1.1)), weight)
	rig.orient(rig.chest, Quaternion.from_euler(Vector3(0.65, -0.32, 0.95)), weight)
	rig.orient(rig.head, Quaternion.from_euler(Vector3(0.13, 0.0, 0.45)), weight)
	rig.aim(rig.left.thigh, Vector3(0.92, 0.21, 0.12 + kick), weight)
	rig.aim(rig.left.shin, Vector3(0.57, -0.61, -0.6 + 1.45 * kick), weight)
	rig.aim(rig.right.thigh, Vector3(0.73, 0.08, 0.87), weight)
	rig.aim(rig.right.shin, Vector3(0.4, -0.4, -0.94), weight)
	rig.aim(rig.left.arm, Vector3(0.79, 0.37, 0.62 - kick), weight)
	rig.aim(rig.left.forearm, Vector3(0.45, 0.49, 0.95), weight)
	rig.reach(rig.right, contact + Vector3(-0.14, 0.095, -0.08), Vector3.LEFT, Basis(Vector3.RIGHT, 1.7), weight)
