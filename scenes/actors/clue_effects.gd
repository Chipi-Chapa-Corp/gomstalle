extends Node3D
class_name ClueEffects

const MAX_FOOTPRINTS := 96
const MOTH_COUNT := 8
const MOTH_LIFETIME := 3.0

var footprint_pool: Array[Dictionary] = []
var footprint_cursor: int = 0
var footprint_step_parity: int = 1

var active_moth_bursts: Array[Dictionary] = []
var active_noise_pings: Array[Dictionary] = []
var active_smoke_clouds: Array[Dictionary] = []
var active_mist_zones: Array[Dictionary] = []

var shared_sole_mesh: CylinderMesh
var shared_heel_mesh: CylinderMesh
var shared_moth_body_mesh: CapsuleMesh
var shared_moth_wing_mesh: BoxMesh
var shared_ring_mesh: TorusMesh
var shared_beam_mesh: CylinderMesh
var shared_puff_mesh: SphereMesh
var shared_spore_mesh: SphereMesh
var is_initialized: bool = false


func _ready() -> void:
	_ensure_initialized()


func _process(delta: float) -> void:
	if not is_initialized:
		return
	_update_footprints(delta)
	_update_moth_bursts(delta)
	_update_noise_pings(delta)
	_update_smoke_clouds(delta)
	_update_mist_zones(delta)


func spawn_footprint(world_pos: Vector3, yaw: float, lifetime: float = 7.0, bright: bool = false) -> void:
	_ensure_initialized()
	var slot: Dictionary = _acquire_footprint_slot()
	var root_node: Node3D = slot["root"]
	var step_material: StandardMaterial3D = slot["material"]
	var side_offset: float = 0.085 * float(footprint_step_parity)
	footprint_step_parity = -footprint_step_parity

	var lateral_vec := Vector3(cos(yaw), 0.0, -sin(yaw)) * side_offset
	root_node.global_position = Vector3(world_pos.x + lateral_vec.x, world_pos.y + 0.025, world_pos.z + lateral_vec.z)
	root_node.rotation = Vector3(0.0, yaw, 0.0)
	root_node.scale = Vector3.ONE * (1.22 if bright else 1.0)
	root_node.visible = true

	var base_color: Color = Color("fff18c") if bright else Color("ffcb54")
	var base_energy: float = 2.9 if bright else 1.65
	step_material.albedo_color = Color(base_color.r, base_color.g, base_color.b, 0.92 if bright else 0.78)
	step_material.emission = base_color
	step_material.emission_energy_multiplier = base_energy

	slot["elapsed"] = 0.0
	slot["lifetime"] = maxf(lifetime, 0.2)
	slot["base_alpha"] = 0.92 if bright else 0.78
	slot["base_energy"] = base_energy
	slot["active"] = true


func spawn_moth_burst(world_pos: Vector3) -> void:
	_ensure_initialized()
	var burst_root := Node3D.new()
	burst_root.name = "MothBurst"
	add_child(burst_root)
	burst_root.global_position = world_pos + Vector3(0.0, 0.35, 0.0)

	var moth_material := StandardMaterial3D.new()
	moth_material.albedo_color = Color(1.0, 0.95, 0.76, 0.96)
	moth_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	moth_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	moth_material.emission_enabled = true
	moth_material.emission = Color("ffd978")
	moth_material.emission_energy_multiplier = 2.6
	moth_material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var moth_entries: Array[Dictionary] = []
	for moth_index in range(MOTH_COUNT):
		var moth_node := Node3D.new()
		burst_root.add_child(moth_node)

		var body_instance := MeshInstance3D.new()
		body_instance.mesh = shared_moth_body_mesh
		body_instance.material_override = moth_material
		body_instance.rotation.x = PI * 0.5
		body_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		moth_node.add_child(body_instance)

		var left_wing_pivot := Node3D.new()
		left_wing_pivot.position = Vector3(-0.015, 0.0, 0.0)
		moth_node.add_child(left_wing_pivot)
		var left_wing := MeshInstance3D.new()
		left_wing.mesh = shared_moth_wing_mesh
		left_wing.material_override = moth_material
		left_wing.position = Vector3(-0.065, 0.0, 0.0)
		left_wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		left_wing_pivot.add_child(left_wing)

		var right_wing_pivot := Node3D.new()
		right_wing_pivot.position = Vector3(0.015, 0.0, 0.0)
		moth_node.add_child(right_wing_pivot)
		var right_wing := MeshInstance3D.new()
		right_wing.mesh = shared_moth_wing_mesh
		right_wing.material_override = moth_material
		right_wing.position = Vector3(0.065, 0.0, 0.0)
		right_wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		right_wing_pivot.add_child(right_wing)

		var angle_seed: float = TAU * float(moth_index) / float(MOTH_COUNT) + randf_range(-0.22, 0.22)
		moth_entries.append({
			"node": moth_node,
			"left_wing": left_wing_pivot,
			"right_wing": right_wing_pivot,
			"angle": angle_seed,
			"orbit_speed": randf_range(1.8, 3.2) * (1.0 if moth_index % 2 == 0 else -1.0),
			"rise_speed": randf_range(0.95, 1.55),
			"spread_radius": randf_range(0.45, 1.25),
			"flap_speed": randf_range(16.0, 23.0),
			"flap_offset": randf_range(0.0, TAU),
		})

	active_moth_bursts.append({
		"root": burst_root,
		"material": moth_material,
		"moths": moth_entries,
		"elapsed": 0.0,
		"duration": MOTH_LIFETIME,
	})


func spawn_noise_ping(world_pos: Vector3, color: Color, label_text: String, duration: float = 4.0) -> void:
	_ensure_initialized()
	var ping_root := Node3D.new()
	ping_root.name = "NoisePing"
	add_child(ping_root)
	ping_root.global_position = world_pos

	var ring_material := StandardMaterial3D.new()
	ring_material.albedo_color = Color(color.r, color.g, color.b, 0.92)
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_material.emission_enabled = true
	ring_material.emission = color
	ring_material.emission_energy_multiplier = 3.0
	ring_material.no_depth_test = true
	ring_material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var beam_material := StandardMaterial3D.new()
	beam_material.albedo_color = Color(color.r, color.g, color.b, 0.34)
	beam_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam_material.emission_enabled = true
	beam_material.emission = color
	beam_material.emission_energy_multiplier = 2.2
	beam_material.no_depth_test = true
	beam_material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var outer_ring := MeshInstance3D.new()
	outer_ring.mesh = shared_ring_mesh
	outer_ring.material_override = ring_material
	outer_ring.position = Vector3(0.0, 0.08, 0.0)
	outer_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ping_root.add_child(outer_ring)

	var inner_ring := MeshInstance3D.new()
	inner_ring.mesh = shared_ring_mesh
	inner_ring.material_override = ring_material
	inner_ring.position = Vector3(0.0, 0.10, 0.0)
	inner_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ping_root.add_child(inner_ring)

	var beam_instance := MeshInstance3D.new()
	beam_instance.mesh = shared_beam_mesh
	beam_instance.material_override = beam_material
	beam_instance.position = Vector3(0.0, 4.75, 0.0)
	beam_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ping_root.add_child(beam_instance)

	var label_node := Label3D.new()
	label_node.text = label_text
	label_node.position = Vector3(0.0, 2.35, 0.0)
	label_node.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label_node.no_depth_test = true
	label_node.font_size = 56
	label_node.pixel_size = 0.008
	label_node.outline_size = 12
	label_node.modulate = Color(color.r, color.g, color.b, 1.0)
	label_node.outline_modulate = Color(0.06, 0.05, 0.08, 0.95)
	label_node.render_priority = 4
	ping_root.add_child(label_node)

	active_noise_pings.append({
		"root": ping_root,
		"outer_ring": outer_ring,
		"inner_ring": inner_ring,
		"beam": beam_instance,
		"label": label_node,
		"ring_material": ring_material,
		"beam_material": beam_material,
		"color": color,
		"elapsed": 0.0,
		"duration": maxf(duration, 0.4),
	})


func spawn_smoke_cloud(world_pos: Vector3, radius: float = 4.5, duration: float = 4.0, color: Color = Color("9966dd")) -> void:
	_ensure_initialized()
	var cloud_root := Node3D.new()
	cloud_root.name = "SmokeCloud"
	add_child(cloud_root)
	cloud_root.global_position = world_pos

	var smoke_material := StandardMaterial3D.new()
	smoke_material.albedo_color = Color(color.r, color.g, color.b, 0.56)
	smoke_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_material.roughness = 0.95
	smoke_material.emission_enabled = true
	smoke_material.emission = color
	smoke_material.emission_energy_multiplier = 0.45

	var spore_material := StandardMaterial3D.new()
	spore_material.albedo_color = Color(minf(color.r + 0.28, 1.0), minf(color.g + 0.25, 1.0), minf(color.b + 0.18, 1.0), 0.90)
	spore_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spore_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spore_material.emission_enabled = true
	spore_material.emission = color
	spore_material.emission_energy_multiplier = 1.8

	var puff_entries: Array[Dictionary] = []
	var puff_count := 14
	for puff_index in range(puff_count):
		var puff_node := MeshInstance3D.new()
		puff_node.mesh = shared_puff_mesh
		puff_node.material_override = smoke_material
		puff_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cloud_root.add_child(puff_node)

		var ring_fraction: float = 0.0 if puff_index < 3 else randf_range(0.32, 0.78)
		var puff_angle: float = TAU * float(puff_index) / float(puff_count) + randf_range(-0.25, 0.25)
		var base_offset := Vector3(
			cos(puff_angle) * radius * ring_fraction,
			randf_range(0.65, 1.95) if puff_index < 3 else randf_range(0.55, 1.55),
			sin(puff_angle) * radius * ring_fraction
		)
		var base_scale: float = radius * (randf_range(0.42, 0.56) if puff_index < 3 else randf_range(0.30, 0.44))
		puff_node.position = base_offset * 0.25
		puff_node.scale = Vector3.ONE * 0.1

		puff_entries.append({
			"node": puff_node,
			"base_offset": base_offset,
			"base_scale": base_scale,
			"swirl_speed": randf_range(0.45, 0.95),
			"phase": randf_range(0.0, TAU),
		})

	var spore_entries: Array[Dictionary] = []
	for spore_index in range(10):
		var spore_node := MeshInstance3D.new()
		spore_node.mesh = shared_spore_mesh
		spore_node.material_override = spore_material
		spore_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cloud_root.add_child(spore_node)

		var spore_angle: float = TAU * float(spore_index) / 10.0
		spore_entries.append({
			"node": spore_node,
			"angle": spore_angle,
			"dist": randf_range(radius * 0.15, radius * 0.75),
			"height": randf_range(0.4, 2.2),
			"drift": randf_range(0.9, 1.8),
		})

	active_smoke_clouds.append({
		"root": cloud_root,
		"smoke_material": smoke_material,
		"spore_material": spore_material,
		"puffs": puff_entries,
		"spores": spore_entries,
		"elapsed": 0.0,
		"duration": maxf(duration, 0.8),
	})


func spawn_mist_zone(world_pos: Vector3, radius: float, height: float, duration: float) -> void:
	_ensure_initialized()
	var mist_root := Node3D.new()
	mist_root.name = "MistZone"
	add_child(mist_root)
	mist_root.global_position = world_pos

	var mist_height: float = maxf(height, 0.4)
	var mist_material := StandardMaterial3D.new()
	mist_material.albedo_color = Color(0.64, 0.92, 0.86, 0.0)
	mist_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_material.roughness = 0.96
	mist_material.emission_enabled = true
	mist_material.emission = Color("7bd9c6")
	mist_material.emission_energy_multiplier = 0.35
	mist_material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var blanket_mesh := CylinderMesh.new()
	blanket_mesh.top_radius = radius * 0.96
	blanket_mesh.bottom_radius = radius
	blanket_mesh.height = mist_height
	blanket_mesh.radial_segments = 28

	var blanket_node := MeshInstance3D.new()
	blanket_node.mesh = blanket_mesh
	blanket_node.material_override = mist_material
	blanket_node.position = Vector3(0.0, mist_height * 0.5, 0.0)
	blanket_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mist_root.add_child(blanket_node)

	var bank_entries: Array[Dictionary] = []
	var bank_count := 12
	for bank_index in range(bank_count):
		var bank_node := MeshInstance3D.new()
		bank_node.mesh = shared_puff_mesh
		bank_node.material_override = mist_material
		bank_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mist_root.add_child(bank_node)

		var bank_angle: float = TAU * float(bank_index) / float(bank_count)
		var ring_dist: float = radius * (0.35 if bank_index % 3 == 0 else 0.72)
		var bank_width: float = radius * randf_range(0.30, 0.44)
		bank_node.position = Vector3(cos(bank_angle) * ring_dist, mist_height * 0.52, sin(bank_angle) * ring_dist)
		bank_node.scale = Vector3(bank_width, mist_height * 0.58, bank_width)
		bank_entries.append({
			"node": bank_node,
			"angle": bank_angle,
			"dist": ring_dist,
			"width": bank_width,
			"drift_speed": randf_range(0.14, 0.30) * (1.0 if bank_index % 2 == 0 else -1.0),
			"phase": randf_range(0.0, TAU),
		})

	active_mist_zones.append({
		"root": mist_root,
		"blanket": blanket_node,
		"material": mist_material,
		"banks": bank_entries,
		"height": mist_height,
		"elapsed": 0.0,
		"duration": maxf(duration, 1.0),
	})


func clear_all() -> void:
	for slot in footprint_pool:
		slot["active"] = false
		var root_node: Node3D = slot["root"]
		root_node.visible = false

	for burst in active_moth_bursts:
		var burst_root: Node3D = burst["root"]
		burst_root.queue_free()
	active_moth_bursts.clear()

	for ping in active_noise_pings:
		var ping_root: Node3D = ping["root"]
		ping_root.queue_free()
	active_noise_pings.clear()

	for cloud in active_smoke_clouds:
		var cloud_root: Node3D = cloud["root"]
		cloud_root.queue_free()
	active_smoke_clouds.clear()

	for mist in active_mist_zones:
		var mist_root: Node3D = mist["root"]
		mist_root.queue_free()
	active_mist_zones.clear()


func _ensure_initialized() -> void:
	if is_initialized:
		return
	shared_sole_mesh = CylinderMesh.new()
	shared_sole_mesh.top_radius = 0.078
	shared_sole_mesh.bottom_radius = 0.078
	shared_sole_mesh.height = 0.012
	shared_sole_mesh.radial_segments = 10

	shared_heel_mesh = CylinderMesh.new()
	shared_heel_mesh.top_radius = 0.056
	shared_heel_mesh.bottom_radius = 0.056
	shared_heel_mesh.height = 0.012
	shared_heel_mesh.radial_segments = 10

	shared_moth_body_mesh = CapsuleMesh.new()
	shared_moth_body_mesh.radius = 0.016
	shared_moth_body_mesh.height = 0.075
	shared_moth_body_mesh.radial_segments = 6
	shared_moth_body_mesh.rings = 4

	shared_moth_wing_mesh = BoxMesh.new()
	shared_moth_wing_mesh.size = Vector3(0.13, 0.008, 0.085)

	shared_ring_mesh = TorusMesh.new()
	shared_ring_mesh.inner_radius = 0.84
	shared_ring_mesh.outer_radius = 1.0
	shared_ring_mesh.rings = 28
	shared_ring_mesh.ring_segments = 10

	shared_beam_mesh = CylinderMesh.new()
	shared_beam_mesh.top_radius = 0.24
	shared_beam_mesh.bottom_radius = 0.42
	shared_beam_mesh.height = 9.5
	shared_beam_mesh.radial_segments = 18

	shared_puff_mesh = SphereMesh.new()
	shared_puff_mesh.radius = 1.0
	shared_puff_mesh.height = 2.0
	shared_puff_mesh.radial_segments = 14
	shared_puff_mesh.rings = 8

	shared_spore_mesh = SphereMesh.new()
	shared_spore_mesh.radius = 0.075
	shared_spore_mesh.height = 0.15
	shared_spore_mesh.radial_segments = 8
	shared_spore_mesh.rings = 6

	is_initialized = true


func _acquire_footprint_slot() -> Dictionary:
	for slot in footprint_pool:
		if not slot["active"]:
			return slot
	if footprint_pool.size() < MAX_FOOTPRINTS:
		var new_slot: Dictionary = _create_footprint_slot()
		footprint_pool.append(new_slot)
		return new_slot
	var reused_slot: Dictionary = footprint_pool[footprint_cursor]
	footprint_cursor = (footprint_cursor + 1) % footprint_pool.size()
	return reused_slot


func _create_footprint_slot() -> Dictionary:
	var root_node := Node3D.new()
	root_node.name = "FootprintDecal"
	root_node.visible = false
	add_child(root_node)

	var step_material := StandardMaterial3D.new()
	step_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	step_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	step_material.emission_enabled = true
	step_material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var front_sole := MeshInstance3D.new()
	front_sole.mesh = shared_sole_mesh
	front_sole.material_override = step_material
	front_sole.position = Vector3(0.0, 0.0, -0.055)
	front_sole.scale = Vector3(0.82, 1.0, 1.28)
	front_sole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_node.add_child(front_sole)

	var back_heel := MeshInstance3D.new()
	back_heel.mesh = shared_heel_mesh
	back_heel.material_override = step_material
	back_heel.position = Vector3(0.0, 0.0, 0.072)
	back_heel.scale = Vector3(0.90, 1.0, 1.05)
	back_heel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root_node.add_child(back_heel)

	return {
		"root": root_node,
		"material": step_material,
		"elapsed": 0.0,
		"lifetime": 7.0,
		"base_alpha": 0.78,
		"base_energy": 1.65,
		"active": false,
	}


func _update_footprints(delta: float) -> void:
	for slot in footprint_pool:
		if not slot["active"]:
			continue
		var elapsed: float = slot["elapsed"] + delta
		var lifetime: float = slot["lifetime"]
		if elapsed >= lifetime:
			slot["active"] = false
			var root_node: Node3D = slot["root"]
			root_node.visible = false
			continue
		slot["elapsed"] = elapsed
		var progress: float = elapsed / lifetime
		var fade_factor: float = 1.0 if progress < 0.65 else clampf((1.0 - progress) / 0.35, 0.0, 1.0)
		var pulse: float = 0.90 + 0.10 * sin(elapsed * 4.5)
		var step_material: StandardMaterial3D = slot["material"]
		step_material.albedo_color.a = float(slot["base_alpha"]) * fade_factor * pulse
		step_material.emission_energy_multiplier = float(slot["base_energy"]) * fade_factor * pulse


func _update_moth_bursts(delta: float) -> void:
	for burst_index in range(active_moth_bursts.size() - 1, -1, -1):
		var burst: Dictionary = active_moth_bursts[burst_index]
		var elapsed: float = burst["elapsed"] + delta
		var duration: float = burst["duration"]
		if elapsed >= duration:
			var expired_root: Node3D = burst["root"]
			expired_root.queue_free()
			active_moth_bursts.remove_at(burst_index)
			continue
		burst["elapsed"] = elapsed
		var progress: float = elapsed / duration
		var fade_factor: float = clampf((1.0 - progress) / 0.30, 0.0, 1.0)
		var moth_material: StandardMaterial3D = burst["material"]
		moth_material.albedo_color.a = 0.96 * fade_factor
		moth_material.emission_energy_multiplier = 2.6 * fade_factor

		var moths: Array = burst["moths"]
		for moth_data in moths:
			var moth_node: Node3D = moth_data["node"]
			var left_wing: Node3D = moth_data["left_wing"]
			var right_wing: Node3D = moth_data["right_wing"]
			var current_angle: float = float(moth_data["angle"]) + elapsed * float(moth_data["orbit_speed"])
			var radius_now: float = float(moth_data["spread_radius"]) * (0.25 + 0.85 * minf(progress * 2.2, 1.0))
			var height_now: float = elapsed * float(moth_data["rise_speed"]) + sin(elapsed * 5.0 + float(moth_data["flap_offset"])) * 0.14
			moth_node.position = Vector3(cos(current_angle) * radius_now, height_now, sin(current_angle) * radius_now)
			moth_node.rotation.y = -current_angle + (0.0 if float(moth_data["orbit_speed"]) > 0.0 else PI)
			moth_node.scale = Vector3.ONE * (0.65 + 0.35 * fade_factor)

			var flap_angle: float = sin(elapsed * float(moth_data["flap_speed"]) + float(moth_data["flap_offset"])) * 0.92
			left_wing.rotation.z = flap_angle
			right_wing.rotation.z = -flap_angle


func _update_noise_pings(delta: float) -> void:
	for ping_index in range(active_noise_pings.size() - 1, -1, -1):
		var ping: Dictionary = active_noise_pings[ping_index]
		var elapsed: float = ping["elapsed"] + delta
		var duration: float = ping["duration"]
		if elapsed >= duration:
			var expired_root: Node3D = ping["root"]
			expired_root.queue_free()
			active_noise_pings.remove_at(ping_index)
			continue
		ping["elapsed"] = elapsed
		var progress: float = elapsed / duration
		var fade_factor: float = 1.0 if progress < 0.72 else clampf((1.0 - progress) / 0.28, 0.0, 1.0)
		var ring_cycle: float = fmod(progress * 2.4, 1.0)
		var inner_cycle: float = fmod(progress * 2.4 + 0.5, 1.0)

		var outer_ring: MeshInstance3D = ping["outer_ring"]
		var inner_ring: MeshInstance3D = ping["inner_ring"]
		var beam_node: MeshInstance3D = ping["beam"]
		var label_node: Label3D = ping["label"]
		var ring_material: StandardMaterial3D = ping["ring_material"]
		var beam_material: StandardMaterial3D = ping["beam_material"]
		var ping_color: Color = ping["color"]

		var outer_scale: float = 0.35 + ring_cycle * 3.8
		var inner_scale: float = 0.25 + inner_cycle * 3.2
		outer_ring.scale = Vector3(outer_scale, 1.0, outer_scale)
		inner_ring.scale = Vector3(inner_scale, 1.0, inner_scale)

		var beam_width: float = 0.85 + 0.30 * sin(elapsed * 8.0)
		beam_node.scale = Vector3(beam_width, 1.0, beam_width)

		ring_material.albedo_color.a = 0.92 * fade_factor
		ring_material.emission_energy_multiplier = 3.0 * fade_factor
		beam_material.albedo_color.a = 0.34 * fade_factor * (0.75 + 0.25 * sin(elapsed * 10.0))
		beam_material.emission_energy_multiplier = 2.2 * fade_factor

		label_node.position.y = 2.35 + progress * 0.75 + sin(elapsed * 4.0) * 0.08
		label_node.modulate = Color(ping_color.r, ping_color.g, ping_color.b, fade_factor)
		label_node.outline_modulate = Color(0.06, 0.05, 0.08, 0.95 * fade_factor)


func _update_smoke_clouds(delta: float) -> void:
	for cloud_index in range(active_smoke_clouds.size() - 1, -1, -1):
		var cloud: Dictionary = active_smoke_clouds[cloud_index]
		var elapsed: float = cloud["elapsed"] + delta
		var duration: float = cloud["duration"]
		if elapsed >= duration:
			var expired_root: Node3D = cloud["root"]
			expired_root.queue_free()
			active_smoke_clouds.remove_at(cloud_index)
			continue
		cloud["elapsed"] = elapsed
		var grow_factor: float = clampf(elapsed / 0.35, 0.0, 1.0)
		var smooth_grow: float = 1.0 - pow(1.0 - grow_factor, 3.0)
		var remaining: float = duration - elapsed
		var fade_factor: float = clampf(remaining / 0.85, 0.0, 1.0)

		var smoke_material: StandardMaterial3D = cloud["smoke_material"]
		var spore_material: StandardMaterial3D = cloud["spore_material"]
		smoke_material.albedo_color.a = 0.56 * smooth_grow * fade_factor
		spore_material.albedo_color.a = 0.90 * smooth_grow * fade_factor

		var puffs: Array = cloud["puffs"]
		for puff_data in puffs:
			var puff_node: MeshInstance3D = puff_data["node"]
			var base_offset: Vector3 = puff_data["base_offset"]
			var swirl_angle: float = elapsed * float(puff_data["swirl_speed"]) + float(puff_data["phase"])
			var drift_vec := Vector3(cos(swirl_angle) * 0.22, sin(swirl_angle * 1.3) * 0.16 + elapsed * 0.08, sin(swirl_angle) * 0.22)
			puff_node.position = base_offset * smooth_grow + drift_vec
			var puff_scale: float = float(puff_data["base_scale"]) * (0.25 + 0.75 * smooth_grow) * (0.94 + 0.08 * sin(swirl_angle))
			puff_node.scale = Vector3(puff_scale, puff_scale * 0.82, puff_scale)

		var spores: Array = cloud["spores"]
		for spore_data in spores:
			var spore_node: MeshInstance3D = spore_data["node"]
			var orbit_angle: float = float(spore_data["angle"]) + elapsed * float(spore_data["drift"])
			var orbit_dist: float = float(spore_data["dist"]) * smooth_grow
			spore_node.position = Vector3(
				cos(orbit_angle) * orbit_dist,
				float(spore_data["height"]) + sin(orbit_angle * 2.0) * 0.24,
				sin(orbit_angle) * orbit_dist
			)


func _update_mist_zones(delta: float) -> void:
	for mist_index in range(active_mist_zones.size() - 1, -1, -1):
		var mist: Dictionary = active_mist_zones[mist_index]
		var elapsed: float = mist["elapsed"] + delta
		var duration: float = mist["duration"]
		if elapsed >= duration:
			var expired_root: Node3D = mist["root"]
			expired_root.queue_free()
			active_mist_zones.remove_at(mist_index)
			continue
		mist["elapsed"] = elapsed
		var fade_in: float = clampf(elapsed / 0.6, 0.0, 1.0)
		var fade_out: float = clampf((duration - elapsed) / 0.9, 0.0, 1.0)
		var alpha_factor: float = minf(fade_in, fade_out)

		var mist_material: StandardMaterial3D = mist["material"]
		mist_material.albedo_color.a = 0.42 * alpha_factor

		var mist_height: float = mist["height"]
		var blanket_node: MeshInstance3D = mist["blanket"]
		blanket_node.scale.y = 0.95 + 0.05 * sin(elapsed * 1.4)

		var banks: Array = mist["banks"]
		for bank_data in banks:
			var bank_node: MeshInstance3D = bank_data["node"]
			var current_angle: float = float(bank_data["angle"]) + elapsed * float(bank_data["drift_speed"])
			var bank_dist: float = float(bank_data["dist"])
			var bob_height: float = mist_height * (0.48 + 0.08 * sin(elapsed * 1.7 + float(bank_data["phase"])))
			bank_node.position = Vector3(cos(current_angle) * bank_dist, bob_height, sin(current_angle) * bank_dist)
