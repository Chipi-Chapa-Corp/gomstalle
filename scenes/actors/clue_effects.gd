extends Node3D
class_name ClueEffects

const MAX_FOOTPRINTS := 96
const MOTH_COUNT := 8
const MOTH_LIFETIME := 3.0
const MAX_BURSTS := 6
const MAX_PINGS := 12
const DECOY_INTERVAL := 0.34

var sounds := preload("res://scenes/actors/clue_sounds.gd").new()
var footprint_pool: Array[Dictionary] = []
var footprint_cursor: int = 0
var footprint_step_parity: int = 1

var active_moth_bursts: Array[Dictionary] = []
var active_noise_pings: Array[Dictionary] = []
var active_smoke_clouds: Array[Dictionary] = []
var active_mist_zones: Array[Dictionary] = []

var _idle_bursts: Array[Dictionary] = []
var _idle_pings: Array[Dictionary] = []
var _escaped_count := 0
var shared_sole_mesh: PlaneMesh
var shared_moth_wing_mesh: PlaneMesh
var shared_ring_mesh: TorusMesh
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
	var escaped := _confirmed_escapes()
	if escaped > _escaped_count:
		_escaped_count = escaped
		sounds.play_escape()
		_start_ping(BazaarLayout.BURROW_POS, Color("89ffbe"), "", 1.0, true)
	_update_smoke_clouds(delta)
	_update_mist_zones(delta)


func spawn_footprint(world_pos: Vector3, yaw: float, lifetime: float = 7.0, bright: bool = false) -> void:
	_ensure_initialized()
	sounds.play_step(world_pos, bright)
	var slot: Dictionary = _acquire_footprint_slot()
	var root_node: Node3D = slot["root"]
	var step_material: StandardMaterial3D = slot["material"]
	var ray := PhysicsRayQueryParameters3D.create(world_pos + Vector3.UP * 0.25, world_pos + Vector3.DOWN * 0.32, 1)
	var floor_hit := get_world_3d().direct_space_state.intersect_ray(ray)
	var normal: Vector3 = floor_hit.get("normal", Vector3.UP)
	var contact: Vector3 = floor_hit.get("position", world_pos)
	var forward := Vector3.FORWARD.rotated(Vector3.UP, yaw).slide(normal)
	var orientation := Basis.looking_at(forward, normal)
	orientation.x *= footprint_step_parity
	footprint_step_parity = -footprint_step_parity
	var clearance := minf(0.145, 0.046 + 0.24 * normal.cross(Vector3.UP).length())
	var offset := orientation.x * 0.09 + normal * clearance
	root_node.global_transform = Transform3D(orientation.scaled(Vector3.ONE * (1.22 if bright else 1.0)), contact + offset)
	root_node.visible = true
	var surface := floor_hit.get("collider") as CollisionObject3D
	var support: CollisionShape3D
	if surface != null:
		var owner_id := surface.shape_find_owner(floor_hit["shape"])
		support = surface.shape_owner_get_owner(owner_id) as CollisionShape3D
	slot["support"] = support
	slot["platform"] = surface as AnimatableBody3D
	if surface is AnimatableBody3D:
		slot["local_contact"] = surface.to_local(root_node.global_position)

	var tint := Color("fff18c") if bright else Color("ffcb54")
	step_material.albedo_color = tint
	slot["elapsed"] = 0.0
	slot["lifetime"] = maxf(lifetime, 0.2)
	slot["tint"] = tint
	slot["active"] = true


func spawn_moth_burst(world_pos: Vector3) -> void:
	_ensure_initialized()
	var origin := world_pos + Vector3.UP * 0.35
	for burst in active_moth_bursts:
		if burst["elapsed"] < 0.25 and burst["root"].global_position.is_equal_approx(origin):
			return
	var flock := _acquire_effect(active_moth_bursts, _idle_bursts, MAX_BURSTS, _create_flock)
	flock["root"].global_position = origin
	_animate_flock(flock, 0.0)


func _create_flock() -> Dictionary:
	var wings := MultiMesh.new()
	wings.transform_format = MultiMesh.TRANSFORM_3D
	wings.mesh = shared_moth_wing_mesh
	wings.instance_count = MOTH_COUNT * 2
	var flock := MultiMeshInstance3D.new()
	flock.name = "MothBurst"
	flock.multimesh = wings
	flock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flock)
	return {"root": flock}


func spawn_noise_ping(world_pos: Vector3, color: Color, label_text: String, duration: float = 4.0) -> void:
	_ensure_initialized()
	for previous in active_noise_pings:
		if previous["root"].global_position.is_equal_approx(world_pos):
			if previous["elapsed"] < 0.25 and previous["label"].text == label_text:
				return
			previous["root"].visible = false
	if label_text == "ХИ-ХИ!":
		spawn_moth_burst(world_pos)
	sounds.play_ping(world_pos, label_text)
	_start_ping(world_pos, color, label_text, duration)


func _confirmed_escapes() -> int:
	if GameState.match_phase == GameState.MatchPhase.ENDGAME:
		return GameState.escaped_peer_ids.size()
	if GameState.match_phase == GameState.MatchPhase.FINISHED:
		return int(GameState.last_match_summary.get("escaped", 0))
	return 0


func _start_ping(world_pos: Vector3, color: Color, label_text: String, duration: float, arrival: bool = false) -> void:
	var ping := _acquire_effect(active_noise_pings, _idle_pings, MAX_PINGS, _create_ping)
	ping["root"].global_position = world_pos
	ping["duration"] = maxf(duration, 0.4)
	ping["color"] = color
	ping["arrival"] = arrival
	ping["stone"] = BazaarLayout.SUNSTONES.any(func(stone: Dictionary) -> bool: return world_pos.is_equal_approx(stone["pos"]))
	var label: Label3D = ping["label"]
	label.text = label_text
	var local_id := 1 if GameState.solo_practice_mode or multiplayer.multiplayer_peer == null else multiplayer.get_unique_id()
	label.visible = not arrival and not ping["stone"] and not GameState.is_peer_hunter(local_id) and label_text.length() <= 22
	_animate_ping(ping, 0.0)


func _create_ping() -> Dictionary:
	var ping_root := Node3D.new()
	ping_root.name = "NoisePing"
	add_child(ping_root)
	var rings: Array[MeshInstance3D] = []
	for ring_index in 2:
		var ring := MeshInstance3D.new()
		ring.mesh = shared_ring_mesh
		ring.material_override = _unshaded_material()
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ping_root.add_child(ring)
		rings.append(ring)

	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 48
	label.pixel_size = 0.005
	label.outline_size = 11
	label.visibility_range_begin = 1.15
	label.visibility_range_end = 24.0
	ping_root.add_child(label)
	return {"root": ping_root, "rings": rings, "label": label}


func _acquire_effect(active: Array[Dictionary], idle: Array[Dictionary], limit: int, create: Callable) -> Dictionary:
	var slot: Dictionary
	if not idle.is_empty():
		slot = idle.pop_back()
	elif active.size() >= limit:
		slot = active.pop_front()
	else:
		slot = create.call()
	slot["elapsed"] = 0.0
	slot["root"].visible = true
	active.append(slot)
	return slot


func _retire_effect(active: Array[Dictionary], idle: Array[Dictionary], index: int) -> void:
	var slot := active[index]
	slot["root"].visible = false
	idle.append(slot)
	active.remove_at(index)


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
	sounds.reset()
	_escaped_count = _confirmed_escapes()
	footprint_cursor = 0
	footprint_step_parity = 1
	for slot in footprint_pool:
		slot["active"] = false
		var root_node: Node3D = slot["root"]
		root_node.visible = false

	while not active_moth_bursts.is_empty():
		_retire_effect(active_moth_bursts, _idle_bursts, 0)
	while not active_noise_pings.is_empty():
		_retire_effect(active_noise_pings, _idle_pings, 0)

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
	add_child(sounds)
	shared_sole_mesh = PlaneMesh.new()
	shared_sole_mesh.size = Vector2(0.25, 0.39)

	shared_moth_wing_mesh = PlaneMesh.new()
	shared_moth_wing_mesh.size = Vector2(0.17, 0.19)
	shared_moth_wing_mesh.center_offset = Vector3(0.085, 0.0, 0.0)
	var wing_material := _unshaded_material()
	wing_material.albedo_texture = preload("res://assets/textures/bazaar_moth_wing.svg")
	shared_moth_wing_mesh.material = wing_material

	shared_ring_mesh = TorusMesh.new()
	shared_ring_mesh.inner_radius = 0.94
	shared_ring_mesh.outer_radius = 1.0
	shared_ring_mesh.rings = 36
	shared_ring_mesh.ring_segments = 5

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


func _unshaded_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


func _create_footprint_slot() -> Dictionary:
	var step_material := _unshaded_material()
	step_material.albedo_texture = preload("res://assets/textures/bazaar_sole.svg")
	var sole := MeshInstance3D.new()
	sole.name = "FootprintDecal"
	sole.mesh = shared_sole_mesh
	sole.material_override = step_material
	sole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sole)
	return {"root": sole, "material": step_material, "active": false}


func _update_footprints(delta: float) -> void:
	for slot in footprint_pool:
		if not slot["active"]:
			continue
		var elapsed: float = slot["elapsed"] + delta
		var lifetime: float = slot["lifetime"]
		var root_node: Node3D = slot["root"]
		if elapsed >= lifetime or (slot["support"] and slot["support"].disabled):
			slot["active"] = false
			root_node.visible = false
			continue
		if slot["platform"]:
			root_node.global_position = slot["platform"].to_global(slot["local_contact"])
		slot["elapsed"] = elapsed
		var progress: float = elapsed / lifetime
		var fresh: Color = slot["tint"]
		var tint := fresh.lerp(Color("da883e"), progress)
		tint.a = (1.0 - progress * 0.45) * (1.0 - smoothstep(0.68, 1.0, progress))
		var step_material: StandardMaterial3D = slot["material"]
		step_material.albedo_color = tint


func _update_moth_bursts(delta: float) -> void:
	for burst_index in range(active_moth_bursts.size() - 1, -1, -1):
		var burst := active_moth_bursts[burst_index]
		var elapsed: float = burst["elapsed"] + delta
		if elapsed >= MOTH_LIFETIME:
			_retire_effect(active_moth_bursts, _idle_bursts, burst_index)
			continue
		burst["elapsed"] = elapsed
		_animate_flock(burst, elapsed)


func _animate_flock(burst: Dictionary, elapsed: float) -> void:
	var flock: MultiMeshInstance3D = burst["root"]
	var progress := elapsed / MOTH_LIFETIME
	flock.transparency = smoothstep(0.68, 1.0, progress)
	for moth_index in MOTH_COUNT:
		var phase := moth_index * 2.4
		var spin := 1.0 if moth_index % 2 == 0 else -1.0
		var angle := phase + spin * elapsed * (1.65 + 0.18 * moth_index)
		var radius := (0.75 + 0.32 * cos(phase)) * (0.18 + smoothstep(0.0, 0.5, progress))
		var height := elapsed * (0.62 + 0.055 * moth_index) + 0.13 * sin(phase + elapsed * 5.0)
		var center := Vector3(cos(angle) * radius, height, sin(angle) * radius)
		var heading := Basis.from_euler(Vector3(0.34, -angle + (PI if spin > 0.0 else 0.0), 0.28 * spin))
		var flap := 0.26 + 0.97 * sin(phase + elapsed * (17.0 + moth_index))
		var right := heading * Basis(Vector3.BACK, flap)
		var left := heading * Basis(Vector3.BACK, -flap) * Basis.FLIP_X
		flock.multimesh.set_instance_transform(moth_index * 2, Transform3D(left, center))
		flock.multimesh.set_instance_transform(moth_index * 2 + 1, Transform3D(right, center))


func _update_noise_pings(delta: float) -> void:
	for ping_index in range(active_noise_pings.size() - 1, -1, -1):
		var ping := active_noise_pings[ping_index]
		var elapsed: float = ping["elapsed"] + delta
		if elapsed >= ping["duration"]:
			_retire_effect(active_noise_pings, _idle_pings, ping_index)
			continue
		if ping["label"].text == "ШАГИ!" and elapsed < 3.0 and floori(elapsed / DECOY_INTERVAL) > floori(ping["elapsed"] / DECOY_INTERVAL):
			sounds.play_step(ping["root"].global_position, true)
		ping["elapsed"] = elapsed
		_animate_ping(ping, elapsed)


func _animate_ping(ping: Dictionary, elapsed: float) -> void:
	var progress: float = elapsed / ping["duration"]
	var fade := 1.0 - smoothstep(0.64, 1.0, progress)
	var color: Color = ping["color"]
	var stone: bool = ping["stone"]
	var arrival: bool = ping["arrival"]
	var label: Label3D = ping["label"]
	var rings: Array = ping["rings"]
	for ring_index in rings.size():
		var ring: MeshInstance3D = rings[ring_index]
		var phase := elapsed * (1.3 if arrival else 0.86) - ring_index * 0.22
		if phase >= 1.0 and not arrival and label.text != "ХИ-ХИ!":
			phase = fposmod(phase, 1.0)
		ring.visible = phase >= 0.0 and phase < 1.0
		if not ring.visible:
			continue
		var radius := lerpf(1.14, 2.68, phase) if stone else lerpf(0.24, 2.1, phase)
		ring.position.y = (lerpf(0.61, 0.18, phase) if stone else 0.08) + 0.025 * ring_index
		if arrival:
			radius = lerpf(2.6, 0.4, smoothstep(0.1, 1.0, phase))
			ring.position.y += phase * 0.6
		ring.scale = Vector3(radius, 0.72, radius)
		var material: StandardMaterial3D = ring.material_override
		material.albedo_color = Color(color, 0.84 * (1.0 - phase) * fade)
	label.position.y = 1.41 + 0.28 * smoothstep(0.0, 0.42, elapsed)
	label.modulate = Color(color, fade)
	label.outline_modulate = Color(0.06, 0.05, 0.08, 0.95 * fade)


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
