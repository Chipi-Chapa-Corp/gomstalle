extends RefCounted

const REACH := 1.65
const MAX_HEIGHT := 1.42
const MAX_DEPTH := 1.95
const STEP_HEIGHT := 0.32

var handhold: Vector3
var duration: float
var _points := PackedVector3Array()

func plan(character: CharacterBody3D, direction: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = character.space
	var origin := character.global_position
	var knee := origin + Vector3.UP * 0.43
	var ray := PhysicsRayQueryParameters3D.create(knee, knee + direction * REACH, character.collision_mask, [character.get_rid()])
	ray.hit_from_inside = true
	var front := space.intersect_ray(ray)
	if front.is_empty() or not front.collider is StaticBody3D or direction.dot(front.normal) > -0.65:
		return false
	ray.to = front.position + direction * 0.12
	ray.from = ray.to
	ray.from.y = origin.y + MAX_HEIGHT
	var top := space.intersect_ray(ray)
	if top.is_empty() or top.rid != front.rid or top.normal.y < 0.92:
		return false
	ray.from = front.position + direction * MAX_DEPTH
	ray.to = front.position
	var back := space.intersect_ray(ray)
	if back.is_empty() or back.rid != front.rid or direction.dot(back.normal) < 0.65:
		return false
	var capsule: CapsuleShape3D = character.regular_collider.shape
	var clearance := capsule.radius + 0.06
	var exit: Vector3 = back.position + direction * (clearance + 0.48)
	exit.y = origin.y
	ray.from = exit + Vector3.UP * STEP_HEIGHT
	ray.to = exit + Vector3.DOWN * STEP_HEIGHT
	var floor_hit := space.intersect_ray(ray)
	if floor_hit.is_empty() or floor_hit.normal.y < 0.9:
		return false
	handhold = top.position
	var approach := origin + direction * maxf(0.0, knee.distance_to(front.position) - clearance)
	var departure: Vector3 = back.position + direction * clearance
	approach.y = handhold.y + 0.08
	departure.y = approach.y
	var peak := approach.lerp(departure, 0.5) + Vector3.UP * 0.12
	_points = PackedVector3Array([origin, approach, peak, departure, floor_hit.position])
	var sweep := PhysicsShapeQueryParameters3D.new()
	sweep.shape = capsule
	sweep.collision_mask = character.collision_mask
	sweep.exclude = ray.exclude
	for index in _points.size() - 1:
		sweep.transform = character.regular_collider.global_transform
		sweep.transform.origin += _points[index] - origin + Vector3.UP * 0.02
		sweep.motion = _points[index + 1] - _points[index]
		if space.cast_motion(sweep)[0] < 1.0:
			return false
	duration = clampf(origin.distance_to(floor_hit.position) / character.base_move_speed, 0.42, 0.62)
	return true

func sample(progress: float) -> Vector3:
	var phase := progress * (_points.size() - 1)
	var segment := mini(floori(phase), _points.size() - 2)
	return _points[segment].lerp(_points[segment + 1], phase - segment)
