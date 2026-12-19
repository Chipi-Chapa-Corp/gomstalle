extends RefCounted

var _maps: Array[RID] = []
var _regions: Array[RID] = []
var _synced := false

func _init(world: Node) -> void:
	var geometry := NavigationMeshSourceGeometryData3D.new()
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.geometry_collision_mask = 1
	mesh.cell_size = 0.15625
	mesh.cell_height = 0.0625
	mesh.agent_max_slope = 46.0
	mesh.agent_max_climb = 0.25
	mesh.region_min_size = 1.0
	mesh.filter_walkable_low_height_spans = true
	NavigationServer3D.parse_source_geometry_data(mesh, geometry, world)
	for knight in [false, true]:
		var surface: NavigationMesh = mesh.duplicate()
		surface.agent_height = 2.125 if knight else 0.75
		surface.agent_radius = surface.cell_size * (3 if knight else 2)
		NavigationServer3D.bake_from_source_geometry_data(surface, geometry)
		var map := NavigationServer3D.map_create()
		var region := NavigationServer3D.region_create()
		_maps.append(map)
		_regions.append(region)
		NavigationServer3D.map_set_cell_size(map, surface.cell_size)
		NavigationServer3D.map_set_cell_height(map, surface.cell_height)
		NavigationServer3D.map_set_active(map, true)
		NavigationServer3D.region_set_navigation_mesh(region, surface)
		NavigationServer3D.region_set_map(region, map)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for region in _regions:
			NavigationServer3D.free_rid(region)
		for map in _maps:
			NavigationServer3D.free_rid(map)

func ready() -> bool:
	if not _synced:
		for map in _maps:
			if NavigationServer3D.map_get_iteration_id(map) == 0 or not NavigationServer3D.map_get_closest_point_owner(map, Vector3.ZERO).is_valid():
				return false
		_synced = true
	return true

func path(origin: Vector3, destination: Vector3, knight: bool) -> PackedVector3Array:
	return NavigationServer3D.map_get_path(_maps[int(knight)], origin, destination, true)

func distance(origin: Vector3, destination: Vector3, knight: bool = false) -> float:
	var route := path(origin, destination, knight)
	if route.is_empty() or route[-1].distance_to(destination) > 2.5:
		return INF
	var total := origin.distance_to(route[0])
	for index in range(1, route.size()):
		total += route[index - 1].distance_to(route[index])
	return total + route[-1].distance_to(destination)

func direction(origin: Vector3, destination: Vector3, knight: bool) -> Vector3:
	var route := path(origin, destination, knight)
	for waypoint in route:
		var offset := (waypoint - origin).slide(Vector3.UP)
		if offset.length_squared() > 0.25:
			return offset.normalized()
	return (destination - origin).slide(Vector3.UP).normalized()
