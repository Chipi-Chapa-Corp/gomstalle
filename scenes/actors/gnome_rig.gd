extends Node3D
class_name GnomeRig

const SunRelic := preload("res://scenes/actors/sun_relic.gd")
const GnomeFoot := preload("res://scenes/actors/gnome_foot.gd")
const GnomeHeadwear := preload("res://scenes/actors/gnome_headwear.gd")
const FolkGnome := preload("res://scenes/actors/folk/gnome.gd")
const GNOME_SCENE := preload("res://assets/characters/gnome_stylized.glb")
const HAT_STYLES := GnomeHeadwear.STYLES
const FOLK_ORDER := [0, 2, 1, 3, 4]
const MODEL_SCALE := Vector3(0.46, 0.41, 0.46)

static var _fitted_sleeves: ArrayMesh

var headwear: GnomeHeadwear
var physical_root: Node3D
var model_root: Node3D
var folk_gnome: Node3D
var _folk_variant: int = -1
var skeleton: Skeleton3D
var anim_player: AnimationPlayer
var right_hand: Node3D
var spirit_root: Node3D
var spirit_wings: Array[Node3D] = []
var spirit_motes: Array[Node3D] = []
var spirit_light: OmniLight3D

var hat_badge_ring: MeshInstance3D
var hat_badge_material: StandardMaterial3D
var held_visuals: Dictionary = {}

var aura_ring: MeshInstance3D
var aura_shell: MeshInstance3D
var aura_material: StandardMaterial3D
var aura_remaining: float = 0.0
var aura_total: float = 0.0

var current_hat_index: int = 0
var current_held_item: StringName = &"none"
var current_anim_name: StringName = &"Idle"
var crouched_state: bool = false
var spirit_mode: bool = false
var frozen_statue: bool = false
var is_built: bool = false
var rig_clock: float = 0.0
var _saved_materials: Dictionary = {}

var _feet: Array[GnomeFoot] = []
var _last_position: Vector3
var _airborne := false
var _body: CharacterBody3D
var _ground_probe: RayCast3D
var _clearance_probe: RayCast3D
var _duck_hold := 0.0
var _duck := 0.0
var _level_time := 0.0
var _landing := 0.0
var _action: StringName
var _action_time := 0.0
var _upper_arm: int
var _lower_arm: int
var _hand: int
var _left_upper_arm: int
var _left_lower_arm: int
var _closed_hand: Dictionary[int, Quaternion] = {}
var _head: int
var _head_lift := 0.0
var _chest: int
var _twist := 0.0
var _arm_targets: Dictionary[int, Vector3] = {}
var _wing_phase := 0.0

func _ready() -> void:
	var actor := get_parent().get_parent() as CharacterBody3D
	if actor and actor.is_multiplayer_authority():
		_body = actor
	else:
		_ground_probe = _make_probe(Vector3.UP * 0.16, Vector3.DOWN * 0.28)
	_clearance_probe = _make_probe(Vector3.UP * 0.35, Vector3(0.0, 0.63, -0.34))
	_last_position = global_position
	if not is_built:
		setup(current_hat_index)

func _make_probe(origin: Vector3, direction: Vector3) -> RayCast3D:
	var probe := RayCast3D.new()
	probe.position = origin
	probe.target_position = direction
	probe.collision_mask = 1
	add_child(probe)
	return probe

func _process(delta: float) -> void:
	if aura_remaining > 0.0:
		aura_remaining = maxf(aura_remaining - delta, 0.0)
		if aura_remaining <= 0.0:
			aura_ring.visible = false
			aura_shell.visible = false
		else:
			var fade_ratio: float = clampf(aura_remaining / maxf(aura_total * 0.25, 0.05), 0.0, 1.0)
			var pulse: float = 0.75 + 0.25 * sin(aura_remaining * 8.0)
			aura_material.albedo_color.a = 0.44 * fade_ratio * pulse
			aura_material.emission_energy_multiplier = 1.8 * fade_ratio * pulse

func setup(hat_index: int = 0) -> void:
	if not is_built:
		_build_physical_body()
		_build_held_items()
		_build_spirit_wisp()
		_build_aura()
		is_built = true
	set_hat_color(hat_index)
	set_held_visual(current_held_item)
	set_crouched(crouched_state)
	set_spirit_mode(spirit_mode)
	set_frozen_statue(frozen_statue)

func configure(hat_index: int = 0) -> void:
	setup(hat_index)

func set_hat_color(hat_index: int) -> void:
	current_hat_index = posmod(hat_index, HAT_STYLES.size())
	if not is_built:
		setup(current_hat_index)
		return
	var color: Color = HAT_STYLES[current_hat_index]["hat"]
	hat_badge_material.albedo_color = color
	hat_badge_material.emission = color
	headwear.fit(current_hat_index)
	_mount_folk_gnome(FOLK_ORDER[current_hat_index])

func set_crouched(crouched: bool) -> void:
	crouched_state = crouched

func set_spirit_mode(is_spirit: bool) -> void:
	spirit_mode = is_spirit
	if is_spirit:
		crouched_state = false
		_airborne = false
		_level_time = 0.0
		set_frozen_statue(false)
	if not is_built:
		return
	physical_root.visible = not is_spirit
	spirit_root.visible = is_spirit

func set_frozen_statue(frozen: bool) -> void:
	frozen_statue = frozen
	if not is_built:
		return
	var clay := ClayStatues.glaze_material()
	if frozen:
		if _saved_materials.is_empty():
			for node in model_root.find_children("*", "MeshInstance3D", true, false):
				var visual := node as MeshInstance3D
				_saved_materials[visual] = visual.material_override
				visual.material_override = clay
		if folk_gnome != null:
			folk_gnome.animate(0.05, 0.0, &"pose", 1.0)
			folk_gnome.clay = 1.0
			folk_gnome._flesh()
		hat_badge_ring.visible = false
		for visual_key in held_visuals.keys():
			(held_visuals[visual_key] as Node3D).visible = false
	else:
		if not _saved_materials.is_empty():
			for visual: MeshInstance3D in _saved_materials:
				if is_instance_valid(visual):
					visual.material_override = _saved_materials[visual]
			_saved_materials.clear()
		if folk_gnome != null:
			folk_gnome.clay = 0.0
			folk_gnome._flesh()
		hat_badge_ring.visible = not spirit_mode
		set_held_visual(current_held_item)

func set_held_visual(item_kind: StringName) -> void:
	current_held_item = item_kind
	if not is_built:
		return
	for visual_key in held_visuals.keys():
		var item_node: Node3D = held_visuals[visual_key]
		item_node.visible = visual_key == item_kind

func set_aura(color: Color, duration: float) -> void:
	if duration <= 0.0:
		aura_remaining = 0.0
		aura_total = 0.0
		aura_ring.visible = false
		aura_shell.visible = false
		return
	aura_total = duration
	aura_remaining = duration
	aura_material.albedo_color = Color(color.r, color.g, color.b, 0.44)
	aura_material.emission = color
	aura_material.emission_energy_multiplier = 1.8
	aura_ring.visible = true
	aura_shell.visible = true

func animate(delta: float, move_speed: float, action: StringName, _phase: float) -> void:
	rig_clock += delta
	var blend_weight := 1.0 - exp(-18.0 * delta)
	var travel := global_position - _last_position
	_last_position = global_position
	if spirit_mode:
		_animate_spirit(delta, blend_weight, clampf(move_speed / 4.2, 0.0, 1.5))
		return
	if frozen_statue:
		hat_badge_ring.visible = false
		if folk_gnome != null:
			folk_gnome.animate(delta, 0.0, &"pose", 1.0)
		return
	if _action != action:
		_action = action
		_action_time = 0.0
	_action_time += delta
	var carried := action == &"carried" or action == &"wriggle"
	var sitting := carried or action == &"caged"
	if sitting or action == &"cheer":
		crouched_state = false
	var crouching := crouched_state or action == &"crouch" or action == &"plant"
	var relocated := travel.length_squared() > 1.0
	_update_airborne(delta, travel, sitting or relocated)
	if relocated:
		_clearance_probe.force_raycast_update()
	if _clearance_probe.is_colliding() and _clearance_probe.get_collision_normal().y < -0.8:
		_duck_hold = 0.12
	else:
		_duck_hold = maxf(0.0, _duck_hold - delta)
	var tucked := _airborne and _duck_hold > 0.0

	var clip := &"Idle"
	var rate := 1.0
	var stride := 0.0
	var target_height := 0.008
	var target_rotation := Vector3.ZERO
	if sitting:
		clip = &"Sitting_Idle"
		target_height = -0.18 if carried else 0.001
		if action == &"wriggle":
			target_rotation = Vector3(sin(_action_time * 24.0) * 0.18, 0.0, sin(_action_time * 20.0) * 0.35)
	elif action == &"cheer":
		clip = &"Dance"
	elif action == &"stun":
		clip = &"Hit_Chest"
		rate = 0.5
	elif action == &"dash":
		clip = &"Roll"
		rate = 3.6
	elif tucked:
		clip = &"Crouch_Idle"
		target_height = 0.004
	elif _airborne:
		clip = &"Jump"
		target_height = 0.07
	elif crouching:
		clip = &"Crouch_Idle"
		target_height = 0.004
		if move_speed > 0.15:
			clip = &"Crouch_Fwd"
			stride = 0.82
	elif action == &"channel":
		clip = &"Interact"
		rate = 1.5
	elif move_speed > 4.6:
		clip = &"Sprint"
		stride = 2.64
	elif move_speed > 1.6:
		clip = &"Jog_Fwd"
		stride = 2.36
	elif move_speed > 0.15:
		clip = &"Walk"
		stride = 0.67

	if clip != current_anim_name or (clip == &"Interact" and not anim_player.is_playing()):
		current_anim_name = clip
		var fade := 0.04 if clip == &"Roll" else 0.1
		anim_player.play(clip, 0.025 if tucked else fade)
		for foot in _feet:
			foot.release()
	if stride > 0.0:
		var distance := Vector2(travel.x, travel.z).length()
		var speed := distance / maxf(delta, 0.001) if distance > 0.0 and distance < 1.0 else move_speed
		rate = clampf(speed, 0.25, 10.0) * anim_player.current_animation_length / stride
	anim_player.speed_scale = rate
	anim_player.advance(delta)
	hat_badge_ring.visible = not carried
	var height_scale := 0.75 if crouching or tucked else 1.0
	height_scale -= 0.12 * _landing
	var height_blend := 1.0 - exp(-32.0 * delta) if tucked else blend_weight
	model_root.scale.y = lerpf(model_root.scale.y, MODEL_SCALE.y * height_scale, height_blend)
	var body_height := lerpf(model_root.position.y + _duck, target_height, blend_weight)
	var ducking := _duck_hold > 0.0 and not (sitting or crouching or _airborne or action == &"dash")
	var duck_step := 1.0 if relocated else delta * (1.6 if ducking else 0.65)
	_duck = move_toward(_duck, 0.07 if ducking else 0.0, duck_step)
	if clip == &"Roll":
		var roll_phase := anim_player.current_animation_position / anim_player.current_animation_length
		body_height = 0.008 + 0.096 * (1.0 - smoothstep(0.0, 0.16, absf(roll_phase - 0.30)))
	model_root.position.y = body_height - _duck
	model_root.rotation.x = lerpf(model_root.rotation.x, target_rotation.x, blend_weight)
	model_root.rotation.z = lerpf(model_root.rotation.z, target_rotation.z, blend_weight)
	if not (_airborne or sitting or clip == &"Roll" or clip == &"Dance"):
		var normal := _body.get_floor_normal() if _body else _ground_probe.get_collision_normal()
		var ground := Plane(normal if normal.y > 0.5 else Vector3.UP, global_position)
		var cycle := anim_player.current_animation_position / anim_player.current_animation_length if clip == &"Crouch_Fwd" else -1.0
		for foot in _feet:
			foot.step(delta, ground, _duck, cycle)
	_head_lift = lerpf(_head_lift, 0.21 if crouching or tucked else 0.0, blend_weight)
	if _head_lift > 0.001 and anim_player.is_playing():
		var neck := skeleton.get_bone_global_pose(skeleton.get_bone_parent(_head))
		var axis := (neck.basis.inverse() * Vector3.RIGHT).normalized()
		skeleton.set_bone_pose_rotation(_head, Quaternion(axis, -_head_lift) * skeleton.get_bone_pose_rotation(_head))
	_animate_arms(action, blend_weight)
	if folk_gnome != null:
		var folk_action := _map_folk_action(action, crouching, _airborne, move_speed)
		folk_gnome.animate(delta, move_speed, folk_action, _phase)
		folk_gnome.position.y = -0.14 if carried else 0.0

func _map_folk_action(action: StringName, crouching: bool, airborne: bool, move_speed: float) -> StringName:
	match action:
		&"carried", &"wriggle":
			return &"carried"
		&"caged":
			return &"caged"
		&"cheer":
			return &"cheer"
		&"stun":
			return &"stun"
		&"dash":
			return &"dash"
		&"channel", &"use_gadget", &"plant":
			return &"rescue"
		&"freeze":
			return &"pose"
	if airborne:
		return &"jump"
	if crouching:
		return &"crouch"
	if move_speed > 0.15:
		return &"run"
	return &"idle"

func _mount_folk_gnome(variant_index: int) -> void:
	if _folk_variant == variant_index and is_instance_valid(folk_gnome):
		return
	if is_instance_valid(folk_gnome):
		folk_gnome.queue_free()
	_folk_variant = variant_index
	folk_gnome = FolkGnome.new()
	folk_gnome.name = "FolkGnome"
	folk_gnome.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	physical_root.add_child(folk_gnome)
	folk_gnome.setup(variant_index)
	if frozen_statue:
		folk_gnome.animate(0.05, 0.0, &"pose", 1.0)
		folk_gnome.clay = 1.0
		folk_gnome._flesh()

func _update_airborne(delta: float, travel: Vector3, reset: bool) -> void:
	if reset:
		for foot in _feet:
			foot.release()
		_airborne = false
		_landing = 0.0
		_level_time = 0.0
		_duck_hold = 0.0
		return
	var was_airborne := _airborne
	if _body:
		_airborne = not _body.is_on_floor()
	elif _ground_probe.is_colliding():
		_airborne = false
	else:
		var vertical := absf(travel.y)
		_level_time = _level_time + delta if vertical < delta * 0.18 else 0.0
		if vertical > 1.2 * delta:
			_airborne = true
		elif _level_time > 0.05:
			_airborne = false
	_landing = 1.0 if was_airborne and not _airborne else _landing * exp(-delta * 15.0)

func _animate_arms(action: StringName, blend_weight: float) -> void:
	var holding := held_visuals.has(current_held_item)
	var reach := action == &"channel" or action == &"use_gadget"
	var upper := Vector3.ZERO
	var lower := Vector3.ZERO
	var left_upper := Vector3.ZERO
	var left_lower := Vector3.ZERO
	var twist := 0.0
	if holding:
		upper = Vector3(-0.57, -0.75, 0.42)
		lower = Vector3(-0.08, 0.13, 1.0)
		if current_anim_name == &"Crouch_Fwd" or current_anim_name == &"Crouch_Idle":
			upper = Vector3(-0.63, -0.62, 0.53)
			lower = Vector3(-0.08, -0.32, 1.0)
		elif action == &"dash":
			upper = Vector3(-0.82, -0.26, 0.48)
			lower = Vector3(-0.34, 0.40, 1.0)
	if reach:
		var push := sin(_action_time * 11.0)
		upper = Vector3(-0.24, -0.58 + 0.24 * push, 0.78)
		lower = Vector3(0.5, 0.35 - 0.28 * push, 1.0)
		if action == &"channel":
			left_upper = Vector3(0.24, -0.5 - 0.24 * push, 0.80)
			left_lower = Vector3(-0.5, 0.16 + 0.28 * push, 1.0)
	elif action == &"plant":
		upper = Vector3(-0.42, -0.48, 0.78)
		lower = Vector3(0.16, -0.88, 0.50)
	elif action == &"wriggle":
		var pull := sin(_action_time * 22.0)
		upper = Vector3(-0.92, 0.88 * pull, 0.42)
		lower = Vector3(0.08, 0.95, 0.22)
		left_upper = Vector3(0.87, -0.9 * pull, 0.28)
		left_lower = Vector3(-0.14, 0.91, 0.32)
		twist = 0.32 * pull
	elif action == &"caged" and not holding:
		upper = Vector3(-0.08, -0.85, 0.56)
		lower = Vector3(0.62, 0.22, 0.80)
		left_upper = Vector3(0.08, -0.85, 0.56)
		left_lower = Vector3(-0.62, 0.22, 0.80)
	elif action == &"stun":
		left_upper = Vector3(0.06, -0.88, 0.46)
		left_lower = Vector3(-0.89, 0.55, 0.36)
		twist = 0.28 * exp(-_action_time * 1.4)
	elif action == &"cheer":
		var wave := sin(_action_time * 8.0)
		left_upper = Vector3(0.82, 0.50 + wave * 0.38, 0.26)
		left_lower = Vector3(-0.1 + wave * 0.35, 1.0, 0.16)

	_twist = lerpf(_twist, twist, blend_weight)
	if absf(_twist) > 0.001 and anim_player.is_playing():
		skeleton.set_bone_pose_rotation(_chest, skeleton.get_bone_pose_rotation(_chest) * Quaternion(Vector3.UP, _twist))
	_aim_arm(_upper_arm, upper, blend_weight)
	_aim_arm(_lower_arm, lower, blend_weight)
	_aim_arm(_left_upper_arm, left_upper, blend_weight)
	_aim_arm(_left_lower_arm, left_lower, blend_weight)
	if holding:
		for finger in _closed_hand:
			skeleton.set_bone_pose_rotation(finger, _closed_hand[finger])
		var grip := Vector3(-0.46, 0.96, 0.88 if reach else 0.30)
		if crouched_state and not reach:
			grip = Vector3(-0.78, 0.82, 0.39)
		var palm := skeleton.get_bone_global_pose(_hand)
		right_hand.basis = palm.basis.inverse() * Basis(Quaternion(Vector3.UP, grip.normalized()))

func _aim_arm(bone: int, direction: Vector3, blend_weight: float) -> void:
	var aim: Vector3 = _arm_targets.get(bone, Vector3.ZERO)
	aim = aim.lerp(direction.normalized(), blend_weight)
	_arm_targets[bone] = aim
	var weight := aim.length()
	if weight < 0.005:
		return
	var parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone))
	var pose := skeleton.get_bone_pose_rotation(bone)
	var target := (parent.basis.inverse() * aim).normalized()
	var rotate := Quaternion((pose * Vector3.UP).normalized(), target)
	skeleton.set_bone_pose_rotation(bone, pose.slerp(rotate * pose, minf(weight, 1.0)))

func _animate_spirit(delta: float, blend_weight: float, speed_ratio: float) -> void:
	var hover_y: float = 0.58 + sin(rig_clock * 4.0) * 0.09
	spirit_root.position.y = lerpf(spirit_root.position.y, hover_y, blend_weight)
	spirit_root.rotation.y = sin(rig_clock * 1.7) * 0.25
	var flap_speed: float = 16.0 + speed_ratio * 8.0
	_wing_phase = fposmod(_wing_phase + delta * flap_speed, TAU)
	var flap_angle := sin(_wing_phase) * 0.62
	for wing_index in range(spirit_wings.size()):
		var side_sign: float = -1.0 if wing_index % 2 == 0 else 1.0
		var sweep := 0.38 + flap_angle if wing_index < 2 else -0.46 + flap_angle * 0.55
		spirit_wings[wing_index].rotation.z = side_sign * sweep
	for mote_index in range(spirit_motes.size()):
		var orbit_angle: float = rig_clock * 3.1 + float(mote_index) * TAU / 3.0
		spirit_motes[mote_index].position = Vector3(cos(orbit_angle) * 0.16, sin(orbit_angle * 1.7) * 0.06, sin(orbit_angle) * 0.16)

func _build_physical_body() -> void:
	physical_root = Node3D.new()
	physical_root.name = "PhysicalGnome"
	add_child(physical_root)

	model_root = GNOME_SCENE.instantiate()
	model_root.name = "GnomeModel"
	model_root.scale = MODEL_SCALE
	model_root.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	physical_root.add_child(model_root)

	skeleton = model_root.get_node("Armature/Skeleton3D")
	headwear = GnomeHeadwear.new(skeleton)
	_fit_sleeves()
	for node in skeleton.get_children():
		if node is MeshInstance3D:
			(node as MeshInstance3D).visible = false
	anim_player = model_root.get_node("AnimationPlayer")
	anim_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	anim_player.play(current_anim_name)
	anim_player.advance(0.1)
	_feet = [GnomeFoot.new(skeleton, "l"), GnomeFoot.new(skeleton, "r")]
	_upper_arm = skeleton.find_bone("upperarm_r")
	_lower_arm = skeleton.find_bone("lowerarm_r")
	_hand = skeleton.find_bone("hand_r")
	_left_upper_arm = skeleton.find_bone("upperarm_l")
	_left_lower_arm = skeleton.find_bone("lowerarm_l")
	_chest = skeleton.find_bone("spine_03")
	_head = skeleton.find_bone("Head")
	_cache_grip(_hand)

	var hand_attach := BoneAttachment3D.new()
	hand_attach.name = "RightHandAttachment"
	hand_attach.bone_name = "hand_r"
	skeleton.add_child(hand_attach)
	right_hand = Node3D.new()
	right_hand.name = "RightHandSocket"
	right_hand.position = Vector3(-0.028, 0.085, 0.011)
	right_hand.rotation.x = PI * 0.5
	hand_attach.add_child(right_hand)

	hat_badge_material = StandardMaterial3D.new()
	hat_badge_material.albedo_color = Color("d93232")
	hat_badge_material.emission_enabled = true
	hat_badge_material.emission = Color("d93232")
	hat_badge_material.emission_energy_multiplier = 0.85
	var badge_torus := TorusMesh.new()
	badge_torus.rings = 32
	badge_torus.ring_segments = 8
	badge_torus.inner_radius = 0.19
	badge_torus.outer_radius = 0.22
	hat_badge_ring = MeshInstance3D.new()
	hat_badge_ring.name = "HatTeamRing"
	hat_badge_ring.mesh = badge_torus
	hat_badge_ring.material_override = hat_badge_material
	hat_badge_ring.position = Vector3(0.0, 0.02, 0.0)
	hat_badge_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physical_root.add_child(hat_badge_ring)

func _cache_grip(parent: int) -> void:
	for finger in skeleton.get_bone_children(parent):
		_closed_hand[finger] = skeleton.get_bone_pose_rotation(finger)
		_cache_grip(finger)

func _fit_sleeves() -> void:
	var sleeves: MeshInstance3D = skeleton.get_node("Male_Peasant_Arms")
	if not _fitted_sleeves:
		var arrays := sleeves.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var left := skeleton.get_bone_global_rest(skeleton.find_bone("lowerarm_l"))
		var right := skeleton.get_bone_global_rest(skeleton.find_bone("lowerarm_r"))
		for index in vertices.size():
			var joint := left if vertices[index].x > 0.0 else right
			var distance := (vertices[index] - joint.origin).dot(joint.basis.y)
			vertices[index] += joint.basis.y * 0.10 * smoothstep(-0.02, 0.03, distance)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		_fitted_sleeves = ArrayMesh.new()
		_fitted_sleeves.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_fitted_sleeves.surface_set_material(0, sleeves.mesh.surface_get_material(0))
	sleeves.mesh = _fitted_sleeves

func _build_held_items() -> void:
	var wood_material := StandardMaterial3D.new()
	wood_material.albedo_color = Color("7a5330")
	wood_material.roughness = 0.78

	var net_hoop_material := StandardMaterial3D.new()
	net_hoop_material.albedo_color = Color("ff78b4")
	net_hoop_material.emission_enabled = true
	net_hoop_material.emission = Color("ff5fa8")
	net_hoop_material.emission_energy_multiplier = 0.8

	var net_mesh_material := StandardMaterial3D.new()
	net_mesh_material.albedo_color = Color(1.0, 0.72, 0.86, 0.65)
	net_mesh_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	net_mesh_material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var net_node := Node3D.new()
	net_node.name = "ItemNet"
	right_hand.add_child(net_node)
	net_node.add_child(_make_cylinder(0.015, 0.018, 0.39, wood_material, Vector3(0.0, 0.14, 0.0)))
	var hoop_torus := TorusMesh.new()
	hoop_torus.rings = 24
	hoop_torus.ring_segments = 6
	hoop_torus.inner_radius = 0.115
	hoop_torus.outer_radius = 0.140
	var hoop_instance := MeshInstance3D.new()
	hoop_instance.mesh = hoop_torus
	hoop_instance.material_override = net_hoop_material
	hoop_instance.position = Vector3(0.0, 0.46, 0.0)
	hoop_instance.rotation.x = PI * 0.5
	net_node.add_child(hoop_instance)
	var net_bag := _make_cylinder(0.022, 0.123, 0.20, net_mesh_material, Vector3(0.0, 0.46, 0.10))
	net_bag.rotation.x = PI * 0.5
	net_node.add_child(net_bag)
	held_visuals[&"net"] = net_node

	var relic_node := Node3D.new()
	relic_node.name = "ItemRelic"
	right_hand.add_child(relic_node)
	var crystal := MeshInstance3D.new()
	crystal.mesh = SunRelic.mesh()
	crystal.scale = Vector3.ONE * SunRelic.HELD_SCALE
	crystal.position.y = 0.198
	relic_node.add_child(_make_cylinder(0.042, 0.027, 0.142, wood_material, Vector3(0.0, 0.025, 0.0)))
	relic_node.add_child(crystal)
	held_visuals[&"relic"] = relic_node

	var spore_material := StandardMaterial3D.new()
	spore_material.albedo_color = Color("8c52e0")
	spore_material.emission_enabled = true
	spore_material.emission = Color("a66cff")
	spore_material.emission_energy_multiplier = 1.2
	var smoke_node := Node3D.new()
	smoke_node.name = "ItemSmoke"
	right_hand.add_child(smoke_node)
	smoke_node.add_child(_make_cylinder(0.032, 0.023, 0.12, wood_material, Vector3(0.0, 0.01, 0.0)))
	smoke_node.add_child(_make_sphere(0.078, spore_material, Vector3(0.0, 0.13, 0.0)))
	smoke_node.add_child(_make_cylinder(0.017, 0.026, 0.055, wood_material, Vector3(0.0, 0.22, 0.0)))
	held_visuals[&"smoke"] = smoke_node

	var brass_whistle_material := StandardMaterial3D.new()
	brass_whistle_material.albedo_color = Color("f0c44d")
	brass_whistle_material.metallic = 0.90
	brass_whistle_material.roughness = 0.22
	var whistle_node := Node3D.new()
	whistle_node.name = "ItemWhistle"
	right_hand.add_child(whistle_node)
	var whistle_tube := _make_cylinder(0.022, 0.039, 0.15, brass_whistle_material, Vector3(0.0, 0.03, -0.035))
	whistle_tube.rotation.x = PI * 0.5
	whistle_node.add_child(whistle_tube)
	held_visuals[&"whistle"] = whistle_node

	var brew_glass_material := StandardMaterial3D.new()
	brew_glass_material.albedo_color = Color("52f09c")
	brew_glass_material.emission_enabled = true
	brew_glass_material.emission = Color("3be88b")
	brew_glass_material.emission_energy_multiplier = 2.0
	var brew_node := Node3D.new()
	brew_node.name = "ItemBrew"
	right_hand.add_child(brew_node)
	brew_node.add_child(_make_cylinder(0.032, 0.023, 0.12, wood_material, Vector3(0.0, 0.015, 0.0)))
	brew_node.add_child(_make_sphere(0.069, brew_glass_material, Vector3(0.0, 0.13, 0.0)))
	brew_node.add_child(_make_cylinder(0.032, 0.026, 0.07, brew_glass_material, Vector3(0.0, 0.206, 0.0)))
	brew_node.add_child(_make_cylinder(0.028, 0.024, 0.028, wood_material, Vector3(0.0, 0.25, 0.0)))
	held_visuals[&"brew"] = brew_node

	var mushroom := preload("res://assets/quaternius/nature/Mushroom_Common.gltf").instantiate() as Node3D
	mushroom.name = "ItemMushroom"
	mushroom.scale = Vector3.ONE * 0.32
	right_hand.add_child(mushroom)
	held_visuals[&"mushroom"] = mushroom

	var catalyst := Node3D.new()
	catalyst.name = "ItemCatalyst"
	right_hand.add_child(catalyst)
	catalyst.add_child(_make_cylinder(0.045, 0.025, 0.14, brass_whistle_material, Vector3(0.0, 0.025, 0.0)))
	catalyst.add_child(_make_cylinder(0.0, 0.076, 0.14, spore_material, Vector3(0.0, 0.165, 0.0)))
	held_visuals[&"catalyst"] = catalyst

	for visual_key in held_visuals.keys():
		var item_node: Node3D = held_visuals[visual_key]
		item_node.visible = false

func _build_spirit_wisp() -> void:
	spirit_root = Node3D.new()
	spirit_root.name = "SpiritWisp"
	spirit_root.position = Vector3(0.0, 0.56, 0.0)
	spirit_root.visible = false
	add_child(spirit_root)

	var core_material := StandardMaterial3D.new()
	core_material.albedo_color = Color("b8fdff")
	core_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_material.emission_enabled = true
	core_material.emission = Color("5ef2ff")
	core_material.emission_energy_multiplier = 3.2

	var halo_material := StandardMaterial3D.new()
	halo_material.albedo_color = Color(0.32, 0.94, 1.0, 0.34)
	halo_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD

	var wing_material := StandardMaterial3D.new()
	wing_material.albedo_color = Color(0.68, 0.98, 1.0, 0.58)
	wing_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wing_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wing_material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var wisp_core := _make_sphere(0.085, core_material, Vector3.ZERO)
	wisp_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spirit_root.add_child(wisp_core)
	var wisp_halo := _make_sphere(0.155, halo_material, Vector3.ZERO)
	wisp_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	spirit_root.add_child(wisp_halo)

	var wing_configs: Array[Dictionary] = [
		{"pos": Vector3(-0.07, 0.04, 0.02), "size": Vector3(0.18, 0.008, 0.08), "offset": Vector3(-0.09, 0.0, 0.0)},
		{"pos": Vector3(0.07, 0.04, 0.02), "size": Vector3(0.18, 0.008, 0.08), "offset": Vector3(0.09, 0.0, 0.0)},
		{"pos": Vector3(-0.06, -0.02, 0.04), "size": Vector3(0.13, 0.008, 0.06), "offset": Vector3(-0.065, 0.0, 0.0)},
		{"pos": Vector3(0.06, -0.02, 0.04), "size": Vector3(0.13, 0.008, 0.06), "offset": Vector3(0.065, 0.0, 0.0)},
	]
	for wing_spec in wing_configs:
		var wing_pivot := Node3D.new()
		wing_pivot.position = wing_spec["pos"]
		spirit_root.add_child(wing_pivot)
		var wing_plate := _make_sphere(0.5, wing_material, wing_spec["offset"])
		wing_plate.scale = wing_spec["size"]
		wing_plate.rotation.x = -0.55
		wing_plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wing_pivot.add_child(wing_plate)
		spirit_wings.append(wing_pivot)

	for mote_index in range(3):
		var mote_orb := _make_sphere(0.022, hat_badge_material, Vector3(0.16, 0.0, 0.0))
		mote_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spirit_root.add_child(mote_orb)
		spirit_motes.append(mote_orb)

	spirit_light = OmniLight3D.new()
	spirit_light.light_color = Color("5ef2ff")
	spirit_light.light_energy = 1.45
	spirit_light.omni_range = 4.2
	spirit_root.add_child(spirit_light)

func _build_aura() -> void:
	aura_material = StandardMaterial3D.new()
	aura_material.albedo_color = Color(0.32, 0.94, 0.56, 0.44)
	aura_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aura_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	aura_material.emission_enabled = true
	aura_material.emission = Color("4de094")
	aura_material.emission_energy_multiplier = 1.8
	aura_material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var ring_mesh := TorusMesh.new()
	ring_mesh.rings = 32
	ring_mesh.ring_segments = 8
	ring_mesh.inner_radius = 0.26
	ring_mesh.outer_radius = 0.35
	aura_ring = MeshInstance3D.new()
	aura_ring.name = "AuraRing"
	aura_ring.mesh = ring_mesh
	aura_ring.material_override = aura_material
	aura_ring.position = Vector3(0.0, 0.04, 0.0)
	aura_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aura_ring.visible = false
	add_child(aura_ring)

	var shell_mesh := CylinderMesh.new()
	shell_mesh.top_radius = 0.22
	shell_mesh.bottom_radius = 0.30
	shell_mesh.height = 0.78
	aura_shell = MeshInstance3D.new()
	aura_shell.name = "AuraShell"
	aura_shell.mesh = shell_mesh
	aura_shell.material_override = aura_material
	aura_shell.position = Vector3(0.0, 0.39, 0.0)
	aura_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aura_shell.visible = false
	add_child(aura_shell)

func _make_cylinder(top_rad: float, bottom_rad: float, cyl_height: float, material: Material, local_pos: Vector3) -> MeshInstance3D:
	var cyl_mesh := CylinderMesh.new()
	cyl_mesh.radial_segments = 12
	cyl_mesh.top_radius = top_rad
	cyl_mesh.bottom_radius = bottom_rad
	cyl_mesh.height = cyl_height
	var instance := MeshInstance3D.new()
	instance.mesh = cyl_mesh
	instance.material_override = material
	instance.position = local_pos
	return instance

func _make_sphere(sphere_rad: float, material: Material, local_pos: Vector3) -> MeshInstance3D:
	var sphere_mesh := SphereMesh.new()
	sphere_mesh.radial_segments = 16
	sphere_mesh.rings = 8
	sphere_mesh.radius = sphere_rad
	sphere_mesh.height = sphere_rad * 2.0
	var instance := MeshInstance3D.new()
	instance.mesh = sphere_mesh
	instance.material_override = material
	instance.position = local_pos
	return instance
