extends Node3D

const Figure := preload("figure.gd")
const Bone := Figure.Bone
const FOLK: Array[StringName] = [&"redcap", &"bluecap", &"scout", &"trapper", &"witch"]
const WARDROBE := "res://scenes/dawn/gnomes/folk/%s.res"
const HOLDERS := [Vector3(-10.0, 6.6, -12.0), Vector3(10.0, 6.6, -12.0)]
const SPOOL := Vector3(0, 6.2, -14.1)
const RELEASE := [0.34, 0.645]
const CAST := Vector3(0.245, 0.46, 0.198)
const GRIPS := [Vector3(2.45, -10.84, 0.65), Vector3(-2.45, -10.84, 0.65)]
const TEMPER := [
	Vector3(-0.15, 0.16, 0.33), Vector3(-0.23, 0.52, 0.67), Vector3(-0.18, -0.46, 0.54), Vector3(0.0, -0.09, 0.02), Vector3(-0.066, 0.45, 0.29)
]
const MANNERS := [Vector3(0.82, 0.72, 1.3), Vector3(1.21, 1.25, 0.8), Vector3(1.07, 1.1, 1.0), Vector3(0.86, 0.95, 1.4), Vector3(0.94, 0.82, 1.1)]
const EMOTES := [
	[&"rock", &"bow", &"warm", &"look"],
	[&"wave", &"stretch", &"tap", &"look"],
	[&"wave", &"hips", &"rock", &"stretch"],
	[&"hips", &"stretch", &"warm", &"tap"],
	[&"bow", &"look", &"hips", &"warm"],
]
const CHEERS := [&"pump", &"leap", &"clap", &"stomp", &"salute"]
const RESTS := [&"hang", &"hang", &"hang", &"thumbs", &"hang"]
const SPELLS := [7.3, 6.1, 6.7, 8.4, 7.7]
const PIVOT := Vector3(0, 0.0, 0.13)

enum Mood { SHUT, FOCUS, STARTLE, CHEEK, FRIGHT, SMILE, STRAIN }

var frame: Node3D
var figure: Vector3
var figured := Figure.new()
var visage := MeshInstance3D.new()
var torso := Node3D.new()
var head := Node3D.new()
var hat := Node3D.new()
var cape := Node3D.new()
var gaze := Vector4(0, 0, 1, 0)
var mood := Vector3.ZERO
var brows: Array[Node3D] = []
var arms: Array[Node3D] = []
var elbows: Array[Node3D] = []
var knuckles: Array[Node3D] = []
var braids: Array[Node3D] = []
var thighs: Array[Node3D] = []
var shins: Array[Node3D] = []
var boots: Array[Node3D] = []
var age := 0.0
var stride := 0.0
var stride_scale: float
var pace := 0.0
var sneaking := 0.0
var dashing := 0.0
var jumping := 0.0
var reaching := 0.0
var trapped := 0.0
var cheering := 0.0
var lounging := 0.0
var resting := 0.0
var caging := 0.0
var dazing := 0.0
var manner: Vector3
var variant: int
var sway := Vector3.ZERO
var drag := Vector2.ZERO
var sway_speed := Vector3.ZERO
var footing: Array[Vector3] = [Vector3.INF, Vector3.INF]
var slips: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var prints: Array[Vector3] = [Vector3.INF, Vector3.INF]
var catches := Vector2.ZERO
var _crown := Vector3.INF
var _crown_speed := Vector3.ZERO
var _drawn := false


static func make_hat(index: int) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = load(WARDROBE % (FOLK[index] + "_hat"))
	piece.material_override = Figure.cloth
	piece.scale = Vector3.ONE * 0.01
	return piece


func setup(index: int) -> void:
	variant = index
	manner = MANNERS[index]
	var offset := get_index() - index
	age = index * 2.371 + offset * 1.317
	frame = Node3D.new()
	add_child(frame)
	var breadth: float = [1.05, 1.0, 0.95, 1.13, 0.95][index]
	var height: float = [0.995, 0.964, 1.021, 1.045, 1.015][index]
	figure = 0.01 * Vector3(breadth, height, breadth)
	frame.scale = figure
	stride_scale = 1.0 / figure.z
	stride = fposmod(index * 0.382 + offset * 0.219, 1.0)
	frame.add_child(figured)
	figured.wear(load(WARDROBE % FOLK[index]))
	_joint(frame, torso, Bone.TORSO, Bone.TORSO)
	_joint(torso, cape, Bone.TORSO, Bone.CAPE)
	_joint(torso, head, Bone.TORSO, Bone.HEAD)
	_joint(head, hat, Bone.HEAD, Bone.HAT_LOW)
	visage.mesh = load(WARDROBE % (FOLK[index] + "_face"))
	visage.material_override = Figure.cloth
	visage.set_instance_shader_parameter(&"identity", index)
	head.add_child(visage)
	for slot in 2:
		brows.append(_joint(head, Node3D.new(), Bone.HEAD, Bone.BROW + slot))
		braids.append(_joint(head, Node3D.new(), Bone.HEAD, Bone.BRAID + slot))
		arms.append(_joint(torso, Node3D.new(), Bone.TORSO, Bone.ARM + slot))
		elbows.append(_joint(arms[slot], Node3D.new(), Bone.ARM + slot, Bone.FORE + slot))
		knuckles.append(_joint(elbows[slot], Node3D.new(), Bone.FORE + slot, Bone.HAND + slot))
		thighs.append(_joint(frame, Node3D.new(), Bone.THIGH + slot, Bone.THIGH + slot))
		shins.append(_joint(frame, Node3D.new(), Bone.SHIN + slot, Bone.SHIN + slot))
		boots.append(_joint(frame, Node3D.new(), Bone.BOOT + slot, Bone.BOOT + slot))
	animate(0.0, 0.0, &"idle", 0.0)
	_flesh()


func _joint(parent: Node3D, pivot: Node3D, from: int, to: int) -> Node3D:
	pivot.position = figured.span(from, to)
	parent.add_child(pivot)
	return pivot


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_flesh()


func _flesh() -> void:
	var home := frame.global_transform.affine_inverse()
	var chest := home * torso.global_transform
	var skull := home * head.global_transform
	figured.set_bone_pose(Bone.TORSO, chest)
	figured.set_bone_pose(Bone.HEAD, skull)
	var crown := home * hat.global_transform
	figured.set_bone_pose(Bone.HAT_LOW, crown)
	var flop := Vector3(1.5 * sway.x + 0.05 * sin(age * 1.7), 0, 1.5 * sway.z + 0.04 * sin(age * 1.3))
	crown = figured.follow(Bone.HAT_MID, crown, Bone.HAT_LOW, Basis.from_euler(flop))
	figured.follow(Bone.HAT_TIP, crown, Bone.HAT_MID, Basis.from_euler(flop * 1.7))
	var droop := clampf(-0.75 * (torso.rotation.x + head.rotation.x), -0.06, 0.9)
	figured.follow(Bone.BEARD, skull, Bone.HEAD, Basis.from_euler(Vector3(droop + 1.6 * sway.x, 0, 1.4 * sway.z - 0.6 * head.rotation.z)))
	var mantle := home * cape.global_transform
	figured.set_bone_pose(Bone.CAPE, mantle)
	figured.follow(Bone.CAPE_TIP, mantle, Bone.CAPE, Basis.from_euler(Vector3(1.4 * drag.x + sway.x, 0, drag.y + sway.z)))
	visage.set_instance_shader_parameter(&"gaze", Vector2(gaze.x, gaze.y) * 0.62)
	visage.set_blend_shape_value(Mood.SHUT, 1.0 - gaze.z)
	visage.set_blend_shape_value(Mood.FOCUS, gaze.z * gaze.w)
	visage.set_blend_shape_value(Mood.STARTLE, gaze.z * mood.x)
	visage.set_blend_shape_value(Mood.CHEEK, gaze.z * mood.y)
	visage.set_blend_shape_value(Mood.FRIGHT, mood.x)
	visage.set_blend_shape_value(Mood.SMILE, mood.y)
	visage.set_blend_shape_value(Mood.STRAIN, mood.z)
	for index in 2:
		figured.set_bone_pose(Bone.BROW + index, home * brows[index].global_transform)
		var plait := home * braids[index].global_transform
		figured.set_bone_pose(Bone.BRAID + index, plait)
		figured.follow(Bone.BRAID_TIP + index, plait, Bone.BRAID + index, Basis.from_euler(Vector3(1.8 * sway.x, 0, 1.5 * sway.z)))
		figured.set_bone_pose(Bone.ARM + index, home * arms[index].global_transform)
		figured.set_bone_pose(Bone.FORE + index, home * elbows[index].global_transform)
		var palm := home * knuckles[index].global_transform
		figured.set_bone_pose(Bone.HAND + index, palm)
		figured.follow(Bone.TIP + index, palm, Bone.HAND + index, Basis(Vector3.BACK, 1.1 * knuckles[index].rotation.z))
		figured.set_bone_pose(Bone.THIGH + index, thighs[index].transform)
		figured.set_bone_pose(Bone.SHIN + index, shins[index].transform)
		figured.set_bone_pose(Bone.BOOT + index, boots[index].transform)


func animate(delta: float, speed: float, action: StringName, phase: float) -> void:
	_drawn = false
	age += delta
	var blend := 1.0 - exp(-delta * 12.0 * manner.x)
	pace = lerpf(pace, speed, 1.0 - exp(-delta * 23.0))
	sneaking = lerpf(sneaking, float(action == &"crouch"), blend)
	dashing = lerpf(dashing, float(action == &"dash"), blend)
	jumping = lerpf(jumping, float(action == &"jump"), blend)
	reaching = lerpf(reaching, float(action == &"rescue"), blend)
	trapped = lerpf(trapped, float(action == &"carried"), blend)
	cheering = lerpf(cheering, float(action == &"cheer"), blend)
	lounging = lerpf(lounging, float(action == &"lounge"), blend)
	resting = lerpf(resting, float(action == &"idle" or action == &"lounge"), blend)
	caging = lerpf(caging, float(action == &"caged"), blend)
	dazing = lerpf(dazing, float(action == &"stun"), 1.0 - exp(-delta * 30.0))
	var cadence := (1.05 + 2.92 * pace / (pace + 3.93) - 0.29 * sneaking) * sqrt(stride_scale * 0.01)
	stride = fposmod(stride + delta * cadence, 1.0)
	var moving := smoothstep(0.0, 1.45, pace) * (1.0 - trapped - jumping)
	var sprint := smoothstep(3.0, 6.0, pace)
	var cycle := TAU * stride
	var swing := sin(cycle - 0.11) * moving
	var shift := -cos(cycle - 0.19) * moving
	var bounce := swing * swing * (1.0 - 0.71 * sneaking)
	var glance := sin(age * 1.21 * manner.x) + 0.4 * sin(age * 2.08 * manner.x)
	var strain := sin(age * 10.74) * (0.68 + 0.32 * cos(age * 2.92))
	var lean := (0.17 + 0.083 * sprint) * moving + 0.28 * sneaking + 0.21 * dashing + (0.24 + 0.064 * strain) * reaching
	var lift := trapped * (5.2 + strain * 1.86)
	var breath := 0.39 * sin(age * 2.83 / manner.z)
	var still := 1.0 - smoothstep(0.0, 0.6, pace)
	var settle := sin(age * 0.37 * manner.x + variant * 1.7) * still * (1.0 - sneaking - trapped) * manner.z
	var height := 25.84 + breath + lift + (1.75 + 0.41 * sprint) * bounce - sneaking * 9.23 - reaching * 4.78 - 0.45 * absf(settle)
	torso.position = Vector3((0.59 + sneaking * 0.53) * shift + 1.35 * settle + trapped * strain * 1.74, height, -6 * lean)
	torso.rotation = Vector3(lean, 0.126 * swing + trapped * glance * 0.25 + 0.05 * settle, -0.035 * shift - 0.032 * settle + 0.073 * trapped * strain)
	head.rotation = Vector3(
		-0.08 - lean * 0.79 + 0.032 * bounce - 0.11 * trapped,
		glance * (0.14 - 0.086 * moving + 0.16 * sneaking) - 0.105 * swing,
		cos(age * 1.86) * 0.041 + 0.037 * shift + 0.086 * trapped * strain + 0.045 * settle
	)
	var blink := smoothstep(0, 0.092, absf(fposmod(age, 3.57 / manner.x) - 1.0))
	var focus := minf(1.0, sneaking + 0.72 * moving + reaching)
	var calm := maxf(0.0, 1.0 - focus - trapped - cheering - jumping - caging - dazing)
	var temper: Vector3 = TEMPER[variant] * calm
	var watch := sin(age * 0.96 + variant * 0.52)
	gaze = Vector4(0.7 * glance, 0.08 + 0.31 * breath + 0.31 * watch, blink, focus)
	mood = Vector3(trapped, cheering + temper.z, reaching)
	hat.rotation = Vector3(-0.076 * moving + 0.046 * bounce, 0.026 * glance, 0.052 - 0.037 * swing)
	var grasp := clampf(0.64 + 0.45 * moving - 0.63 * trapped - 0.56 * reaching, 0.03, 1.0)
	for index in 2:
		var side := index * 2 - 1
		brows[index].rotation.z = side * (temper.x + 0.083 * focus - 0.31 * trapped - 0.18 * cheering) + 0.05 * glance
		brows[index].position.y = figured.span(Bone.HEAD, Bone.BROW + index).y + side * (temper.y + 0.21 * glance) + 0.88 * trapped + 0.54 * cheering - 0.15 * focus
		var drive := (0.64 + 0.14 * sprint - 0.31 * sneaking) * side * swing * manner.y
		var pitch := 0.08 + side * 0.03 * glance + (drive + 0.21 * moving) * (1.0 - dashing)
		knuckles[index].rotation.z = -side * grasp
		knuckles[index].rotation.x = -0.14 * drive
		pitch += dashing * 0.61 - reaching * (1.51 + side * 0.12 * sin(age * 9.8)) - jumping * 0.52
		arms[index].position.z = reaching * (4.68 + side * 1.36 * cos(age * 9.8))
		var spread := 0.32 + 0.04 * breath - 0.06 * side * settle + sneaking * 0.31 + jumping * (0.83 + 0.09 * side) + trapped * (1.85 + side * strain * 0.42)
		arms[index].basis = Basis(Vector3.BACK, side * spread) * Basis(Vector3.RIGHT, pitch)
		braids[index].rotation = Vector3(0.17 * moving + 0.12 * shift + 0.12 * strain * trapped - 0.5 * head.rotation.x, 0, side * 0.13 * bounce + 0.065 * glance)
		var flex := 0.54 + 0.13 * sprint - 0.22 * drive + 0.07 * shift * side
		elbows[index].rotation = Vector3.LEFT * (0.29 + flex * moving * (1.0 - dashing) + 0.31 * sneaking + 0.16 * trapped * strain + 0.29 * reaching)
		_step(index, side, cadence, lift, phase, delta)
	cape.rotation = Vector3(0.02 + 0.23 * moving + 0.062 * bounce + 0.017 * glance, 0.04 * swing, 0.026 * swing)
	drag = Vector2(0.28 * moving + 0.14 * sneaking, 0.09 * shift)
	var clock := age * manner.x
	var spell: float = SPELLS[variant]
	var turn := floori(clock / spell)
	var moment := clock - turn * spell
	var presence := lounging * smoothstep(1.4, 2.1, moment) * (1.0 - smoothstep(spell - 0.9, spell - 0.2, moment))
	_perform(RESTS[variant], clock, resting * calm * still * (1.0 - presence))
	_perform(EMOTES[variant][turn % 4], moment - 1.4, presence)
	_perform(CHEERS[variant], clock, cheering)
	var plea := smoothstep(3.2, 3.6, fposmod(clock, 5.3)) * (1.0 - smoothstep(4.9, 5.3, fposmod(clock, 5.3)))
	_perform(&"fret", clock, caging * (1.0 - plea))
	_perform(&"call", clock, caging * plea)
	_perform(&"brace", clock, sneaking * still)
	_tumble(phase if action == &"stun" else 1.0)
	_perform(&"daze", phase if action == &"stun" else 1.0, dazing)
	_follow(delta)


func _perform(cue: StringName, time: float, weight: float) -> void:
	if weight < 0.001:
		return
	var energy := manner.y
	var lead := variant % 2
	var rise := 0.0
	var sway_x := 0.0
	var bow := 0.0
	var twist := 0.0
	var tilt := 0.0
	var nod := 0.0
	var look := 0.0
	var cock := 0.0
	var reach: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var hold := Vector2.ZERO
	var curl := Vector2(0.6, 0.6)
	var roll := Vector2.ZERO
	var feet: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var toes := Vector2.ZERO
	var joy := 0.0
	var worry := 0.0
	var shut := 0.0
	var knee := -1
	match cue:
		&"behind":
			for index in 2:
				reach[index] = Vector3((2 * index - 1) * 3.4, 7.5, -15.5)
			hold = Vector2.ONE
			curl = Vector2(0.95, 0.95)
			bow = -0.03
		&"thumbs":
			for index in 2:
				reach[index] = Vector3((2 * index - 1) * 8.6, 9.2, 15.4)
			hold = Vector2.ONE
			curl = Vector2(0.75, 0.75)
			bow = -0.05
		&"hips", &"tap":
			for index in 2:
				reach[index] = Vector3((2 * index - 1) * 17.6, 10.5, 1.8)
				roll[index] = (2 * index - 1) * 0.35
			hold = Vector2.ONE
			curl = Vector2(1.1, 1.1)
			bow = -0.06
			sway_x = 1.4 * sin(time * 0.8)
			tilt = -0.04 * sin(time * 0.8)
			look = 0.28 * sin(time * 0.55)
			cock = 0.07
			if cue == &"tap":
				var beat := maxf(0.0, sin(time * TAU * 1.9))
				toes[lead] = -0.42 * beat
				feet[lead] = Vector3(0, 0.6 * beat, 2.5)
				nod = 0.05 * beat
				look = 0.42 + 0.1 * sin(time * 0.7)
				sway_x = -(2 * lead - 1) * 1.6
				worry = 0.15
		&"wave", &"call":
			var urgent := float(cue == &"call")
			var other := 1 - lead
			var side := 2 * lead - 1
			var beat := time * TAU * (1.5 + 0.8 * urgent) * energy
			var raised := smoothstep(0.0, 0.45, time)
			reach[lead] = Vector3(side * (22.0 + 3.0 * sin(beat)), 30.0 + 4.0 * raised + 1.2 * cos(2.0 * beat), 6.0)
			roll[lead] = side * 0.55 * sin(beat - 0.6)
			curl[lead] = 0.12
			hold[lead] = raised
			reach[other] = Vector3(-side * 17.6, 10.5, 1.8)
			hold[other] = 1.0 - urgent
			curl[other] = 1.1
			rise = 0.6 + 1.4 * urgent * maxf(0.0, sin(beat * 0.5))
			tilt = side * 0.05
			cock = side * 0.11
			nod = -0.06 - 0.08 * urgent
			look = side * 0.12
			joy = 0.8 * (1.0 - urgent)
			worry = 0.8 * urgent
		&"stretch":
			var dip := smoothstep(0.0, 0.45, time) * (1.0 - smoothstep(0.45, 1.0, time))
			var up := smoothstep(0.5, 1.4, time) * (1.0 - smoothstep(3.0, 3.9, time))
			var shake := smoothstep(3.6, 3.9, time) * (1.0 - smoothstep(4.4, 4.9, time))
			for index in 2:
				var side := 2 * index - 1
				reach[index] = Vector3(side * (19.0 + 1.0 * sin(time * 1.3 + index)), 35.5, -2.5)
				roll[index] = side * 0.6
			hold = Vector2.ONE * up
			curl = Vector2(0.15, 0.15)
			rise = -2.4 * dip + 1.6 * up
			bow = 0.1 * dip - 0.17 * up
			nod = 0.08 * dip - 0.32 * up
			toes = Vector2(0.28, 0.28) * up
			feet = [Vector3(0, 1.0 * up, 0), Vector3(0, 1.0 * up, 0)]
			twist = 0.12 * shake * sin(time * 26.0)
			shut = up
			joy = 0.3 * up
		&"warm":
			var blow := smoothstep(2.0, 2.4, time) * (1.0 - smoothstep(3.3, 3.8, time))
			for index in 2:
				var side := 2 * index - 1
				var rub := sin(time * TAU * 2.3 + index * PI) * (1.0 - blow)
				reach[index] = Vector3(side * 2.7, 18.5 + 1.6 * rub + 5.0 * blow, 16.5 + 1.2 * blow)
				roll[index] = -side * 1.15
			hold = Vector2.ONE
			curl = Vector2(0.35, 0.35)
			rise = -0.8
			bow = 0.09 + 0.05 * blow
			nod = 0.12 + 0.1 * blow
			tilt = 0.03 * sin(time * TAU * 2.3)
			shut = 0.6 * blow
		&"look":
			for index in 2:
				reach[index] = Vector3((2 * index - 1) * 3.4, 7.5, -15.5)
			hold = Vector2.ONE
			curl = Vector2(0.95, 0.95)
			var scan := sin(time * 0.95)
			bow = 0.13
			rise = 1.0
			toes = Vector2(0.18, 0.18)
			feet = [Vector3(0, 0.7, 0), Vector3(0, 0.7, 0)]
			look = 0.62 * scan
			twist = 0.22 * scan
			nod = -0.04
		&"rock":
			for index in 2:
				reach[index] = Vector3((2 * index - 1) * 2.3, 10.0, 16.2)
				roll[index] = -(2 * index - 1) * 0.9
			hold = Vector2.ONE
			curl = Vector2(0.8, 0.8)
			var rocking := sin(time * 2.2)
			bow = 0.06 * rocking
			nod = -0.05 * rocking
			rise = 0.7 * maxf(0.0, -rocking)
			toes = Vector2.ONE * 0.2 * maxf(0.0, -rocking)
			cock = 0.08 * sin(time * 1.1)
			shut = 0.35
		&"bow":
			var other := 1 - lead
			var side := 2 * lead - 1
			var dip := smoothstep(0.35, 1.15, time) * (1.0 - smoothstep(1.9, 2.8, time))
			var rise_first := smoothstep(0.0, 0.35, time) * (1.0 - smoothstep(0.35, 0.8, time))
			var gather := smoothstep(0.0, 0.6, time)
			reach[lead] = Vector3(side * 3.2, 22.5, 14.0)
			curl[lead] = 0.3
			roll[lead] = -side * 0.9
			reach[other] = Vector3(-side * 21.0, 9.0, 4.0 - 6.0 * dip)
			curl[other] = 0.2
			hold = Vector2.ONE * gather
			bow = 0.52 * dip - 0.04 * rise_first
			rise = 0.8 * rise_first - 1.6 * dip
			nod = 0.3 * dip
			feet[other] = Vector3(0, 0, -3.5) * gather
			joy = 0.6
		&"pump":
			var other := 1 - lead
			var side := 2 * lead - 1
			var beat := sin(time * TAU * 1.35)
			var punch := 0.5 + 0.5 * beat
			reach[lead] = Vector3(side * 19.5, 29.0 + 6.5 * punch, 8.0)
			curl[lead] = 1.25
			reach[other] = Vector3(-side * 17.6, 10.5, 1.8)
			curl[other] = 1.1
			hold = Vector2.ONE
			rise = -1.6 * (1.0 - punch)
			bow = 0.06 * punch
			nod = -0.12 * punch
			tilt = side * 0.04 * punch
			joy = 1.0
		&"leap":
			var beat := time * TAU * 1.85
			var air := maxf(0.0, sin(beat))
			var squash := maxf(0.0, -sin(beat))
			for index in 2:
				var side := 2 * index - 1
				reach[index] = Vector3(side * 20.5, 31.0 + 4.0 * air, 4.0)
				roll[index] = side * 0.4
				feet[index] = Vector3(0, 7.5 * air * air + 2.2 * air, 1.5 * air)
			hold = Vector2.ONE
			curl = Vector2(0.15, 0.15)
			rise = 7.5 * air * air - 2.6 * squash
			bow = 0.12 * squash - 0.1 * air
			nod = -0.16 * air
			joy = 1.0
		&"clap":
			var beat := time * TAU * 2.1
			var apart := 0.5 + 0.5 * cos(beat)
			for index in 2:
				var side := 2 * index - 1
				reach[index] = Vector3(side * (2.0 + 7.5 * apart), 22.0 + 1.5 * apart, 16.5 - 1.2 * apart)
				roll[index] = -side * 1.35
			hold = Vector2.ONE
			curl = Vector2(0.1, 0.1)
			rise = 1.1 * maxf(0.0, sin(beat * 0.5))
			toes = Vector2.ONE * 0.2 * maxf(0.0, sin(beat * 0.5))
			cock = 0.1 * sin(time * 1.7)
			nod = -0.05
			joy = 1.0
		&"stomp":
			var rocking := sin(time * TAU * 0.85)
			for index in 2:
				var side := 2 * index - 1
				reach[index] = Vector3(side * 19.0, 30.5 + 2.0 * absf(rocking) + 1.2 * sin(time * 17.0 + index), 5.0)
				feet[index] = Vector3(0, 3.4 * pow(maxf(0.0, side * rocking), 2.0), 0)
			hold = Vector2.ONE
			curl = Vector2(1.25, 1.25)
			sway_x = -2.4 * rocking
			tilt = 0.07 * rocking
			rise = -1.2 + 0.6 * absf(rocking)
			nod = -0.1
			cock = -0.06 * rocking
			joy = 1.0
		&"salute":
			var other := 1 - lead
			var side := 2 * lead - 1
			reach[lead] = Vector3(side * 20.5, 35.5 + 0.8 * sin(time * 2.2), 5.0)
			curl[lead] = 0.3
			roll[lead] = side * 0.3
			reach[other] = Vector3(-side * 3.2, 22.5, 14.0)
			curl[other] = 0.3
			roll[other] = side * 0.9
			hold = Vector2.ONE
			rise = 0.5 * sin(time * 2.2)
			bow = -0.1
			nod = -0.28
			look = side * 0.12
			joy = 0.8
		&"fret":
			for index in 2:
				var side := 2 * index - 1
				reach[index] = Vector3(side * 2.4, 12.5 + side * 1.3 * sin(time * TAU * 1.2), 16.4)
				roll[index] = -side * 1.1
			hold = Vector2.ONE
			curl = Vector2(0.85, 0.85)
			sway_x = 1.2 * sin(time * 0.9)
			bow = 0.1
			rise = -1.0
			look = 0.55 * sin(time * 0.75) + 0.18 * sin(time * 1.9)
			nod = 0.04
			worry = 0.8
		&"brace":
			var other := 1 - lead
			var side := 2 * lead - 1
			knee = lead
			hold[lead] = 1.0
			curl[lead] = 0.85
			reach[other] = Vector3(-side * 9.0, 5.0, 14.0)
			hold[other] = 0.7
			curl[other] = 0.5
			rise = -3.2 + 0.35 * sin(time * 4.6)
			bow = 0.16
			look = 0.38 * sin(time * 0.45)
			nod = -0.12
			worry = 0.25
		&"daze":
			var wobble := smoothstep(0.24, 0.32, time) * (1.0 - smoothstep(0.55, 1.0, time))
			var tuck := smoothstep(0.0, 0.08, time) * (1.0 - smoothstep(0.24, 0.38, time))
			for index in 2:
				var side := 2 * index - 1
				reach[index] = Vector3(side * 9.0, 0.5, 17.0)
				feet[index] = Vector3(0, 3.0 * tuck * float(index == 1), -4.0 * tuck)
			hold = Vector2.ONE * tuck
			curl = Vector2(0.2, 0.2)
			rise = -3.0 * wobble
			bow = 0.12 * tuck + 0.1 * wobble
			nod = -0.35 * tuck + 0.16 * wobble * sin(age * 5.3)
			cock = 0.2 * wobble * cos(age * 5.3)
			sway_x = 1.6 * wobble * sin(age * 2.6)
			look = 0.2 * wobble * sin(age * 3.1)
			shut = 0.6 * wobble
			worry = 0.5 * wobble
	torso.position += Vector3(sway_x, rise, 0) * weight
	torso.rotation += Vector3(bow, twist, tilt) * weight
	head.rotation += Vector3(nod - 0.6 * bow, look - twist, cock) * weight
	gaze.z *= 1.0 - shut * weight
	mood += Vector3(worry, joy, 0) * weight
	for index in 2:
		var boot := boots[index]
		_leg(index, index * 2 - 1, boot.position + feet[index] * weight, boot.rotation.x + toes[index] * weight)
	if knee >= 0:
		reach[knee] = torso.transform.affine_inverse() * shins[knee].position + Vector3(0, 2.4, 3.2)
	for index in 2:
		if hold[index] > 0.0:
			_grip(index, torso.to_global(reach[index]), weight * hold[index], roll[index], curl[index])


func _tumble(phase: float) -> void:
	var fall := 1.05 * smoothstep(0.02, 0.13, phase) * (1.0 - smoothstep(0.2, 0.4, phase))
	var spin := Basis(Vector3.RIGHT, fall)
	frame.basis = spin.scaled_local(figure)
	frame.position = PIVOT - spin * PIVOT


func _follow(delta: float) -> void:
	var crown := head.global_position
	var steps := ceili(delta * 120.0)
	if delta == 0.0 or crown.distance_to(_crown) > 0.5:
		_crown = crown
		_crown_speed = Vector3.ZERO
		steps = 0
	if steps > 0:
		var velocity := (crown - _crown) / delta
		var push := (head.global_basis.orthonormalized().inverse() * (velocity - _crown_speed) / delta).limit_length(14.0)
		_crown = crown
		_crown_speed = velocity
		var tick := delta / steps
		for step in steps:
			sway_speed += (Vector3(-push.z, 0, push.x) * 2.6 - sway * 227.0 - sway_speed * 7.5) * tick
			sway += sway_speed * tick
	hat.rotation += Vector3(sway.x, 0, sway.z)
	for braid in braids:
		braid.rotation += Vector3(1.6 * sway.x, 0, 1.3 * sway.z)
	cape.rotation += Vector3(1.2 * sway.x, 0, 0.6 * sway.z)


func clench(phase: float) -> void:
	var held := smoothstep(0.54, 0.587, phase) * (1.0 - smoothstep(0.905, 0.99, phase))
	var dip := 1.0 - smoothstep(0.587, 0.674, phase)
	var kick := sin((phase - 0.582) * TAU * 3.81)
	var twist := sin((phase - 0.62) * TAU * 3.81)
	torso.position.x *= 1.0 - held
	torso.rotation = torso.rotation.lerp(Vector3(0.08 + 0.17 * dip, 0.12 * twist, 0.063 * kick), held)
	head.rotation = head.rotation.lerp(Vector3(0.67 * dip - 0.68, 0.16 + 0.19 * kick, -0.17 * twist), held)
	hat.rotation.x += held * (0.11 * twist - 0.08 * dip)
	gaze = gaze.lerp(Vector4(0.24 - 0.32 * kick, 0.51 - 0.89 * dip, 1.0 - dip * 0.93, 0), held)
	mood = Vector3(maxf(trapped, held), 0, dip * held)
	for index in 2:
		var side := 2 * index - 1
		var effort := side * kick
		brows[index].rotation.z = lerpf(brows[index].rotation.z, -0.42 * side + 0.09 * kick, held)
		brows[index].position.y += held * (0.58 + 0.34 * effort - 1.08 * dip)
		var sleeve := Basis.from_euler(Vector3(-0.69 - 0.11 * dip, 0, -side * 0.12))
		var cuff := Basis.from_euler(Vector3(-2.03 + 0.22 * effort, -side * 0.41, 0))
		arms[index].position.z = lerpf(arms[index].position.z, 4.12, held)
		arms[index].basis = arms[index].basis.slerp(sleeve, held)
		elbows[index].basis = elbows[index].basis.slerp(sleeve.transposed() * cuff, held)
		knuckles[index].rotation.z = lerpf(knuckles[index].rotation.z, -side * (1.18 - 0.31 * effort), held)
		var ankle := Vector3(side * (7.5 + 1.2 * effort), torso.position.y - 16.6 + 2.1 * effort, 8.3 + 2.6 * side + 6.0 * effort)
		var boot := boots[index]
		_leg(index, side, boot.position.lerp(ankle, held), lerpf(boot.rotation.x, 0.1 - 0.54 * effort, held))


func plant(phase: float) -> void:
	_drawn = phase >= 0.15
	var gather := smoothstep(0.0, 0.126, phase)
	var hold := gather * (1.0 - smoothstep(0.883, 1.0, phase))
	var dip := gather * (1.0 - smoothstep(0.142, 0.23, phase))
	var tension := smoothstep(0.793, 0.86, phase) * (1.0 - smoothstep(0.86, 0.945, phase))
	var stroke := 0.0
	var recoil := 0.0
	for index in 2:
		var beat: float = phase - RELEASE[index]
		var wind := smoothstep(-0.122, -0.07, beat) * (1.0 - smoothstep(-0.07, -0.018, beat))
		var toss := smoothstep(-0.06, 0.003, beat) * (1.0 - smoothstep(0.024, 0.159, beat))
		stroke += (index * 2 - 1) * (toss - 0.61 * wind)
		recoil += wind + 0.82 * smoothstep(0.013, 0.067, beat) * (1.0 - smoothstep(0.067, 0.147, beat))
	var watch := smoothstep(0.16, 0.26, phase) * (2.0 * smoothstep(0.447, 0.573, phase) - 1.0) * (1.0 - smoothstep(0.737, 0.855, phase))
	torso.position += Vector3(2.44 * stroke, -2.72 * dip - 2.38 * recoil - 1.66 * tension, 2.19 * absf(stroke) - 1.81 * tension)
	torso.rotation += Vector3(0.22 * dip + 0.13 * absf(stroke) - 0.19 * tension, -0.28 * stroke, -0.12 * stroke)
	head.rotation += Vector3(0.64 * dip + 0.13 * hold + 0.22 * tension, 0.53 * watch + 0.28 * stroke, 0.09 * stroke)
	hat.rotation.x += 0.11 * recoil - 0.09 * tension
	gaze = gaze.lerp(Vector4(0.64 * watch, -0.19 - 0.69 * dip, gaze.z, 1.0), hold)
	mood = Vector3(0, 0.28 * tension, 0.52 * recoil)
	for index in 2:
		var side := 2 * index - 1
		brows[index].rotation.z += side * 0.22 * recoil
		brows[index].position.y += 0.71 * side * watch - 0.38 * dip
		var beat: float = phase - RELEASE[index]
		var stride_weight := smoothstep(-0.144, -0.041, beat) * (1.0 - smoothstep(0.869 + 0.031 * index, 1.0, phase))
		var boot := boots[index]
		var ankle := boot.position.lerp(Vector3(9.46 * side, 4.04, 5.36), stride_weight)
		ankle.y += 2.51 * sin(PI * stride_weight)
		_leg(index, side, ankle, boot.rotation.x * (1.0 - stride_weight))
		_cast_arm(index, side, phase, beat, hold, tension)


func _cast_arm(index: int, side: int, phase: float, beat: float, hold: float, tension: float) -> void:
	var lift := smoothstep(0.15, 0.211, phase)
	var draw := torso.to_global(HOLDERS[index] + Vector3.UP * (12.57 * lift))
	var stroke := clampf(1.0 + beat / 0.062, 0.0, 1.0)
	var sweep := Vector3(0.111, 0.407, 0.155).bezier_interpolate(Vector3(0.093, 0.374, 0.14), Vector3(0.133, 0.38, 0.11), CAST, stroke)
	var follow := 1.0 - clampf(beat / 0.031, 0.0, 1.0)
	sweep += Vector3(0.062, 0.041, 0.045) * (1.0 - follow * follow)
	var hand := Vector3(0.198, 0.442, 0.165).lerp(sweep, smoothstep(-0.111, -0.062, beat))
	var guide := Vector3(0.086 + 0.122 * tension, 0.341 - 0.048 * tension, 0.187 - 0.031 * tension)
	hand = hand.lerp(guide, smoothstep(0.031, 0.158, beat))
	hand.x *= side
	var goal := draw.lerp(to_global(hand), smoothstep(0.202, 0.252, phase))
	var curl := smoothstep(0.106, 0.15, phase) * (1.0 - smoothstep(0.0, 0.027, beat))
	var roll := side * (0.31 - 0.46 * lift + 0.55 * stroke)
	_grip(index, goal, hold, roll, curl + 0.74 * tension)


func peg_position(index: int) -> Vector3:
	if _drawn:
		return elbows[index].to_global(GRIPS[index])
	return torso.to_global(HOLDERS[index])


func coil_position() -> Vector3:
	return torso.to_global(SPOOL)


func ritual(stone: Vector3, progress: float) -> void:
	var local := torso.to_local(stone)
	var bearing := clampf(atan2(local.x, local.z), -0.6, 0.6)
	var time := age * manner.x
	var pulse := sin(time * TAU * 0.62)
	var surge := smoothstep(0.0, 1.0, progress)
	var draw := 0.5 + 0.5 * pulse
	torso.position += Vector3(0, 1.2 * draw - 0.8, 1.6 * draw) * reaching
	torso.rotation += Vector3(0.1 * draw - 0.12, 0.4 * bearing, 0.02 * sin(time * 1.3)) * reaching
	head.rotation += Vector3(-0.22 - 0.06 * draw, 0.45 * bearing, 0) * reaching
	gaze = gaze.lerp(Vector4(0.0, 0.42, gaze.z * (1.0 - 0.5 * surge * draw), 1.0), reaching)
	for index in 2:
		var side := index * 2 - 1
		var boot := boots[index]
		_leg(index, side, boot.position, boot.rotation.x)
		var palm := Vector3(side * (7.5 - 1.5 * draw) + 4.0 * bearing, 25.5 + 3.0 * draw + 2.0 * surge, 16.5 + 3.5 * draw)
		palm += Vector3(0.5 * sin(time * 7.1 + index * 2.0), 0.5 * sin(time * 6.3 + index), 0) * surge
		_grip(index, torso.to_global(palm), reaching, side * (0.7 + 0.2 * draw), 0.08 + 0.25 * (1.0 - draw))


func untie(brace: Vector3, pull: Vector3, progress: float) -> void:
	var local := to_local(brace)
	var alignment := smoothstep(0.1, 0.22, local.z) * (1.0 - smoothstep(0.04, 0.16, absf(local.x + 0.085)))
	if alignment == 0.0:
		return
	var plant := smoothstep(0.07, 0.22, progress)
	var pinch := smoothstep(0.17, 0.31, progress)
	var tug := smoothstep(0.31, 0.44, progress) * (1.0 - smoothstep(0.44, 0.55, progress))
	var yank := smoothstep(0.52, 0.72, progress)
	var snap := smoothstep(0.68, 0.81, progress) * (1.0 - smoothstep(0.81, 1.0, progress))
	var release := smoothstep(0.72, 0.92, progress)
	var focus := alignment * plant * (1.0 - smoothstep(0.82, 1.0, progress))
	var twist := 0.13 * tug + 0.28 * yank
	var shift := Vector3(1.75 - 1.67 * tug - 3.64 * yank, -1.42 + 1.1 * tug + 1.15 * yank + 3.7 * snap, -0.86 - 2.1 * snap)
	torso.position = torso.position.lerp(Vector3(0, 21.3, 0) + shift, focus)
	torso.rotation = torso.rotation.lerp(Vector3(0.16 - 0.31 * twist - 0.21 * snap, twist, -0.12 + 0.2 * yank), focus)
	head.rotation = head.rotation.lerp(Vector3(0.39 + 0.12 * tug - 0.53 * snap, 0.18 * pinch - twist, 0.1 - 0.21 * yank), focus)
	hat.rotation.x += focus * (0.18 * snap - 0.09 * tug)
	gaze = gaze.lerp(Vector4(0.65 * pinch, -0.81 + 1.37 * snap, gaze.z, 1.0 - snap), focus)
	mood = Vector3(snap * 0.65, 0, reaching + 0.52 * tug)
	for index in 2:
		var side := index * 2 - 1
		var boot := boots[index]
		_leg(index, side, boot.position, boot.rotation.x)
		brows[index].rotation.z += focus * side * (0.22 * tug - 0.51 * snap)
		brows[index].position.y += focus * (side * 0.38 + 1.1 * snap)
	var hold := alignment * (1.0 - release)
	_grip(0, brace, hold * plant, -0.18 - 0.21 * tug, smoothstep(0.13, 0.24, progress))
	_grip(1, pull, hold * pinch, -0.58 + 0.78 * pinch + 0.45 * tug + 0.69 * yank, smoothstep(0.24, 0.34, progress))
	var recoil := snap * release
	arms[0].rotate(Vector3.BACK, -0.54 * recoil)
	arms[1].rotate(Vector3.RIGHT, 1.31 * recoil)
	arms[1].rotate(Vector3.BACK, 0.73 * recoil)
	elbows[1].rotate_object_local(Vector3.RIGHT, -0.41 * recoil)


func _grip(index: int, point: Vector3, weight: float, roll: float, curl: float) -> void:
	var side := index * 2 - 1
	var target := torso.to_local(point)
	var hand: Vector3 = GRIPS[index]
	var shoulder := arms[index]
	var joint := elbows[index]
	var upper := joint.position.length()
	var lower := hand.length()
	var reach := upper + lower
	var lateral := Vector2(target.x - shoulder.position.x, target.y - shoulder.position.y)
	var depth := sqrt(maxf(0.0, (reach - 1.7) * (reach - 1.7) - lateral.length_squared()))
	shoulder.position.z = lerpf(shoulder.position.z, clampf(target.z - depth, 2.3, 9.0), weight)
	var offset := target - shoulder.position
	var axis := offset.normalized()
	var distance := clampf(offset.length(), lower - upper + 0.1, reach - 0.02)
	var along := (distance * distance + upper * upper - lower * lower) / (2.0 * distance)
	var bend := Vector3(side * 0.82, -0.92 + 0.38 * roll, -0.23).slide(axis).normalized()
	var elbow := along * axis + bend * sqrt(maxf(0.0, upper * upper - along * along))
	var forearm := (axis * distance - elbow).normalized()
	var sleeve := Basis(Quaternion(Vector3.DOWN, elbow.normalized()))
	var wrist := Basis(forearm, roll) * Basis(Quaternion(hand.normalized(), forearm))
	shoulder.basis = shoulder.basis.slerp(sleeve, weight)
	joint.basis = joint.basis.slerp(sleeve.transposed() * wrist, weight)
	knuckles[index].rotation.z = lerpf(knuckles[index].rotation.z, -side * (0.09 + 1.29 * curl), weight)


func _step(index: int, side: int, cadence: float, lift: float, phase: float, delta: float) -> void:
	var distance := stride_scale * pace / cadence
	var span := 28.0 - 5.12 * sneaking
	var contact := minf(0.55, span / maxf(1.0, distance))
	var progress := fposmod(stride + 0.5 * (contact + index), 1.0)
	var recovery := maxf(0, (progress - contact) / (1.0 - contact))
	var toe := sin(PI * recovery)
	var arc := toe * (0.4 + 0.6 * toe) * smoothstep(0.0, 12.0, span * minf(1.0, distance / span) + slips[index].length() * 4.0) * (1.0 - 0.55 * sneaking)
	var sweep := 1.0 - 2.0 * progress / contact if progress < contact else -cos(PI * recovery)
	var planted := 0.5 * distance * contact
	var travel := distance * (smoothstep(0.0, 1.0, recovery) - (1.0 - contact) * recovery)
	var forward := planted * (1.0 - 2.0 * progress / contact) if progress < contact else travel - planted
	var rise := arc * (8.34 - 2.5 * sweep)
	var roll := arc * (0.28 - 0.62 * sweep)
	forward = lerpf(forward, -side * 10.36, reaching)
	forward = lerpf(forward, side * 10.0, jumping)
	forward = lerpf(forward, side * 9.0 * sin(age * 10.8), trapped)
	rise = lerpf(rise, 7.0 + 3.1 * side * sin(phase * PI), jumping)
	rise = lerpf(rise, 4.1 + side * 3.2 * cos(age * 10.8), trapped)
	roll = lerpf(roll, 0.23 - 0.26 * side, jumping)
	var ankle := Vector3(side * (6.36 + 1.9 * sneaking), 4.04 + lift + rise, forward)
	var grounded := (1.0 - jumping) * (1.0 - trapped) * (1.0 - reaching) * (1.0 - dazing)
	catches[index] = maxf(0.0, catches[index] - delta / (0.24 + 0.14 * sneaking))
	var last := frame.to_local(prints[index]) if prints[index] != Vector3.INF else ankle
	if progress < contact and catches[index] == 0.0:
		if footing[index] == Vector3.INF:
			footing[index] = frame.to_global(last)
		var fixed := frame.to_local(footing[index]) - ankle
		slips[index] = Vector3(fixed.x, 0, fixed.z)
		if slips[index].length() > 25.0:
			footing[index] = Vector3.INF
			slips[index] = Vector3.ZERO
		elif slips[index].length() > 9.0:
			footing[index] = Vector3.INF
			catches[index] = 1.0
	else:
		footing[index] = Vector3.INF
		slips[index] *= exp(-delta * (9.0 - 3.5 * sneaking))
	ankle.y += 3.6 * sqrt(sin(PI * catches[index])) * grounded * (1.0 - 0.6 * sneaking)
	var placed := ankle + slips[index] * grounded
	var shift := Vector2(placed.x - last.x, placed.z - last.z)
	var limit := (40.0 + 2.6 * stride_scale * pace * smoothstep(0.2, 1.5, placed.y - 4.04)) * delta
	if grounded > 0.99 and shift.length() > limit and shift.length() < 25.0:
		shift = shift.limit_length(limit)
		placed = Vector3(last.x + shift.x, placed.y, last.z + shift.y)
		slips[index] = Vector3(placed.x - ankle.x, 0, placed.z - ankle.z)
	ankle = placed
	prints[index] = frame.to_global(ankle)
	_leg(index, side, ankle, roll)


func _leg(index: int, side: int, ankle: Vector3, roll: float) -> void:
	var hip := torso.position + Vector3(side * 6.2, 0, 0)
	var shin_axis := ankle - hip
	var slack := 11.14 * 11.14 - shin_axis.length_squared() * 0.25
	var bend := sqrt(0.5 * (slack + sqrt(slack * slack + 400.0)))
	var pole := shin_axis.cross(Vector3.RIGHT).normalized()
	var outward := Vector3.RIGHT.slide(shin_axis.normalized()).normalized() * side
	var splay := 0.083 + 0.54 * sneaking + 0.28 * dashing
	var knee := (hip + ankle) * 0.5 + (pole * cos(splay) + outward * sin(splay)) * bend
	thighs[index].transform = Figure.segment(hip, knee)
	shins[index].transform = Figure.segment(knee, ankle)
	boots[index].position = ankle
	boots[index].rotation = Vector3(roll, 0.125 * side, 0)
