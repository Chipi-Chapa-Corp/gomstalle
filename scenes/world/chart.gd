extends CanvasLayer

const UI := preload("res://theme/castle/castle_theme.gd")
const Art := preload("res://theme/castle/hud_art.gd")
const EmberSource := preload("res://scenes/pile/script.gd")
const DIAL := preload("res://scenes/world/chart.svg")
const BRASS := Color("e4bd7b")
const FLAME := Color("ffd580")
const ENAMEL := Color("0b1521")
const FACE_RADIUS := 242.0

var _world: Node3D
var _local: CharacterBody3D
var _focus: CharacterBody3D
var _navigation: CastleNavigation
var _dial := Node2D.new()
var _face := Sprite2D.new()
var _plan := Node2D.new()
var _marks := Node2D.new()
var _bounds: Rect2
var _scale: float
var _path := PackedVector3Array()
var _last_origin := Vector3.INF
var _targets: Dictionary[Vector3, String] = {}
var _sources: Dictionary[Vector3, int] = {}
var _goals: Array[Vector3] = []
var _flame := Art.icon(Art.Icon.WOOD)
var _destination: Vector3
var _caption := UI.frame(12, 8)
var _ritual := UI.icon(UI.Icon.RITUAL)
var _portal := UI.icon(UI.Icon.PORTAL)

func _init(world: Node3D) -> void:
	_world = world
	name = "Chart"
	layer = 7
	hide()

func _ready() -> void:
	add_child(_dial)
	_dial.add_child(_face)
	_dial.add_child(_marks)
	_marks.draw.connect(_draw_marks)
	get_viewport().size_changed.connect(_layout)
	_layout()
	for cell in Utils.get_floor_cells(_world.grid_map):
		var floor_tile := _tile_bounds(cell)
		_bounds = floor_tile if not _bounds.has_area() else _bounds.merge(floor_tile)
	_scale = FACE_RADIUS / (_bounds.size.length() * 0.5)
	var print_layer := SubViewport.new()
	print_layer.size = DIAL.get_size()
	print_layer.disable_3d = true
	print_layer.transparent_bg = true
	print_layer.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(print_layer)
	_plan.draw.connect(_draw_plan)
	_plan.scale = DIAL.get_size() / 600.0
	_plan.position = DIAL.get_size() * 0.5
	print_layer.add_child(_plan)
	_face.texture = print_layer.get_texture()
	_face.scale = Vector2.ONE / _plan.scale

func _layout() -> void:
	var viewport := get_viewport().get_visible_rect().size
	var radius := minf(viewport.x * 0.19, viewport.y * 0.3)
	_dial.scale = Vector2.ONE * radius / 270.0
	_dial.position = Vector2(viewport.x - radius - 43.0, viewport.y * 0.47)

func _physics_process(_delta: float) -> void:
	if not _world.round_utils.initialized:
		return
	set_physics_process(false)
	if multiplayer.is_server():
		_navigation = _world.round_utils.navigation
	else:
		_navigation = CastleNavigation.new(_world)
		_navigation.build()

func _process(_delta: float) -> void:
	if not is_instance_valid(_local) and _navigation != null:
		_local = _world.player_container.get_node_or_null(str(multiplayer.get_unique_id()))
	visible = is_instance_valid(_local) and _local.camera_utils.surveying and not GameState.portal_cinematic_active
	if not visible:
		return
	var watching: CharacterBody3D = _local.camera_utils.watching
	_focus = watching if is_instance_valid(watching) and _teammate(watching) else _local
	_face.rotation = -_flat(_local.camera.global_basis.x).angle()
	_update_route()
	_marks.queue_redraw()

func _teammate(actor: CharacterBody3D) -> bool:
	return _local.peer_id != GameState.hunter_peer_id and actor.peer_id != GameState.hunter_peer_id \
		and actor != _local and not actor.is_dead and GameState.can_player_act(actor.peer_id)

func _update_route() -> void:
	var targets: Dictionary[Vector3, String] = {}
	var sources: Dictionary[Vector3, int] = {}
	var goals: Array[Vector3] = []
	if GameState.portal_active:
		targets[GameState.portal_position] = tr("Portal")
	else:
		var needs_embers: bool = _focus.peer_id != GameState.hunter_peer_id and not _focus.inventory.has_item(
			CharacterInventory.InventoryItem.WOOD, RitualStation.required_amount_per_use)
		for station: RitualStation in _world.shrine_utils.shrine_nodes:
			if station.is_active and not station.is_filled:
				targets[station.artwork.global_position] = station.task_name
				if station.current_amount > 0:
					goals.append(station.artwork.global_position)
		if needs_embers and goals.size() < targets.size():
			for source in get_tree().get_nodes_in_group("interactible"):
				if source is EmberSource and source.current_amount > 0:
					sources[source.global_position] = source.current_amount
					targets[source.global_position] = tr_n("%d ember", "%d embers", source.current_amount) % source.current_amount
					goals.append(source.global_position)
		else:
			goals = targets.keys()
	if goals.is_empty():
		goals = targets.keys()
	var origin := _focus.global_position
	if targets == _targets and goals == _goals and origin.distance_squared_to(_last_origin) < 1.0:
		return
	_targets = targets
	_sources = sources
	_goals = goals.duplicate()
	_last_origin = origin
	_path.clear()
	var shortest := INF
	goals.sort_custom(func(left: Vector3, right: Vector3) -> bool:
		return origin.distance_squared_to(left) < origin.distance_squared_to(right))
	for goal: Vector3 in goals:
		if origin.distance_to(goal) >= shortest:
			break
		var path := _navigation.find_path(origin, goal)
		var length := origin.distance_to(path[0]) + goal.distance_to(path[-1])
		for index in range(1, path.size()):
			length += path[index].distance_to(path[index - 1])
		if length < shortest:
			shortest = length
			_path = path
			_destination = goal

static func _flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)

func _tile_bounds(cell: Vector3i) -> Rect2:
	var grid: GridMap = _world.grid_map
	var item := grid.get_cell_item(cell)
	var placement := Transform3D(grid.get_cell_item_basis(cell), grid.map_to_local(cell))
	var box := grid.global_transform * placement * grid.mesh_library.get_item_mesh_transform(item) * grid.mesh_library.get_item_mesh(item).get_aabb()
	return Rect2(_flat(box.position), _flat(box.size))

func _project(point: Vector3) -> Vector2:
	return (_flat(point) - _bounds.get_center()).rotated(_face.rotation) * _scale

func _draw_plan() -> void:
	_plan.draw_texture_rect(DIAL, Rect2(-300, -300, 600, 600), false)
	for index in 180:
		var radial := Vector2.UP.rotated(TAU * index / 180)
		if index % 45 == 0:
			continue
		var major := index % 5 == 0
		_plan.draw_line(radial * (255 if major else 260), radial * 266, BRASS if major else UI.BORDER, 1.0, true)
	_plan.draw_colored_polygon(PackedVector2Array([Vector2(0, -261), Vector2(-7, -230), Vector2(0, -234)]), UI.GOLD)
	_plan.draw_colored_polygon(PackedVector2Array([Vector2(0, -261), Vector2(7, -230), Vector2(0, -234)]), Color("a47542"))
	_plan.draw_set_transform(-_bounds.get_center() * _scale)
	var grid: GridMap = _world.grid_map
	var walls := PackedVector2Array()
	var joints := PackedVector2Array()
	var windows := PackedVector2Array()
	var stairs := PackedVector2Array()
	var pillars := PackedVector2Array()
	var terrace: Rect2
	for cell in grid.get_used_cells():
		var item := grid.mesh_library.get_item_name(grid.get_cell_item(cell))
		if item.begins_with("floor_"):
			var tile := _tile_bounds(cell)
			tile.position *= _scale
			tile.size *= _scale
			if cell.y > 0:
				terrace = tile if not terrace.has_area() else terrace.merge(tile)
				continue
			var floor_ink := Color("263844")
			if item.begins_with("floor_wood"):
				floor_ink = Color("36363e")
			elif item.begins_with("floor_dirt"):
				floor_ink = Color("253c3c")
			_plan.draw_rect(tile.grow(0.2), floor_ink)
			_plan.draw_rect(tile.grow(-0.5), Color("b7d5e908"), false, 0.5)
			continue
		var center := _flat(grid.to_global(grid.map_to_local(cell))) * _scale
		var basis := grid.global_basis * grid.get_cell_item_basis(cell)
		var across := _flat(basis.x) * 2.0 * _scale
		var down := _flat(basis.z) * 2.0 * _scale
		match item:
			"wall", "stairs_wall_right":
				walls.append_array([center - across, center + across])
				if item == "stairs_wall_right":
					for step in 6:
						var edge := center + across * (step * 0.4 - 1.0)
						stairs.append_array([edge + down * 0.23, edge + down * 1.8])
			"wall_half":
				walls.append_array([center, center + across])
			"wall_half_endcap_sloped":
				walls.append_array([center - across, center])
			"wall_corner", "wall_Tsplit", "wall_crossing":
				var start := center - down if item == "wall_crossing" else center
				var finish := center if item == "wall_corner" else center + across
				walls.append_array([center - across, finish, start, center + down])
				joints.append(center)
			"wall_open_scaffold":
				walls.append_array([center - across, center - across * 0.875, center + across * 0.875, center + across])
			"wall_window_open":
				var opening := across * 0.6
				walls.append_array([center - across, center - opening, center + opening, center + across])
				for side in [-0.16, 0.16]:
					var offset: Vector2 = center + down * side
					windows.append_array([offset - opening, offset + opening])
			"pillar":
				pillars.append(center)
	_plan.draw_rect(terrace, Color("425564"))
	var dressing: CastleDressing = _world.get_node("CastleDressing")
	for furnishing in dressing.get_furniture_bounds():
		var footprint := Rect2(_flat(furnishing.position) * _scale, _flat(furnishing.size) * _scale)
		if footprint.get_area() > 25 and furnishing.position.y < 1.8:
			_plan.draw_rect(footprint, Color("0d142774"))
	_plan.draw_multiline(walls, UI.INK, 4.7, true)
	_plan.draw_multiline(walls, BRASS, 1.6, true)
	_plan.draw_multiline(windows, UI.GOLD, 0.85, true)
	_plan.draw_multiline(stairs, UI.GOLD, 1.1, true)
	for joint in joints:
		_plan.draw_rect(Rect2(joint - Vector2.ONE * 2, Vector2.ONE * 4), UI.GOLD)
	for pillar in pillars:
		_plan.draw_circle(pillar, 2.7, UI.INK, true, -1, true)
		_plan.draw_circle(pillar, 1.8, BRASS, false, 0.8, true)
	for door: Node3D in _world.get_node("Interactibles/Doors").get_children():
		var center := _flat(door.global_position) * _scale
		var across := _flat(door.global_basis.x) * _scale
		for side in [-1, 1]:
			_plan.draw_line(center + across * side, center + across * side * 2, UI.GOLD, 2.4, true)
		_plan.draw_arc(center - across, _scale * 2, across.angle(), across.angle() + PI * 0.5, 10, UI.BORDER, 0.9, true)
		_plan.draw_line(center - across, center - across - across.orthogonal() * 2, BRASS, 1.1, true)

func _draw_marks() -> void:
	var north := Vector2.UP.rotated(_face.rotation) * 213 + Vector2(-14, 8)
	_marks.draw_string(UI.display_font, north, tr("N"), HORIZONTAL_ALIGNMENT_CENTER, 28, 24, UI.GOLD)
	var tint := UI.MINT if GameState.portal_active else FLAME
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)
	if not _path.is_empty():
		var route := PackedVector2Array([_project(_focus.global_position)])
		for waypoint in _path:
			route.append(_project(waypoint))
		route.append(_project(_destination))
		_marks.draw_polyline(route, Color(UI.INK, 0.75), 4, true)
		_marks.draw_polyline(route, Color(tint, 0.55), 1.3, true)
		for index in range(1, route.size() - 1, 2):
			_marks.draw_circle(route[index], 1.5, tint, true, -1, true)
		_draw_caption(tint)
	for actor: CharacterBody3D in _world.player_container.get_children():
		if actor != _focus and _teammate(actor):
			var point := _project(actor.global_position)
			_marks.draw_circle(point, 6, UI.INK, true, -1, true)
			_marks.draw_circle(point, 4, UI.MINT, true, -1, true)
			_marks.draw_circle(point, 2, UI.PAPER, true, -1, true)
	for target in _targets:
		var point := _project(target)
		if _sources.has(target):
			var size := 10.0 if target == _destination else 5.0 + _sources[target]
			_marks.draw_circle(point, size + 1, UI.INK, true, -1, true)
			if target == _destination:
				_marks.draw_circle(point, size + 2, tint, false, 1.4, true)
			_marks.draw_texture_rect(_flame, Rect2(point - Vector2.ONE * size, Vector2.ONE * size * 2), false)
			continue
		var radius := 14.0 if target == _destination else 11.0
		_marks.draw_circle(point, radius + 5.0 + pulse * 3.0, Color(tint, 0.13), true, -1, true)
		_marks.draw_circle(point, radius, ENAMEL, true, -1, true)
		if target == _destination:
			_marks.draw_circle(point, radius + 1, tint, false, 1.4, true)
		var extent := Vector2.ONE * radius * 0.84
		_marks.draw_texture_rect(_portal if GameState.portal_active else _ritual, Rect2(point - extent, extent * 2), false, tint)
		if (target.y > 2.0) != (_focus.global_position.y > 2.0):
			var direction := Vector2.UP if target.y > 2.0 else Vector2.DOWN
			_chevron(point + direction * (radius + 5), direction, tint)
	var player := _project(_focus.global_position)
	var forward := _flat(_focus.model.global_basis.z).normalized().rotated(_face.rotation)
	var wing := forward.orthogonal() * 9.0
	var tail := player - forward * 10
	var arrow := PackedVector2Array([player + forward * 15, tail - wing, player - forward * 5, tail + wing, player + forward * 15])
	var color := UI.DANGER if _focus.is_hunter else UI.MINT
	_marks.draw_circle(player, 16 + pulse * 3.0, Color(color, 0.19), true, -1, true)
	_marks.draw_polyline(arrow, UI.INK, 5.5, true)
	_marks.draw_colored_polygon(arrow, color)
	_marks.draw_polyline(arrow, UI.PAPER, 1.6, true)

func _chevron(point: Vector2, direction: Vector2, tint: Color) -> void:
	var chevron := PackedVector2Array([point + Vector2(-6, 0), point + direction * 5, point + Vector2(6, 0)])
	_marks.draw_polyline(chevron, UI.INK, 5, true)
	_marks.draw_polyline(chevron, tint, 2, true)

func _draw_caption(tint: Color) -> void:
	var task := _targets[_destination]
	var room := tr(CastleDressing.get_room_name(_destination))
	var width := ThemeDB.fallback_font.get_string_size(task, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var length := width + UI.display_font.get_string_size(room, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x + 80
	var plate := Rect2(roundf(-length / 2), 285, length, 52)
	_marks.draw_style_box(_caption, plate)
	_marks.draw_string(ThemeDB.fallback_font, plate.position + Vector2(24, 33), task, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, tint)
	_marks.draw_line(plate.position + Vector2(width + 40, 16), plate.position + Vector2(width + 40, 37), UI.BORDER)
	_marks.draw_string(UI.display_font, plate.position + Vector2(width + 56, 34), room, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, UI.PAPER)
