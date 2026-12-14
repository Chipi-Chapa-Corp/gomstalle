extends RefCounted

const Map := preload("clearing.gd")
const LAYER := 1 << 19
const MARGIN := 7.0
const CEILING := 9.0
const RADIUS := 0.24
const HEAD_RADIUS := 0.1
const NEAR := 0.09
const ROOM := 1.6
const SHOWN := 0.9
const LOOKAHEAD := 0.3
const SWINGS: Array[Vector2] = [Vector2.ZERO, Vector2(0.38, 0), Vector2(-0.38, 0), Vector2(0.75, 0), Vector2(-0.75, 0), Vector2(0, 0.35), Vector2(0, 0.65), Vector2(0, 1.0)]
const STEEPEST := 1.35
const SWING_COST := 0.35
const SWING_HOLD := 0.2
const SWING_SPEED := 3.2
const WHISKERS: Array[Vector2] = [Vector2(0.15, 0.6), Vector2(-0.15, 0.6), Vector2(0.32, 0.3), Vector2(-0.32, 0.3)]
const PULL_RATE := 13.0
const EASE_RATE := 2.6
const PULL_SPEED := 9.0
const INSIDE_PROBES: Array[Vector3] = [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK, Vector3.UP]

var length := 0.0
var swing := Vector2.ZERO

var _world: World3D
var _sphere := SphereShape3D.new()
var _query := PhysicsShapeQueryParameters3D.new()
var _choice := Vector2.ZERO
var _short := 0.0
var _pivot := Vector3.ZERO
var _offset := Vector3.ZERO

func setup(root: Node3D, sites: Array[Node3D]) -> void:
	var shapes: Dictionary[Mesh, ConcavePolygonShape3D] = {}
	var half := Vector2(Map.LIMIT.x + MARGIN, Map.LIMIT.y + MARGIN)
	var reach := AABB(Vector3(-half.x, 0.0, -half.y), Vector3(half.x * 2.0, CEILING, half.y * 2.0))
	for site in sites:
		for surface: GeometryInstance3D in site.find_children("*", "GeometryInstance3D", true, false):
			if surface.is_in_group(&"thin"):
				continue
			var mesh: Mesh
			var placements: Array[Transform3D] = []
			if surface is MultiMeshInstance3D:
				mesh = surface.multimesh.mesh
				for placement: Transform3D in surface.get_meta(&"placements"):
					placements.append(surface.global_transform * placement)
			elif surface is MeshInstance3D:
				mesh = surface.mesh
				placements.append(surface.global_transform)
			var body := StaticBody3D.new()
			body.collision_layer = LAYER
			body.collision_mask = 0
			body.top_level = true
			for placement in placements:
				if not reach.intersects(placement * mesh.get_aabb()):
					continue
				if not shapes.has(mesh):
					var shape := mesh.create_trimesh_shape()
					shape.backface_collision = true
					shapes[mesh] = shape
				var collider := CollisionShape3D.new()
				collider.shape = shapes[mesh]
				collider.transform = placement
				body.add_child(collider)
			if body.get_child_count():
				root.add_child(body)
			else:
				body.free()
	_world = root.get_world_3d()
	_query.shape = _sphere
	_query.collision_mask = LAYER

func clear(from: Vector3, to: Vector3, radius := RADIUS) -> float:
	var motion := to - from
	var distance := motion.length()
	if distance < 0.001:
		return 1.0
	var side := motion.cross(Vector3.UP if absf(motion.y) < distance * 0.99 else Vector3.RIGHT).normalized() * radius
	var lift := side.cross(motion).normalized() * radius
	var free := 1.0
	for spread: Vector3 in [Vector3.ZERO, side, -side, lift, -lift]:
		var beside := _ray(from, from + spread)
		if not beside.is_empty():
			spread = spread.limit_length(from.distance_to(beside.position) * 0.8)
		var hit := _ray(from, to + spread + motion * (radius / distance))
		if not hit.is_empty():
			free = minf(free, maxf(0.0, from.distance_to(hit.position) - radius) / distance)
	return free

func _ray(from: Vector3, to: Vector3) -> Dictionary:
	return _world.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, LAYER))

func touches(point: Vector3, radius: float) -> bool:
	_query.transform = Transform3D(Basis.IDENTITY, point)
	_sphere.radius = radius
	return not _world.direct_space_state.intersect_shape(_query, 1).is_empty()

func buried(point: Vector3) -> bool:
	return INSIDE_PROBES.filter(func(direction: Vector3) -> bool: return _faces_away(point, point + direction * 6.0)).size() >= 3

func _blocked(eye: Vector3, pivot: Vector3) -> bool:
	return touches(eye, NEAR) or _faces_away(eye, pivot)

func _faces_away(from: Vector3, to: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(from, to, LAYER)
	var nearest := _world.direct_space_state.intersect_ray(ray)
	if nearest.is_empty():
		return false
	ray.hit_back_faces = false
	var front := _world.direct_space_state.intersect_ray(ray)
	return front.is_empty() or from.distance_to(front.position) > from.distance_to(nearest.position) + 0.001

func follow(head: Vector3, pivot: Vector3, desired: Vector3, delta: float, room := ROOM) -> Vector3:
	pivot = head.lerp(pivot, clear(head, pivot, HEAD_RADIUS))
	var offset := desired - pivot
	var reach := offset.length()
	var choice := Vector2.ZERO
	if _free(pivot, offset, Vector2.ZERO) < minf(reach, room):
		var best := -INF
		for candidate in SWINGS:
			var score := minf(_free(pivot, offset, candidate), room) - candidate.length() * SWING_COST
			score += SWING_HOLD if candidate == _choice and candidate != Vector2.ZERO else 0.0
			if score > best:
				best = score
				choice = candidate
	_choice = choice
	swing = choice if delta == 0 else swing.move_toward(choice, SWING_SPEED * delta)
	var hard := _free(pivot, offset, swing)
	var soft := hard
	for whisker in WHISKERS:
		soft = minf(soft, maxf(ROOM, lerpf(reach, _free(pivot, offset, swing + Vector2(whisker.x, 0)), whisker.y)))
	if delta:
		var ahead := pivot + (pivot - _pivot) * (LOOKAHEAD / delta)
		var spin := Vector2(offset.x, offset.z).angle_to(Vector2(_offset.x, _offset.z)) * LOOKAHEAD / delta
		soft = minf(soft, maxf(SHOWN, _free(ahead, offset.rotated(Vector3.UP, spin), swing)))
	_pivot = pivot
	_offset = offset
	var wanted := reach - soft
	var rate := PULL_RATE if wanted > _short else EASE_RATE
	_short = wanted if delta == 0 else clampf(lerpf(_short, wanted, 1.0 - exp(-delta * rate)), 0.0, reach)
	var direction := turned(offset, swing).normalized()
	var target := minf(reach - _short, hard)
	length = target if delta == 0 else minf(reach, maxf(target, length - PULL_SPEED * delta))
	while length > hard and _blocked(pivot + direction * length, pivot):
		length = maxf(hard, length - NEAR)
	while length > 0.0 and touches(pivot + direction * length, NEAR):
		length = maxf(0.0, length - NEAR)
	_short = reach - length
	return pivot + direction * length

func turned(vector: Vector3, by: Vector2) -> Vector3:
	var yawed := vector.rotated(Vector3.UP, by.x)
	var axis := yawed.cross(Vector3.UP)
	if axis.is_zero_approx():
		return yawed
	var headroom := maxf(0.0, STEEPEST - asin(yawed.y / yawed.length()))
	return yawed.rotated(axis.normalized(), minf(by.y, headroom))

func _free(pivot: Vector3, offset: Vector3, by: Vector2) -> float:
	return clear(pivot, pivot + turned(offset, by)) * offset.length()
