extends Node
class_name WorldPortalUtils

class PortalCandidate:
	var cell: Vector3i
	var item_id: int
	var position: Vector3

	func _init(cell_value: Vector3i, item_id_value: int, position_value: Vector3) -> void:
		cell = cell_value
		item_id = item_id_value
		position = position_value

var world: Node3D
var portal_triggered := false

func _init(node: Node3D) -> void:
	world = node

func trigger_portal() -> void:
	if portal_triggered or world.grid_map == null or world.grid_map.mesh_library == null:
		return
	var chosen = _select_portal_candidate_farthest_from_players()
	world.spawn_portal.rpc(chosen.cell, chosen.item_id)

func spawn_portal(cell: Vector3i, item_id: int) -> void:
	if portal_triggered:
		return
	portal_triggered = true
	if world.grid_map == null or world.grid_map.mesh_library == null or world.portal_scene == null:
		return
	var container = world.portal_container
	if container == null:
		container = world
	var tile_mesh = world.grid_map.mesh_library.get_item_mesh(item_id)
	if tile_mesh == null:
		return
	var cell_transform = _get_cell_global_transform(cell)
	var tile_instance := MeshInstance3D.new()
	tile_instance.mesh = tile_mesh
	container.add_child(tile_instance)
	tile_instance.global_transform = cell_transform
	tile_instance.material_override = world.get_node("CastleDressing").open_baked_floor(cell)
	world.grid_map.set_cell_item(cell, -1)
	var portal_instance = world.portal_scene.instantiate()
	container.add_child(portal_instance)
	if portal_instance is Node3D:
		var portal_node: Node3D = portal_instance
		portal_node.visible = false
		portal_node.global_position = cell_transform.origin + Vector3(0, -world.portal_depth_offset, 0)
		_scale_portal_surface(portal_node, tile_instance)
		var foundation := tile_instance.duplicate() as MeshInstance3D
		portal_node.add_child(foundation)
		foundation.global_transform = cell_transform.translated(Vector3.DOWN * world.portal_depth_offset)
		await _run_portal_sequence(tile_instance, portal_node, cell_transform.origin)

func _run_portal_sequence(tile_instance: MeshInstance3D, portal_instance: PortalVisual, portal_position: Vector3) -> void:
	var local_player := _get_local_player()
	var curtain := CanvasLayer.new()
	curtain.layer = 32
	var iris := ColorRect.new()
	iris.mouse_filter = Control.MOUSE_FILTER_IGNORE
	iris.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var transition := ShaderMaterial.new()
	transition.shader = preload("res://scenes/portal/iris.gdshader")
	iris.material = transition
	add_child(curtain)
	curtain.add_child(iris)
	GameState.portal_cinematic_active = true
	await _shutter(transition, 1.0, world.portal_camera_focus_duration * 0.46)
	_start_portal_camera_cinematic(local_player, portal_position)
	var camera: CharacterCameraUtils = local_player.camera_utils
	portal_instance.face_viewer(camera.camera_override_direction)
	var reveal := world.create_tween()
	reveal.tween_method(camera.compose_portal, 0.0, 1.0, world.portal_tile_slide_duration + world.portal_open_hold_duration + world.portal_camera_focus_duration)
	camera.compose_portal(0.0)
	await _shutter(transition, 0.0, world.portal_camera_focus_duration * 0.54)
	portal_instance.show()
	GameState.portal_position = portal_position
	GameState.portal_active = true
	CastleAudio.play_ui(&"portal")
	var slide_offset = _get_portal_slide_offset(tile_instance)
	var tween = world.create_tween()
	tween.tween_property(tile_instance, "global_position", tile_instance.global_position + slide_offset, world.portal_tile_slide_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	await world.get_tree().create_timer(world.portal_open_hold_duration).timeout
	await _shutter(transition, 1.0, world.portal_camera_return_duration * 0.45)
	reveal.kill()
	_finish_portal_camera_cinematic(local_player)
	camera.snap_to_character()
	portal_instance.face_viewer(camera.base_camera_offset)
	await _shutter(transition, 0.0, world.portal_camera_return_duration * 0.55)
	curtain.queue_free()
	GameState.portal_cinematic_active = false

func _shutter(material: ShaderMaterial, closure: float, duration: float) -> void:
	var tween := world.create_tween()
	var mask := func(weight: float) -> void: material.set_shader_parameter(&"closure", weight)
	tween.tween_method(mask, 1.0 - closure, closure, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished

func _collect_floor_candidates() -> Array[PortalCandidate]:
	var candidates: Array[PortalCandidate] = []
	if world.grid_map == null or world.grid_map.mesh_library == null:
		return candidates
	var floor_cells = Utils.get_floor_cells(world.grid_map)
	var clearance := ConvexPolygonShape3D.new()
	var envelope := PackedVector3Array()
	for index in 12:
		var rim := Vector3.FORWARD.rotated(Vector3.UP, TAU * index / 12.0) * 1.77
		envelope.append(rim + Vector3.UP * 0.09)
		envelope.append(rim + Vector3.UP * 3.8)
	envelope.append_array(CharacterCameraUtils.portal_camera_path())
	clearance.points = envelope
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = clearance
	query.collision_mask = 1
	var excluded_players: Array[RID] = []
	for player in world.player_container.get_children():
		if player is CollisionObject3D:
			excluded_players.append(player.get_rid())
	query.exclude = excluded_players
	var navigation: CastleNavigation = world.round_utils.navigation
	for cell in floor_cells:
		var item_id = world.grid_map.get_cell_item(cell)
		var candidate_position = world.grid_map.to_global(world.grid_map.map_to_local(cell))
		query.transform = Transform3D(Basis.looking_at(_interior_direction(candidate_position), Vector3.UP, true), candidate_position)
		if not world.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			continue
		if not navigation.can_reach_floor(candidate_position):
			continue
		candidates.append(PortalCandidate.new(cell, item_id, candidate_position))
	return candidates

func _select_portal_candidate_farthest_from_players() -> PortalCandidate:
	var candidates = _collect_floor_candidates()
	assert(not candidates.is_empty(), "Portal requires at least one floor tile candidate.")
	var player_positions = _get_player_positions()
	var best_index = _find_candidate_index_farthest_from_players(candidates, player_positions)
	assert(best_index >= 0, "Portal candidate selection returned an invalid index.")
	return candidates[best_index]

func _find_candidate_index_farthest_from_players(candidates: Array[PortalCandidate], player_positions: Array[Vector3]) -> int:
	if player_positions.is_empty():
		return 0
	var best_index := 0
	var best_min_distance := -INF
	for index in candidates.size():
		var candidate_position: Vector3 = candidates[index].position
		var closest_player_distance := INF
		for player_position in player_positions:
			var distance_to_player := candidate_position.distance_to(player_position)
			if distance_to_player < closest_player_distance:
				closest_player_distance = distance_to_player
		if closest_player_distance > best_min_distance:
			best_min_distance = closest_player_distance
			best_index = index
	return best_index

func _get_player_positions() -> Array[Vector3]:
	var positions: Array[Vector3] = []
	for player in world.player_container.get_children():
		if player is Node3D:
			positions.append(player.global_position)
	return positions

func _get_local_player() -> Node:
	for player in world.player_container.get_children():
		if player.peer_id == world.multiplayer.get_unique_id():
			return player
	return null

func _get_cell_global_transform(cell: Vector3i) -> Transform3D:
	var local_position = world.grid_map.map_to_local(cell)
	var local_basis = world.grid_map.get_cell_item_basis(cell)
	var cell_global_basis = world.grid_map.global_transform.basis * local_basis
	var cell_global_position = world.grid_map.to_global(local_position)
	return Transform3D(cell_global_basis, cell_global_position)

func _get_portal_slide_offset(tile_instance: MeshInstance3D) -> Vector3:
	if world.grid_map == null:
		return Vector3.ZERO
	var tile_size = world.grid_map.cell_size.x
	var tile_height = world.grid_map.cell_size.y
	if tile_instance != null:
		var tile_bounds = tile_instance.get_aabb().size
		tile_size = max(tile_size, max(tile_bounds.x, tile_bounds.z))
		tile_height = max(tile_height, tile_bounds.y)
	var direction = world.grid_map.global_transform.basis.x
	if direction.length() == 0.0:
		direction = Vector3.RIGHT
	var down = - world.grid_map.global_transform.basis.y
	if down.length() == 0.0:
		down = Vector3.DOWN
	return (direction.normalized() * tile_size + down.normalized() * tile_height * 0.25) * world.portal_tile_slide_distance_multiplier

func _start_portal_camera_cinematic(local_player: Node, portal_position: Vector3) -> void:
	assert(local_player != null)
	GameState.portal_cinematic_active = true
	var corner_direction := _interior_direction(portal_position)
	var approach_damping_time_constant = SmoothDamp.damping_time_constant_for_progress_fraction(world.portal_camera_focus_duration)
	local_player.camera_utils.set_camera_override(portal_position + CharacterCameraUtils.PORTAL_FOCUS, corner_direction, world.portal_camera_zoom_fov, approach_damping_time_constant)

func _finish_portal_camera_cinematic(local_player: Node) -> void:
	var camera_utils = local_player.camera_utils
	camera_utils.clear_camera_override()
	var return_damping_time_constant = SmoothDamp.damping_time_constant_for_progress_fraction(world.portal_camera_return_duration)
	camera_utils.set_temporary_camera_damping_time_constant(return_damping_time_constant, world.portal_camera_return_duration)

func _scale_portal_surface(portal_node: Node3D, tile_instance: MeshInstance3D) -> void:
	if portal_node == null or tile_instance == null or world.grid_map == null:
		return
	var surface_node = portal_node.get_node_or_null("PortalSurface")
	if surface_node == null or not surface_node is MeshInstance3D:
		return
	var surface_mesh = surface_node.mesh
	var base_size = 1.0
	if surface_mesh is QuadMesh:
		var quad_mesh: QuadMesh = surface_mesh
		base_size = maxf(quad_mesh.size.x, quad_mesh.size.y)
	var tile_bounds = tile_instance.get_aabb().size
	var cell_size = world.grid_map.cell_size
	var portal_size = maxf(maxf(tile_bounds.x, tile_bounds.z), maxf(cell_size.x, cell_size.z))
	if portal_size <= 0.0 or base_size <= 0.0:
		return
	var scale_factor = (portal_size / base_size) * 1.05
	portal_node.set_diameter(scale_factor)

static func _interior_direction(portal_position: Vector3) -> Vector3:
	var tile := Vector2(portal_position.x, portal_position.z)
	for bounds in CastleDressing.ROOM_BOUNDS:
		if bounds.has_point(tile):
			var center := bounds.get_center()
			return Vector3(1 if tile.x <= center.x else -1, 0, 1 if tile.y <= center.y else -1).normalized()
	return Vector3(1, 0, 1).normalized()
