extends Node3D
class_name GnomeRig

const GNOME_SCENE_PATH := "res://assets/characters/gnome_stylized.glb"
const HIDDEN_GNOME_PARTS: Array[String] = [
	"Icosphere",
]

const HAT_STYLES: Array[Dictionary] = [
	{
		"name": "Red Cap",
		"hat": Color("d93232"),
		"band": Color("f0d7a8"),
		"pompom": Color("fff4dc"),
	},
	{
		"name": "Royal Blue Pompom",
		"hat": Color("2b63d9"),
		"band": Color("ffd452"),
		"pompom": Color("ffe175"),
	},
	{
		"name": "Forest Green Scout",
		"hat": Color("2b8744"),
		"band": Color("d6a447"),
		"pompom": Color("c7e89e"),
	},
	{
		"name": "Ochre Trapper",
		"hat": Color("d98f26"),
		"band": Color("6e4427"),
		"pompom": Color("f5d293"),
	},
	{
		"name": "Violet Witch",
		"hat": Color("7d3ed1"),
		"band": Color("e0b3ff"),
		"pompom": Color("d8a6ff"),
	},
]

var physical_root: Node3D
var model_root: Node3D
var skeleton: Skeleton3D
var anim_player: AnimationPlayer
var spring_solver: SpringChainSolver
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
var current_anim_name: String = ""
var crouched_state: bool = false
var spirit_mode: bool = false
var is_built: bool = false
var rig_clock: float = 0.0

func _ready() -> void:
	if not is_built:
		setup(current_hat_index)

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

func set_hat_color(hat_index: int) -> void:
	current_hat_index = posmod(hat_index, HAT_STYLES.size())
	if not is_built:
		setup(current_hat_index)
		return
	var style: Dictionary = HAT_STYLES[current_hat_index]
	if hat_badge_material != null:
		hat_badge_material.albedo_color = style["hat"]
		hat_badge_material.emission = style["hat"]
	if model_root != null:
		var hat_node := _find_mesh_by_name(model_root, "Gnome_Hat")
		if hat_node != null:
			var hat_mat := StandardMaterial3D.new()
			hat_mat.albedo_color = style["hat"]
			hat_mat.roughness = 0.80
			hat_node.material_override = hat_mat

func set_crouched(crouched: bool) -> void:
	crouched_state = crouched

func set_spirit_mode(is_spirit: bool) -> void:
	spirit_mode = is_spirit
	if not is_built:
		return
	physical_root.visible = not is_spirit
	spirit_root.visible = is_spirit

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

func animate(delta: float, move_speed: float, action: StringName, phase: float) -> void:
	rig_clock += delta
	var blend_weight: float = clampf(delta * 16.0, 0.0, 1.0)
	var speed_ratio: float = clampf(move_speed / 4.2, 0.0, 1.5)

	if spirit_mode:
		_animate_spirit(blend_weight, speed_ratio)
		return

	var use_crouch: bool = crouched_state or action == &"crouch"
	var target_scale := Vector3(1.06, 0.72, 1.06) if use_crouch else Vector3.ONE
	var target_pos := Vector3.ZERO
	var target_rot := Vector3.ZERO
	var desired_anim := "Idle"
	var anim_speed := 1.0

	if action == &"dash":
		desired_anim = "Roll"
		anim_speed = 1.65
		target_scale = Vector3(0.95, 0.92, 1.10)
		target_rot = Vector3(0.24, 0.0, 0.0)
	elif use_crouch:
		desired_anim = "Crouch_Idle" if move_speed < 0.3 else "Crouch_Fwd"
		anim_speed = clampf(move_speed / 2.2, 0.8, 1.3)
	elif action == &"run" or move_speed > 3.2:
		desired_anim = "Sprint"
		anim_speed = clampf(move_speed / 3.6, 0.85, 1.55)
		target_pos.y = absf(cos(phase)) * 0.035 * speed_ratio
	elif move_speed > 0.3:
		desired_anim = "Walk"
		anim_speed = clampf(move_speed / 2.4, 0.75, 1.35)
	elif action == &"wriggle":
		desired_anim = "Hit_Chest"
		anim_speed = 2.0
		target_rot = Vector3(sin(rig_clock * 22.0) * 0.25, 0.0, cos(rig_clock * 19.0) * 0.25)
	elif action == &"carried" or action == &"caged":
		desired_anim = "Sitting_Idle"
		anim_speed = 0.8

	if anim_player != null:
		var resolved_anim := _resolve_anim_name(desired_anim)
		if resolved_anim != "" and resolved_anim != current_anim_name:
			anim_player.play(resolved_anim, 0.14)
			current_anim_name = resolved_anim
		anim_player.speed_scale = anim_speed

	physical_root.position = physical_root.position.lerp(target_pos, blend_weight)
	physical_root.scale = physical_root.scale.lerp(target_scale, blend_weight)
	physical_root.rotation = physical_root.rotation.lerp(target_rot, blend_weight)

	if spring_solver != null:
		var wind_dir := Vector3(sin(rig_clock * 2.5) * 0.45, 0.0, cos(rig_clock * 1.9) * 0.35)
		if action == &"dash":
			spring_solver.add_impulse(global_transform.basis * Vector3(0.0, 0.6, 2.5) * delta * 6.0)
		spring_solver.step(delta, wind_dir)

func _animate_spirit(blend_weight: float, speed_ratio: float) -> void:
	var hover_y: float = 0.58 + sin(rig_clock * 4.0) * 0.09
	spirit_root.position.y = lerpf(spirit_root.position.y, hover_y, blend_weight)
	spirit_root.rotation.y = sin(rig_clock * 1.7) * 0.25
	var flap_speed: float = 16.0 + speed_ratio * 8.0
	var flap_angle: float = sin(rig_clock * flap_speed) * 0.62
	for wing_index in range(spirit_wings.size()):
		var side_sign: float = -1.0 if wing_index % 2 == 0 else 1.0
		spirit_wings[wing_index].rotation.z = side_sign * flap_angle
	for mote_index in range(spirit_motes.size()):
		var orbit_angle: float = rig_clock * 3.1 + float(mote_index) * TAU / 3.0
		spirit_motes[mote_index].position = Vector3(cos(orbit_angle) * 0.16, sin(orbit_angle * 1.7) * 0.06, sin(orbit_angle) * 0.16)

func _build_physical_body() -> void:
	physical_root = Node3D.new()
	physical_root.name = "PhysicalGnome"
	add_child(physical_root)

	if ResourceLoader.exists(GNOME_SCENE_PATH):
		var packed_scene: PackedScene = load(GNOME_SCENE_PATH)
		if packed_scene != null:
			model_root = packed_scene.instantiate() as Node3D
	if model_root == null:
		model_root = Node3D.new()
	model_root.name = "GnomeModel"
	model_root.scale = Vector3(0.46, 0.41, 0.46)
	model_root.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	physical_root.add_child(model_root)
	_hide_meshes_by_name(model_root, HIDDEN_GNOME_PARTS)

	skeleton = _find_node_of_type(model_root, Skeleton3D) as Skeleton3D
	anim_player = _find_node_of_type(model_root, AnimationPlayer) as AnimationPlayer
	if anim_player != null:
		for anim_name in anim_player.get_animation_list():
			var anim_res: Animation = anim_player.get_animation(anim_name)
			if anim_res != null:
				anim_res.loop_mode = Animation.LOOP_LINEAR
		var initial_idle := _resolve_anim_name("Idle")
		if initial_idle != "":
			anim_player.play(initial_idle)
			anim_player.advance(0.1)
			current_anim_name = initial_idle

	var hand_host: Node3D = physical_root
	if skeleton != null:
		var hand_bone := _first_existing_bone(skeleton, ["hand_r", "handslot.r", "hand.r", "spine_03"])
		if hand_bone != "":
			var hand_attach := BoneAttachment3D.new()
			hand_attach.name = "RightHandAttachment"
			hand_attach.bone_name = hand_bone
			skeleton.add_child(hand_attach)
			hand_host = hand_attach

	right_hand = Node3D.new()
	right_hand.name = "RightHandSocket"
	right_hand.position = Vector3.ZERO if hand_host != physical_root else Vector3(0.22, 0.34, -0.14)
	hand_host.add_child(right_hand)

	hat_badge_material = StandardMaterial3D.new()
	hat_badge_material.albedo_color = Color("d93232")
	hat_badge_material.emission_enabled = true
	hat_badge_material.emission = Color("d93232")
	hat_badge_material.emission_energy_multiplier = 0.85
	var badge_torus := TorusMesh.new()
	badge_torus.inner_radius = 0.19
	badge_torus.outer_radius = 0.22
	hat_badge_ring = MeshInstance3D.new()
	hat_badge_ring.name = "HatTeamRing"
	hat_badge_ring.mesh = badge_torus
	hat_badge_ring.material_override = hat_badge_material
	hat_badge_ring.position = Vector3(0.0, 0.02, 0.0)
	hat_badge_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physical_root.add_child(hat_badge_ring)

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
	net_node.add_child(_make_cylinder(0.011, 0.013, 0.42, wood_material, Vector3(0.0, 0.18, 0.0)))
	var hoop_torus := TorusMesh.new()
	hoop_torus.inner_radius = 0.092
	hoop_torus.outer_radius = 0.110
	var hoop_instance := MeshInstance3D.new()
	hoop_instance.mesh = hoop_torus
	hoop_instance.material_override = net_hoop_material
	hoop_instance.position = Vector3(0.0, 0.41, 0.0)
	hoop_instance.rotation.x = PI * 0.5
	net_node.add_child(hoop_instance)
	var net_bag := _make_cylinder(0.02, 0.10, 0.24, net_mesh_material, Vector3(0.0, 0.41, 0.12))
	net_bag.rotation.x = PI * 0.5
	net_node.add_child(net_bag)
	held_visuals[&"net"] = net_node

	var relic_material := StandardMaterial3D.new()
	relic_material.albedo_color = Color("ffd559")
	relic_material.metallic = 0.80
	relic_material.roughness = 0.24
	relic_material.emission_enabled = true
	relic_material.emission = Color("ffbe3b")
	relic_material.emission_energy_multiplier = 1.6
	var relic_node := Node3D.new()
	relic_node.name = "ItemRelic"
	right_hand.add_child(relic_node)
	relic_node.add_child(_make_cylinder(0.032, 0.055, 0.11, relic_material, Vector3(0.0, 0.02, -0.05)))
	held_visuals[&"relic"] = relic_node

	var spore_material := StandardMaterial3D.new()
	spore_material.albedo_color = Color("8c52e0")
	spore_material.emission_enabled = true
	spore_material.emission = Color("a66cff")
	spore_material.emission_energy_multiplier = 1.2
	var smoke_node := Node3D.new()
	smoke_node.name = "ItemSmoke"
	right_hand.add_child(smoke_node)
	smoke_node.add_child(_make_sphere(0.065, spore_material, Vector3(0.0, 0.0, -0.055)))
	held_visuals[&"smoke"] = smoke_node

	var brass_whistle_material := StandardMaterial3D.new()
	brass_whistle_material.albedo_color = Color("f0c44d")
	brass_whistle_material.metallic = 0.90
	brass_whistle_material.roughness = 0.22
	var whistle_node := Node3D.new()
	whistle_node.name = "ItemWhistle"
	right_hand.add_child(whistle_node)
	var whistle_tube := _make_cylinder(0.018, 0.018, 0.085, brass_whistle_material, Vector3(0.0, 0.01, -0.06))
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
	brew_node.add_child(_make_sphere(0.052, brew_glass_material, Vector3(0.0, 0.0, -0.05)))
	held_visuals[&"brew"] = brew_node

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
		var wing_plate := _make_box(wing_spec["size"], wing_material, wing_spec["offset"])
		wing_plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wing_pivot.add_child(wing_plate)
		spirit_wings.append(wing_pivot)

	for mote_index in range(3):
		var mote_orb := _make_sphere(0.022, core_material, Vector3(0.16, 0.0, 0.0))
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

func _first_existing_bone(skel: Skeleton3D, names: Array[String]) -> String:
	for candidate in names:
		if skel.find_bone(candidate) >= 0:
			return candidate
	return ""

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

func _make_box(box_size: Vector3, material: Material, local_pos: Vector3) -> MeshInstance3D:
	var box_mesh := BoxMesh.new()
	box_mesh.size = box_size
	var instance := MeshInstance3D.new()
	instance.mesh = box_mesh
	instance.material_override = material
	instance.position = local_pos
	return instance

func _make_cylinder(top_rad: float, bottom_rad: float, cyl_height: float, material: Material, local_pos: Vector3) -> MeshInstance3D:
	var cyl_mesh := CylinderMesh.new()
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
	sphere_mesh.radius = sphere_rad
	sphere_mesh.height = sphere_rad * 2.0
	var instance := MeshInstance3D.new()
	instance.mesh = sphere_mesh
	instance.material_override = material
	instance.position = local_pos
	return instance
