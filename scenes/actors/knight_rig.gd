extends Node3D
class_name KnightRig

const KNIGHT_SCENE_PATH := "res://assets/characters/knight_stylized.glb"
const GRIPS_PATH := "res://scenes/actors/knight_grips.glb"
const LANTERN_PROP_PATH := "res://assets/cc0_polyhaven/Lantern_01/Lantern_01_1k.gltf"
const SWORD_PROP_PATH := "res://assets/quaternius/props/Sword_Bronze.gltf"
const LANTERN_HANDLE_HEIGHT := 0.294
const LANTERN_GRIP := Vector3(0.033, 0.087, 0.0)
const SWORD_GRIP := Vector3(-0.033, 0.087, 0.0)
const SWORD_HILT := Vector3(-0.7353, 1.31, 0.0027)
const HIDDEN_KNIGHT_PARTS: Array[String] = [
	"Icosphere",
]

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
var spring_solver: SpringChainSolver
var first_person_root: Node3D
var fp_left_pivot: Node3D
var fp_right_pivot: Node3D
var sack_mesh: Node3D
var lantern_pivot: Node3D
var lantern_hand: int
var lantern_omni: OmniLight3D
var lantern_spot: SpotLight3D
var archetype_ring: MeshInstance3D
var archetype_ring_mat: StandardMaterial3D

var aura_ring: MeshInstance3D
var aura_shell: MeshInstance3D
var aura_material: StandardMaterial3D
var aura_remaining: float = 0.0
var aura_total: float = 0.0

var first_person_mode: bool = false
var carrying_gnome: bool = false
var wriggle_intensity: float = 0.0
var current_archetype: int = 3
var current_anim_name: String = ""
var is_built: bool = false
var rig_clock: float = 0.0
var stride_phase: float = 0.0

func _ready() -> void:
	if not is_built:
		setup(current_archetype)

func _process(delta: float) -> void:
	if first_person_mode:
		var camera := get_viewport().get_camera_3d()
		first_person_root.global_transform = camera.global_transform.scaled_local(Vector3.ONE * 0.28)
	if aura_remaining > 0.0:
		aura_remaining = maxf(aura_remaining - delta, 0.0)
		if aura_remaining <= 0.0:
			aura_ring.visible = false
			aura_shell.visible = false
		else:
			var fade_ratio: float = clampf(aura_remaining / maxf(aura_total * 0.25, 0.05), 0.0, 1.0)
			var pulse: float = 0.75 + 0.25 * sin(aura_remaining * 7.0)
			aura_material.albedo_color.a = 0.42 * fade_ratio * pulse
			aura_material.emission_energy_multiplier = 1.6 * fade_ratio * pulse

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
	if archetype_ring_mat != null:
		archetype_ring_mat.albedo_color = palette["accent"]
		archetype_ring_mat.emission = palette["visor"]
	if model_root != null:
		var cape_node := _find_mesh_by_name(model_root, "Knight_Cape")
		if cape_node != null:
			var cape_mat := StandardMaterial3D.new()
			cape_mat.albedo_color = palette["accent"].darkened(0.24)
			cape_mat.roughness = 0.84
			cape_node.material_override = cape_mat
		var eyes_node := _find_mesh_by_name(model_root, "Knight_VisorEyes")
		if eyes_node != null:
			var eye_mat := StandardMaterial3D.new()
			eye_mat.albedo_color = palette["visor"]
			eye_mat.emission_enabled = true
			eye_mat.emission = palette["visor"]
			eye_mat.emission_energy_multiplier = 4.2
			eyes_node.material_override = eye_mat

func set_first_person(enabled: bool) -> void:
	first_person_mode = enabled
	if not is_built:
		return
	if model_root != null:
		model_root.visible = not enabled
	if first_person_root != null:
		first_person_root.visible = enabled
	if sack_mesh != null:
		sack_mesh.visible = carrying_gnome and not enabled
	if archetype_ring != null:
		archetype_ring.visible = not enabled

func set_piercing_beam(enabled: bool) -> void:
	if lantern_spot != null:
		lantern_spot.visible = enabled

func set_carrying_gnome(carrying: bool, wriggle_strength: float = 0.0) -> void:
	carrying_gnome = carrying
	wriggle_intensity = clampf(wriggle_strength, 0.0, 2.0)
	if sack_mesh != null:
		sack_mesh.visible = carrying and not first_person_mode
		if not carrying:
			sack_mesh.rotation = Vector3.ZERO
			sack_mesh.scale = Vector3.ONE

func set_aura(color: Color, duration: float) -> void:
	if duration <= 0.0:
		aura_remaining = 0.0
		aura_total = 0.0
		aura_ring.visible = false
		aura_shell.visible = false
		return
	aura_total = duration
	aura_remaining = duration
	aura_material.albedo_color = Color(color.r, color.g, color.b, 0.42)
	aura_material.emission = color
	aura_material.emission_energy_multiplier = 1.6
	aura_ring.visible = true
	aura_shell.visible = true

func animate(delta: float, move_speed: float, action: StringName, phase: float) -> void:
	rig_clock += delta
	stride_phase = fmod(stride_phase + delta * move_speed * TAU / 3.1, TAU)
	var blend_weight: float = clampf(delta * 14.0, 0.0, 1.0)
	var speed_ratio: float = clampf(move_speed / 5.2, 0.0, 1.4)

	var desired_anim := "Idle_Torch"
	var anim_speed := 1.0
	var target_root_y := 0.0
	var target_root_rot := Vector3.ZERO

	if action == &"attack" or action == &"smash":
		desired_anim = "Sword_Attack"
		anim_speed = 1.45 if action == &"attack" else 1.15
	elif action == &"stun":
		desired_anim = "Hit_Chest"
		anim_speed = 1.0
	elif action == &"roar":
		desired_anim = "Spell_Simple_Shoot"
		target_root_rot = Vector3(-0.12, sin(rig_clock * 28.0) * 0.04, 0.0)
	elif action == &"leap":
		desired_anim = "Jump"
		anim_speed = 1.3
		target_root_y = 0.10
		target_root_rot = Vector3(0.20, 0.0, 0.0)
	elif action == &"stoop":
		desired_anim = "Crouch_Fwd" if move_speed > 0.35 else "Crouch_Idle"
		target_root_y = -0.14
	elif action == &"run" or move_speed > 3.6:
		desired_anim = "Sprint"
		anim_speed = clampf(move_speed / 5.0, 0.85, 1.45)
	elif move_speed > 0.35:
		desired_anim = "Walk"
		anim_speed = clampf(move_speed / 3.0, 0.75, 1.35)

	if anim_player != null:
		var resolved_anim := _resolve_anim_name(desired_anim)
		if resolved_anim != "" and resolved_anim != current_anim_name:
			anim_player.play(resolved_anim, 0.16)
			current_anim_name = resolved_anim
		anim_player.speed_scale = anim_speed

	body_root.position.y = lerpf(body_root.position.y, target_root_y, blend_weight)
	body_root.rotation = body_root.rotation.lerp(target_root_rot, blend_weight)

	if spring_solver != null:
		var wind_dir := Vector3(sin(rig_clock * 1.9) * 0.55, 0.0, cos(rig_clock * 1.4) * 0.45)
		if action == &"attack" or action == &"smash":
			spring_solver.add_impulse(global_transform.basis * Vector3(0.0, 0.8, 2.2) * delta * 8.0)
		spring_solver.step(delta, wind_dir)

	if carrying_gnome and sack_mesh != null and sack_mesh.visible:
		var wriggle_freq: float = 11.0 + wriggle_intensity * 9.0
		var wriggle_amp: float = 0.09 + wriggle_intensity * 0.16
		sack_mesh.rotation = Vector3(
			sin(rig_clock * wriggle_freq) * wriggle_amp,
			cos(rig_clock * wriggle_freq * 0.75) * wriggle_amp * 0.85,
			sin(rig_clock * wriggle_freq * 1.25) * wriggle_amp
		)
		var pulse_scale: float = 1.0 + sin(rig_clock * wriggle_freq * 1.4) * (0.04 + wriggle_intensity * 0.05)
		sack_mesh.scale = Vector3(pulse_scale, 2.0 - pulse_scale, pulse_scale)

	var sway := sin(stride_phase) * speed_ratio
	var breath := sin(rig_clock * 2.4)
	lantern_pivot.rotation = Vector3(0.15 * sway - 0.16 * speed_ratio, 0.0, 0.05 * breath + 0.10 * sway)
	if first_person_mode:
		var strike := phase if action == &"attack" or action == &"smash" else 0.0
		var windup := smoothstep(0.0, 0.22, strike) * (1.0 - smoothstep(0.22, 0.45, strike))
		var cut := smoothstep(0.22, 0.53, strike) * (1.0 - smoothstep(0.57, 1.0, strike))
		var lift := 0.013 * sway + 0.006 * breath
		fp_left_pivot.position = Vector3(-0.532 - 0.022 * cut, 0.012 + lift, -0.57 - 0.018 * sway)
		fp_left_pivot.rotation = Vector3(0.045 * sway, 0.12, -0.04 * breath + 0.075 * sway)
		fp_right_pivot.position = Vector3(0.427 + 0.055 * windup - 0.16 * cut, -0.22 - lift + 0.08 * windup, -0.51 - 0.13 * cut)
		fp_right_pivot.rotation = Vector3(-0.56 + 0.32 * windup - 0.63 * cut, -0.10 + 0.46 * cut, -0.21 - 0.3 * windup + 0.66 * cut)

func _build_rig() -> void:
	body_root = Node3D.new()
	body_root.name = "BodyRoot"
	add_child(body_root)

	if ResourceLoader.exists(KNIGHT_SCENE_PATH):
		var packed_scene: PackedScene = load(KNIGHT_SCENE_PATH)
		if packed_scene != null:
			model_root = packed_scene.instantiate() as Node3D
	if model_root == null:
		model_root = Node3D.new()
	model_root.name = "KnightModel"
	model_root.scale = Vector3.ONE * 1.12
	model_root.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	body_root.add_child(model_root)
	_hide_meshes_by_name(model_root, HIDDEN_KNIGHT_PARTS)

	skeleton = _find_node_of_type(model_root, Skeleton3D) as Skeleton3D
	anim_player = _find_node_of_type(model_root, AnimationPlayer) as AnimationPlayer
	if anim_player != null:
		for anim_name in anim_player.get_animation_list():
			var anim_res: Animation = anim_player.get_animation(anim_name)
			if anim_res != null and anim_name.to_lower().find("attack") < 0:
				anim_res.loop_mode = Animation.LOOP_LINEAR
		var initial_idle := _resolve_anim_name("Idle")
		if initial_idle != "":
			anim_player.play(initial_idle)
			anim_player.advance(0.1)
			current_anim_name = initial_idle

	var sword: MeshInstance3D = skeleton.get_node("Knight_Sword")
	var skin := sword.skin.duplicate() as Skin
	var alignment := Basis(Vector3.RIGHT, PI / 2.0)
	for bind in skin.get_bind_count():
		if skin.get_bind_name(bind) == &"hand_r":
			skin.set_bind_pose(bind, Transform3D(alignment, SWORD_GRIP - alignment * SWORD_HILT))
			break
	sword.skin = skin

	lantern_hand = skeleton.find_bone("hand_l")
	lantern_pivot = Node3D.new()
	lantern_pivot.name = "LanternPivot"
	skeleton.add_child(lantern_pivot)
	lantern_pivot.add_child(_make_lantern(1.40))
	skeleton.skeleton_updated.connect(_hang_lantern)
	_hang_lantern()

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

	var sack_host := BoneAttachment3D.new()
	sack_host.name = "SackBoneAttachment"
	sack_host.bone_name = "spine_03"
	skeleton.add_child(sack_host)
	sack_mesh = Node3D.new()
	sack_mesh.name = "BurlapGnomeSack"
	var sack_mat := StandardMaterial3D.new()
	sack_mat.albedo_color = Color("8c6f4a")
	sack_mat.roughness = 0.94
	var sack_body := MeshInstance3D.new()
	var sphere_mesh := SphereMesh.new()
	sphere_mesh.radius = 0.28
	sphere_mesh.height = 0.64
	sack_body.mesh = sphere_mesh
	sack_body.material_override = sack_mat
	sack_mesh.add_child(sack_body)
	sack_mesh.position = Vector3(0.0, -0.10, 0.14)
	sack_mesh.visible = false
	sack_host.add_child(sack_mesh)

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

func _hang_lantern() -> void:
	lantern_pivot.position = skeleton.get_bone_global_pose(lantern_hand) * LANTERN_GRIP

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
	glow.emission = Color("ff9327")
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
	fp_left_pivot.add_child(_make_lantern(1.03))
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
	aura_material.cull_mode = BaseMaterial3D.CULL_DISABLED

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
	aura_shell = MeshInstance3D.new()
	aura_shell.name = "AuraShell"
	aura_shell.mesh = shell_mesh
	aura_shell.material_override = aura_material
	aura_shell.position = Vector3(0.0, 1.08, 0.0)
	aura_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aura_shell.visible = false
	add_child(aura_shell)

func _resolve_anim_name(target_name: String) -> String:
	if anim_player == null:
		return ""
	if anim_player.has_animation(target_name):
		return target_name
	var lower_target := target_name.to_lower()
	for candidate in anim_player.get_animation_list():
		if candidate.to_lower().find(lower_target) >= 0:
			return candidate
	var all_anims: PackedStringArray = anim_player.get_animation_list()
	return all_anims[0] if all_anims.size() > 0 else ""

func _find_node_of_type(root_node: Node, target_type: Variant) -> Node:
	if is_instance_of(root_node, target_type):
		return root_node
	for child_node in root_node.get_children():
		var found := _find_node_of_type(child_node, target_type)
		if found != null:
			return found
	return null

func _find_mesh_by_name(root_node: Node, mesh_name: String) -> MeshInstance3D:
	if root_node is MeshInstance3D and root_node.name == mesh_name:
		return root_node as MeshInstance3D
	for child_node in root_node.get_children():
		var found := _find_mesh_by_name(child_node, mesh_name)
		if found != null:
			return found
	return null

func _hide_meshes_by_name(root_node: Node, hidden_names: Array[String]) -> void:
	if root_node is MeshInstance3D and hidden_names.has(root_node.name):
		(root_node as MeshInstance3D).visible = false
	for child_node in root_node.get_children():
		_hide_meshes_by_name(child_node, hidden_names)
