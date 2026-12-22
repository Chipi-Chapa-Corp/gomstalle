extends Node3D
class_name KnightRig

const KNIGHT_SCENE_PATH := "res://assets/characters/knight_stylized.glb"
const GRIPS_PATH := "res://scenes/actors/knight_grips.glb"
const SACK_PATH := "res://scenes/actors/knight_sack.glb"
const CAPE_SHADER := preload("res://scenes/actors/knight_cape.gdshader")
const LANTERN_PROP_PATH := "res://assets/cc0_polyhaven/Lantern_01/Lantern_01_1k.gltf"
const SWORD_PROP_PATH := "res://assets/quaternius/props/Sword_Bronze.gltf"
const LANTERN_HANDLE_HEIGHT := 0.294
const LANTERN_GRIP := Vector3(0.033, 0.085, 0.0)
const SWORD_GRIP := Vector3(-0.033, 0.087, 0.0)
const SWORD_HILT := Vector3(-0.7353, 1.31, 0.0027)
const PLUNGE_AURA_DURATION := 0.65
const JOG_SPEED := 4.65
const JOG_STRIDE_RATIO := JOG_SPEED / 6.85
const SACK_ANCHOR := Vector3(0.0, 1.32, 0.62)
const FLAME := Color("ff9327")

const ARCHETYPES: Array[Dictionary] = [
	{
		"name": "Old Moss",
		"accent": Color("68ba5d"),
		"visor": Color("d1f77c"),
	},
	{
		"name": "Crag Howler",
		"accent": Color("d93842"),
		"visor": Color("ff6352"),
	},
	{
		"name": "Bog Leaper",
		"accent": Color("2ec4b6"),
		"visor": Color("72ffec"),
	},
	{
		"name": "Royal Knight",
		"accent": Color("f2be44"),
		"visor": Color("ffe382"),
	},
]

var body_root: Node3D
var model_root: Node3D
var skeleton: Skeleton3D
var anim_player: AnimationPlayer
var cape_material := ShaderMaterial.new()
var visor_material := StandardMaterial3D.new()
var body_meshes: Array[MeshInstance3D]
var camera_fade := 0.0
var left_toe: int
var right_toe: int
var pelvis: int
var waist: int
var jog: Animation
var hip_track: int
var leg_tracks: Dictionary[int, int]
var moving_cut := false
var foot_clock := 0.0
var leg_weight := 0.0
var chest: int
var head: int
var first_person_root: Node3D
var fp_left_pivot: Node3D
var fp_right_pivot: Node3D
var fp_glass: StandardMaterial3D
var guard_pull := 0.0
var sack_mesh: Node3D
var sling: Node3D
var belt: Node3D
var yoke: Node3D
var captive: Node3D
var lantern_pivot: Node3D
var lantern_hand: int
var sword_hand: int
var grasp: Dictionary[int, Quaternion]
var lantern_omni: OmniLight3D
var lantern_spot: SpotLight3D
var archetype_ring: MeshInstance3D
var archetype_ring_mat: StandardMaterial3D

var aura_ring: MeshInstance3D
var aura_shell: MeshInstance3D
var aura_material: StandardMaterial3D
var aura_field := ShaderMaterial.new()
var aura_remaining: float = 0.0
var aura_total: float = 0.0

var first_person_mode: bool = false
var carrying_gnome: bool = false
var pickup_time := 0.0
var wriggle_intensity: float = 0.0
var current_archetype: int = 3
var current_anim_name: StringName = &"Idle_Torch"
var current_action: StringName
var action_time := 0.0
var is_built: bool = false
var rig_clock: float = 0.0
var stride_phase: float = 0.0
var stride_scale: float = 1.0
var cape_speed := 0.0

func _ready() -> void:
	if not is_built:
		setup(current_archetype)

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if first_person_mode:
		first_person_root.global_transform = camera.global_transform.scaled_local(Vector3.ONE * 0.28)
	elif camera and camera.get_parent() == get_parent().get_parent():
		var offset := camera.global_position - global_position
		offset.y -= clampf(offset.y, 1.35, 1.75)
		_fade_body(1.0 - smoothstep(0.89, 1.19, offset.length()))
	elif camera_fade > 0.0:
		_fade_body(0.0)
	if aura_remaining > 0.0:
		aura_remaining = maxf(aura_remaining - delta, 0.0)
		if aura_remaining <= 0.0:
			set_aura(FLAME, 0.0)
		else:
			var fade_ratio: float = clampf(aura_remaining / maxf(aura_total * 0.25, 0.05), 0.0, 1.0)
			var pulse: float = 0.75 + 0.25 * sin(aura_remaining * 7.0)
			aura_material.albedo_color.a = 0.42 * fade_ratio * pulse
			aura_material.emission_energy_multiplier = 1.6 * fade_ratio * pulse
			aura_field.set_shader_parameter("remaining", aura_remaining / aura_total)

func _fade_body(fade: float) -> void:
	if is_equal_approx(fade, camera_fade):
		return
	camera_fade = fade
	for mesh in body_meshes:
		mesh.transparency = fade
	aura_shell.visible = aura_remaining > 0.0 and camera_fade == 0.0 and not first_person_mode

func setup(archetype_index: int = 3) -> void:
	if not is_built:
		_build_rig()
		_build_first_person_rig()
		_build_aura()
		is_built = true
	set_archetype(archetype_index)
	set_first_person(first_person_mode)
	set_carrying_gnome(carrying_gnome, wriggle_intensity)

func set_archetype(archetype_index: int) -> void:
	current_archetype = posmod(archetype_index, ARCHETYPES.size())
	if not is_built:
		setup(current_archetype)
		return
	var palette: Dictionary = ARCHETYPES[current_archetype]
	archetype_ring_mat.albedo_color = palette["accent"]
	archetype_ring_mat.emission = palette["visor"]
	cape_material.set_shader_parameter("dye", palette["accent"])
	visor_material.albedo_color = palette["visor"]
	visor_material.emission = palette["visor"]

func set_first_person(enabled: bool) -> void:
	first_person_mode = enabled
	if not is_built:
		return
	model_root.visible = not enabled
	first_person_root.visible = enabled
	sack_mesh.visible = carrying_gnome and not enabled
	archetype_ring.visible = not enabled
	aura_shell.visible = aura_remaining > 0.0 and camera_fade == 0.0 and not enabled

func set_piercing_beam(enabled: bool) -> void:
	if lantern_spot != null:
		lantern_spot.visible = enabled

func set_carrying_gnome(carrying: bool, wriggle_strength: float = 0.0) -> void:
	if carrying and not carrying_gnome:
		pickup_time = 0.0
		var carrier := get_parent().get_parent()
		if carrier is CharacterBody3D and "carried_victim_id" in carrier:
			captive = carrier.get_parent().get_node_or_null(str(carrier.carried_victim_id))
	carrying_gnome = carrying
	wriggle_intensity = clampf(wriggle_strength, 0.0, 2.0)
	if is_built:
		sack_mesh.visible = carrying and not first_person_mode
		if not carrying:
			cape_material.set_shader_parameter("sack_origin", Vector3.ZERO)

func set_aura(color: Color, duration: float) -> void:
	aura_total = maxf(0.0, duration)
	aura_remaining = aura_total
	aura_ring.visible = duration > 0.0
	aura_shell.visible = aura_ring.visible and camera_fade == 0.0 and not first_person_mode
	fp_glass.emission = color if duration > 0.0 else FLAME
	aura_material.albedo_color = Color(color.r, color.g, color.b, 0.42)
	aura_material.emission = color
	aura_field.set_shader_parameter("tint", color)
	aura_field.set_shader_parameter("remaining", 1.0)
	aura_material.emission_energy_multiplier = 1.6

func animate(delta: float, move_speed: float, action: StringName, phase: float) -> void:
	rig_clock += delta
	stride_phase = fmod(stride_phase + delta * move_speed * TAU / 3.1, TAU)
	action_time = action_time + delta if current_action == action else delta
	current_action = action
	var speed_ratio := clampf(move_speed / 5.2, 0.0, 1.4)
	cape_speed = maxf(speed_ratio, cape_speed - delta * 1.7) if carrying_gnome else speed_ratio
	var sway := sin(stride_phase) * speed_ratio
	var breath := sin(rig_clock * 2.4)
	var sniffing := action == &"roar" and current_archetype == GameState.KnightArchetype.OLD_MOSS
	var plunging := action == &"smash" and (
		current_archetype != GameState.KnightArchetype.ROYAL_KNIGHT or is_equal_approx(aura_total, PLUNGE_AURA_DURATION)
	)
	var charging := action == &"smash" and not plunging and action_time <= 0.85
	var grabbing := carrying_gnome and pickup_time < 0.5
	var striking := action_time <= 0.45 and (plunging or (action == &"attack" and not grabbing))
	var burden := 0.25 if carrying_gnome else 0.0
	if grabbing:
		pickup_time += delta
		burden += smoothstep(0.0, 0.085, pickup_time) * (1.0 - smoothstep(0.10, 0.31, pickup_time))
	var pose_weight := 0.0
	if action == &"roar":
		pose_weight = sin(PI * minf(action_time / (0.55 if sniffing else 0.65), 1.0))
	elif charging:
		pose_weight = smoothstep(0.0, 0.12, action_time) * (1.0 - smoothstep(0.66, 0.85, action_time))

	var stride_ratio := _advance_motion(delta, move_speed, striking, sniffing, charging)
	if first_person_mode:
		var camera := get_viewport().get_camera_3d()
		var probe := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position - camera.global_basis.z, 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(probe)
		var distance := 1.0 if hit.is_empty() else camera.global_position.distance_to(hit.position)
		guard_pull = move_toward(guard_pull, 1.0 - smoothstep(0.48, 1.0, distance), delta * 8.0)
		if action == &"leap":
			pose_weight = sin(PI * minf(action_time / 0.65, 1.0))
		_pose_grips(phase if striking else 0.0, sway, breath, pose_weight, sniffing, charging)
		fp_left_pivot.position += Vector3(0.032, -0.084, -0.049) * burden
		fp_left_pivot.rotation.z -= 0.17 * burden
		fp_right_pivot.position += Vector3(0.048, -0.038, -0.027) * burden
		fp_right_pivot.rotation.x -= 0.23 * burden
		return

	if carrying_gnome:
		var hip_pose := skeleton.get_bone_global_pose(pelvis)
		hip_pose.origin.y -= 0.047 * burden
		skeleton.set_bone_global_pose(pelvis, hip_pose)
		var back := skeleton.get_bone_global_pose(waist)
		back.basis = Basis(Vector3.RIGHT, 0.25 * burden) * back.basis
		skeleton.set_bone_global_pose(waist, back)
	if leg_weight > 0.0:
		_stride_during_cut()
		stride_ratio = lerpf(stride_ratio, JOG_STRIDE_RATIO, leg_weight)
	if action != &"leap":
		_plant_feet(stride_ratio)
	if pose_weight > 0.0:
		var look := skeleton.get_bone_global_pose(head)
		var tilt := 0.24 if charging else 0.28 if sniffing else -0.54
		var search := sin(action_time * 12.0) * 0.56 if sniffing else 0.0
		look.basis = Basis.from_euler(Vector3(tilt, search, 0.0) * pose_weight) * look.basis
		skeleton.set_bone_global_pose(head, look)
	_hold_sword(pose_weight, charging)
	_hold_lantern(sway, speed_ratio, breath, pose_weight, sniffing, charging)
	cape_material.set_shader_parameter("bustle", 0.19 + 0.43 * cape_speed)
	cape_material.set_shader_parameter("beat", stride_phase + 0.6 * rig_clock)
	if carrying_gnome:
		var seat := to_local(captive.global_position) if is_instance_valid(captive) else SACK_ANCHOR
		sack_mesh.position = seat if seat.distance_to(SACK_ANCHOR) < 0.4 else SACK_ANCHOR
		var struggle := sin(rig_clock * (11.0 + wriggle_intensity * 4.0)) * wriggle_intensity
		sack_mesh.rotation = Vector3(0.04 * sway + 0.05 * struggle + 0.09 * burden, 0.08 * struggle, 0.07 * struggle)
		cape_material.set_shader_parameter("sack_origin", skeleton.to_local(sack_mesh.global_position))
		_fit_strap(sling, chest)
		_fit_strap(belt, pelvis)
		_fit_strap(yoke, chest)

func _advance_motion(delta: float, move_speed: float, striking: bool, sniffing: bool, charging: bool) -> float:
	var clip := &"Idle_Torch"
	var playback := 1.0
	var stride_ratio := 1.0
	if striking:
		clip = &"Sword_Attack"
	elif current_action == &"stun":
		clip = &"Hit_Chest"
	elif current_action == &"roar" and action_time <= 0.65:
		clip = &"Idle_Torch" if sniffing else &"Spell_Simple_Shoot"
		playback = 0.76
	elif current_action == &"leap":
		clip = &"Jump"
		playback = 1.3
	elif current_action == &"stoop":
		clip = &"Crouch_Fwd" if move_speed > 0.15 else &"Crouch_Idle"
		if move_speed > 0.15:
			playback = move_speed / 0.95
	elif move_speed > 6.05 or (current_anim_name == &"Sprint" and move_speed > 5.42) or charging:
		clip = &"Sprint"
		playback = 1.28 if charging else move_speed / 6.05
		stride_ratio = move_speed / (10.3 * playback)
	elif move_speed > 2.0:
		clip = &"Jog_Fwd"
		playback = move_speed / JOG_SPEED
		stride_ratio = JOG_STRIDE_RATIO
	elif move_speed > 0.15:
		clip = &"Walk"
		playback = move_speed / 1.15

	if clip != current_anim_name:
		if striking:
			moving_cut = move_speed > 2.0
			foot_clock = anim_player.current_animation_position if current_anim_name == &"Jog_Fwd" else 0.19
		anim_player.play(clip, 0.26 if striking else 0.13)
		if current_anim_name == &"Sword_Attack" and moving_cut and clip == &"Jog_Fwd":
			anim_player.seek(foot_clock)
		current_anim_name = clip
	if striking:
		var cursor := minf(0.35, action_time * 3.5) + clampf(action_time - 0.10, 0.0, 0.17)
		cursor += clampf((action_time - 0.27) * 5.0, 0.0, 0.2) + maxf(action_time - 0.31, 0.0) * 2.25
		playback = maxf(0.0, cursor - anim_player.current_animation_position) / delta
	anim_player.speed_scale = playback
	if not first_person_mode:
		skeleton.reset_bone_poses()
	anim_player.advance(delta)
	var drive := smoothstep(0.45, 4.0, move_speed) if striking and moving_cut else 0.0
	leg_weight = move_toward(leg_weight, drive, delta * 8.0)
	if leg_weight > 0.0:
		foot_clock = fmod(foot_clock + move_speed * delta / JOG_SPEED, jog.length)
	stride_scale = move_toward(stride_scale, stride_ratio, delta * 2.5)
	return stride_scale

func _fit_strap(strap: Node3D, bone: int) -> void:
	var anchor := skeleton.to_global(skeleton.get_bone_global_pose(bone).origin)
	var span := sack_mesh.to_local(anchor) - strap.position
	strap.basis = Basis.looking_at(span).scaled_local(Vector3(1.0, 1.0, span.length() / 0.47))

func _pose_grips(strike: float, sway: float, breath: float, power: float, sniffing: bool, charging: bool) -> void:
	var windup := smoothstep(0.0, 0.26, strike) * (1.0 - smoothstep(0.26, 0.48, strike))
	var cut := smoothstep(0.26, 0.56, strike) * (1.0 - smoothstep(0.61, 1.0, strike))
	cut *= 1.0 - 0.56 * guard_pull
	var lift := 0.013 * sway + 0.006 * breath
	var raise_lamp := power if sniffing else 0.0
	var brace := power if charging else 0.0
	var howl := power if current_action == &"roar" and not sniffing else 0.0
	var jump := power if current_action == &"leap" else 0.0
	fp_left_pivot.position = Vector3(
		-0.522 - 0.022 * cut + 0.078 * raise_lamp,
		0.034 + lift + 0.14 * raise_lamp - 0.076 * brace + 0.18 * howl - 0.11 * jump,
		-0.57 - 0.018 * sway - 0.16 * howl + 0.055 * jump
	)
	fp_left_pivot.rotation = Vector3(0.045 * sway + 0.16 * howl, 0.12, -0.04 * breath + 0.075 * sway + 0.27 * jump)
	fp_right_pivot.position = Vector3(
		0.427 + 0.11 * power + 0.045 * brace + 0.055 * windup - 0.16 * cut,
		-0.22 - lift + 0.08 * windup + 0.07 * power - 0.18 * jump,
		-0.51 - 0.13 * cut
	)
	fp_right_pivot.rotation = Vector3(
		-0.56 + 0.32 * windup - 0.63 * cut - 0.51 * brace - 0.16 * howl,
		-0.10 + 0.46 * cut + 0.35 * brace,
		-0.21 - 0.3 * windup + 0.66 * cut - 0.29 * jump + 0.22 * howl
	)
	fp_right_pivot.position += Vector3(0.034, -0.088, 0.014) * guard_pull
	fp_right_pivot.rotation += Vector3(0.32, -0.14, -0.29) * guard_pull

func _stride_during_cut() -> void:
	var pose := skeleton.get_bone_global_pose(waist)
	var offset := jog.position_track_interpolate(hip_track, foot_clock)
	skeleton.set_bone_pose_position(pelvis, skeleton.get_bone_pose_position(pelvis).lerp(offset, leg_weight))
	for bone in leg_tracks:
		var turn := jog.rotation_track_interpolate(leg_tracks[bone], foot_clock)
		skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone).slerp(turn, leg_weight))
	pose.origin = skeleton.get_bone_global_pose(waist).origin
	skeleton.set_bone_global_pose(waist, pose)

func _plant_feet(stride_ratio: float) -> void:
	var probe := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.24, global_position - Vector3.UP * 0.32, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(probe)
	if hit.is_empty() or hit.normal.y < 0.7:
		return
	var normal := (skeleton.global_basis.transposed() * Vector3(hit.normal)).normalized()
	var floor_plane := Plane(normal, skeleton.to_local(hit.position))
	var incline := Basis(Quaternion(Vector3.UP, normal))
	var steepness := smoothstep(0.04, 0.16, 1.0 - normal.y)
	if steepness > 0.0:
		var hips := skeleton.get_bone_global_pose(pelvis)
		hips.origin.y -= 0.035 * steepness
		skeleton.set_bone_global_pose(pelvis, hips)
	for toe: int in [left_toe, right_toe]:
		var ankle := skeleton.get_bone_parent(toe)
		var foot := skeleton.get_bone_global_pose(ankle)
		var toe_pose := skeleton.get_bone_global_pose(toe)
		var heel := foot * Vector3(0.0, -0.045, 0.097)
		var ball := toe_pose * Vector3(0.0, 0.005, -0.024)
		var tip := toe_pose * Vector3(0.0, 0.095, -0.020)
		var sole := minf(heel.y, minf(ball.y, tip.y))
		var lift := sole * smoothstep(0.004, 0.055 + 0.195 * steepness, sole) * (1.0 - 0.57 * steepness)
		if current_anim_name == &"Crouch_Idle":
			lift = 0.0
		foot.origin.z *= stride_ratio
		foot.basis = incline * foot.basis
		var gap := floor_plane.distance_to(foot.origin) + sole - foot.origin.y
		foot.origin.y += (lift - gap) / normal.y
		_place_limb(ankle, foot, true)

func _hold_sword(weight: float, charging: bool) -> void:
	var wrist := skeleton.get_bone_global_pose(sword_hand)
	if charging:
		wrist.origin = wrist.origin.lerp(Vector3(-0.45, 1.03, 0.40), weight)
		var point := wrist.basis.z.slerp(Vector3(-0.25, 0.25, 1.0).normalized(), weight)
		wrist.basis = Basis(Quaternion(wrist.basis.z.normalized(), point.normalized())) * wrist.basis
		_place_limb(sword_hand, wrist)
		wrist = skeleton.get_bone_global_pose(sword_hand)
	var hilt := wrist * SWORD_GRIP
	var hood := skeleton.get_bone_global_pose(head) * Vector3(0.0, 0.065, 0.0)
	var blade := Geometry3D.get_closest_point_to_segment(hood, hilt, hilt + wrist.basis.z * 1.07)
	var deflection := 1.0 - smoothstep(0.14, 0.365, blade.distance_to(hood))
	if deflection > 0.0:
		wrist.basis = Basis(Vector3.BACK, 0.67 * deflection) * wrist.basis
		skeleton.set_bone_global_pose(sword_hand, wrist)

func _hold_lantern(sway: float, speed: float, breath: float, weight: float, sniffing: bool, charging: bool) -> void:
	var wrist := skeleton.get_bone_global_pose(lantern_hand)
	if sniffing:
		wrist.origin = wrist.origin.lerp(Vector3(0.12, 1.36, 0.34), weight)
	elif charging:
		wrist.origin = wrist.origin.lerp(Vector3(0.17, 1.22, 0.49), weight)
	elif wrist.origin.y < 0.59:
		wrist.origin.z += (0.59 - wrist.origin.y) * 0.85
		wrist.origin.y = 0.59
	var reach := wrist.basis.y
	reach.z = maxf(reach.z, 0.38)
	reach = reach.normalized()
	var across := Vector3.DOWN.cross(reach).normalized()
	wrist.basis = Basis(reach.cross(across), reach, across)
	_place_limb(lantern_hand, wrist)
	for finger in grasp:
		skeleton.set_bone_pose_rotation(finger, grasp[finger])
	lantern_pivot.position = skeleton.get_bone_global_pose(lantern_hand) * LANTERN_GRIP
	lantern_pivot.rotation = Vector3(0.13 * sway - 0.15 * speed, atan2(across.z, -across.x), 0.05 * breath + 0.10 * sway)

func _place_limb(end: int, goal: Transform3D, leg: bool = false) -> void:
	var middle := skeleton.get_bone_parent(end)
	var start := skeleton.get_bone_parent(middle)
	var root := skeleton.get_bone_global_pose(start)
	var joint := skeleton.get_bone_global_pose(middle)
	var tip := skeleton.get_bone_global_pose(end)
	var upper := joint.origin - root.origin
	var lower := tip.origin - joint.origin
	var direction := (goal.origin - root.origin).normalized()
	var reach := minf(root.origin.distance_to(goal.origin), upper.length() + lower.length() - 0.0001)
	var along := (upper.length_squared() - lower.length_squared() + reach * reach) / (2.0 * reach)
	var pole := Vector3(root.origin.x, 0.0, 1.0) if leg else upper
	var bend := pole.slide(direction).normalized()
	var new_upper := direction * along + bend * sqrt(maxf(0.0, upper.length_squared() - along * along))
	var new_lower := direction * reach - new_upper
	root.basis = Basis(Quaternion(upper.normalized(), new_upper.normalized())) * root.basis
	joint.basis = Basis(Quaternion(lower.normalized(), new_lower.normalized())) * joint.basis
	joint.origin = root.origin + new_upper
	goal.origin = joint.origin + new_lower
	skeleton.set_bone_global_pose(start, root)
	skeleton.set_bone_global_pose(middle, joint)
	skeleton.set_bone_global_pose(end, goal)

func _build_rig() -> void:
	body_root = Node3D.new()
	body_root.name = "BodyRoot"
	add_child(body_root)

	var knight_scene: PackedScene = load(KNIGHT_SCENE_PATH)
	model_root = knight_scene.instantiate() as Node3D
	model_root.name = "KnightModel"
	model_root.scale = Vector3.ONE * 1.12
	model_root.rotation.y = PI
	body_root.add_child(model_root)
	skeleton = model_root.get_node("Armature/Skeleton3D")
	left_toe = skeleton.find_bone("ball_l")
	right_toe = skeleton.find_bone("ball_r")
	pelvis = skeleton.find_bone("pelvis")
	chest = skeleton.find_bone("spine_03")
	head = skeleton.find_bone("Head")
	anim_player = model_root.get_node("AnimationPlayer")
	anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip in [&"Idle_Torch", &"Crouch_Idle", &"Crouch_Fwd", &"Walk", &"Jog_Fwd", &"Sprint", &"Hit_Chest"]:
		anim_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	jog = anim_player.get_animation("Jog_Fwd")
	waist = skeleton.find_bone("spine_01")
	hip_track = jog.find_track(^"Armature/Skeleton3D:pelvis", Animation.TYPE_POSITION_3D)
	for joint in ["pelvis", "thigh_l", "calf_l", "foot_l", "ball_l", "thigh_r", "calf_r", "foot_r", "ball_r"]:
		var path := NodePath("Armature/Skeleton3D:" + joint)
		leg_tracks[skeleton.find_bone(joint)] = jog.find_track(path, Animation.TYPE_ROTATION_3D)
	anim_player.play(current_anim_name)
	anim_player.advance(0.1)

	cape_material.shader = CAPE_SHADER
	skeleton.get_node("Knight_Cape").material_override = cape_material
	visor_material.emission_enabled = true
	visor_material.emission_energy_multiplier = 4.2
	skeleton.get_node("Knight_VisorEyes").material_override = visor_material
	var shadow := StandardMaterial3D.new()
	shadow.albedo_color = Color("101321")
	shadow.roughness = 1.0
	shadow.metallic_specular = 0.1
	skeleton.get_node("Knight_ShadowFace").material_override = shadow

	var sword: MeshInstance3D = skeleton.get_node("Knight_Sword")
	var skin := sword.skin.duplicate() as Skin
	var alignment := Basis(Vector3.RIGHT, PI / 2.0)
	for bind in skin.get_bind_count():
		if skin.get_bind_name(bind) == &"hand_r":
			skin.set_bind_pose(bind, Transform3D(alignment, SWORD_GRIP - alignment * SWORD_HILT))
			break
	sword.skin = skin

	lantern_hand = skeleton.find_bone("hand_l")
	sword_hand = skeleton.find_bone("hand_r")
	for finger in skeleton.get_bone_children(lantern_hand):
		var curl := 0.58 if skeleton.get_bone_name(finger) == &"thumb_01_l" else -0.52
		grasp[finger] = Quaternion(Vector3.BACK, curl) * skeleton.get_bone_pose_rotation(finger)
	lantern_pivot = Node3D.new()
	lantern_pivot.name = "LanternPivot"
	skeleton.add_child(lantern_pivot)
	lantern_pivot.add_child(_make_lantern(1.40))
	_hold_lantern(0.0, 0.0, 0.0, 0.0, false, false)

	lantern_omni = OmniLight3D.new()
	lantern_omni.name = "LanternOmniLight"
	lantern_omni.light_color = Color("ffbe66")
	lantern_omni.light_energy = 2.8
	lantern_omni.omni_range = 14.0
	lantern_omni.position = Vector3(0.0, -0.28, 0.0)
	lantern_pivot.add_child(lantern_omni)

	lantern_spot = SpotLight3D.new()
	lantern_spot.name = "LanternPiercingSpot"
	lantern_spot.light_color = Color("ffe699")
	lantern_spot.light_energy = 11.5
	lantern_spot.spot_range = 24.0
	lantern_spot.spot_angle = 26.0
	lantern_spot.position = Vector3(0.0, 1.55, -0.45)
	lantern_spot.visible = false
	body_root.add_child(lantern_spot)

	var sack_scene: PackedScene = load(SACK_PATH)
	sack_mesh = sack_scene.instantiate() as Node3D
	sack_mesh.name = "BurlapGnomeSack"
	sack_mesh.position = SACK_ANCHOR
	add_child(sack_mesh)
	sling = sack_mesh.get_node("Sling")
	belt = sack_mesh.get_node("HipStrap")
	yoke = sack_mesh.get_node("Yoke")
	body_meshes.assign(find_children("*", "MeshInstance3D", true, false))

	archetype_ring_mat = StandardMaterial3D.new()
	archetype_ring_mat.albedo_color = Color("f2be44")
	archetype_ring_mat.emission_enabled = true
	archetype_ring_mat.emission = Color("ffe382")
	archetype_ring_mat.emission_energy_multiplier = 1.2
	var badge_mesh := TorusMesh.new()
	badge_mesh.inner_radius = 0.44
	badge_mesh.outer_radius = 0.49
	archetype_ring = MeshInstance3D.new()
	archetype_ring.name = "ArchetypeGroundRing"
	archetype_ring.mesh = badge_mesh
	archetype_ring.material_override = archetype_ring_mat
	archetype_ring.position = Vector3(0.0, 0.03, 0.0)
	archetype_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(archetype_ring)

func _make_lantern(size: float) -> Node3D:
	var scene: PackedScene = load(LANTERN_PROP_PATH)
	var prop := scene.instantiate() as Node3D
	prop.name = "HeldLanternProp"
	prop.scale = Vector3.ONE * size
	prop.position.y = -LANTERN_HANDLE_HEIGHT * size
	var glass: MeshInstance3D = prop.get_node("Lantern_01_glass")
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("ffac46")
	glow.roughness = 0.27
	glow.emission_enabled = true
	glow.emission = FLAME
	glow.emission_energy_multiplier = 2.3
	glass.material_override = glow
	return prop

func _build_first_person_rig() -> void:
	var gloves: PackedScene = load(GRIPS_PATH)
	first_person_root = gloves.instantiate() as Node3D
	first_person_root.name = "FirstPersonView"
	first_person_root.visible = false
	add_child(first_person_root)

	fp_left_pivot = first_person_root.get_node("FPLanternPivot")
	var lantern := _make_lantern(1.03)
	fp_left_pivot.add_child(lantern)
	fp_glass = lantern.get_node("Lantern_01_glass").material_override
	fp_right_pivot = first_person_root.get_node("FPSwordPivot")
	var sword_scene: PackedScene = load(SWORD_PROP_PATH)
	var sword := sword_scene.instantiate() as Node3D
	sword.scale = Vector3.ONE * 0.78
	sword.position.y = 0.073
	fp_right_pivot.add_child(sword)
	for mesh in first_person_root.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_aura() -> void:
	aura_material = StandardMaterial3D.new()
	aura_material.albedo_color = Color(1.0, 0.75, 0.25, 0.42)
	aura_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aura_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	aura_material.emission_enabled = true
	aura_material.emission = Color("ffbe42")
	aura_material.emission_energy_multiplier = 1.6

	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.58
	ring_mesh.outer_radius = 0.72
	aura_ring = MeshInstance3D.new()
	aura_ring.name = "AuraRing"
	aura_ring.mesh = ring_mesh
	aura_ring.material_override = aura_material
	aura_ring.position = Vector3(0.0, 0.05, 0.0)
	aura_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aura_ring.visible = false
	add_child(aura_ring)

	var shell_mesh := CylinderMesh.new()
	shell_mesh.top_radius = 0.56
	shell_mesh.bottom_radius = 0.68
	shell_mesh.height = 2.15
	shell_mesh.cap_top = false
	shell_mesh.cap_bottom = false
	aura_shell = MeshInstance3D.new()
	aura_shell.name = "AuraShell"
	aura_shell.mesh = shell_mesh
	aura_field.shader = preload("res://scenes/actors/knight_aura.gdshader")
	aura_shell.material_override = aura_field
	aura_shell.position = Vector3(0.0, 1.08, 0.0)
	aura_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aura_shell.visible = false
	add_child(aura_shell)
