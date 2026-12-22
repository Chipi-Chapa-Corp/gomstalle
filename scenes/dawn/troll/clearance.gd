extends RefCounted

const Elder := preload("troll.gd")
const Map := preload("../clearing.gd")
const Paths := preload("../paths.gd")

class Obstacle:
	var solid: Paths.Solid
	var bounds: Rect2
	var radius: float
	var lift := 1.0
	var tall := false

	func _init(shape: Paths.Solid) -> void:
		solid = shape
		bounds = solid.bounds.grow(5.0)
		radius = solid.radius
		if solid.center in Map.CAPS:
			radius = 1.83
		elif solid.center in Map.ROOTS:
			radius = 2.20
			tall = true
		elif solid.half == Paths.LOG_HALF or solid.center in Map.STATUES:
			lift = 0.82
		else:
			tall = true

	func proximity(back: Vector2, front: Vector2) -> float:
		var nearest := Geometry2D.get_closest_point_to_segment(solid.center, back, front)
		var surface := solid.center
		if solid.half != Vector2.ZERO:
			var local := (nearest - solid.center).rotated(solid.angle)
			surface += local.clamp(-solid.half, solid.half).rotated(-solid.angle)
			nearest = Geometry2D.get_closest_point_to_segment(surface, back, front)
		return 1.0 - smoothstep(0.23, 1.30, surface.distance_to(nearest) - radius)

class Arm:
	var side: Elder.LimbRig
	var lift := 0.0
	var tuck := 0.0

	func _init(limb: Elder.LimbRig) -> void:
		side = limb

	func pose(body: Basis, height: float, squeeze: float, delta: float) -> void:
		var response := 1.0 - exp(-delta * (16.0 if height > lift else 8.0))
		var step := 4.7 * delta
		lift = move_toward(lift, lerpf(lift, height, response), step) if delta else height
		tuck = move_toward(tuck, lerpf(tuck, squeeze, response), step * 0.78) if delta else squeeze
		if lift < 0.001:
			return
		var direction := side.signum
		var swing := side.arm.rotation.x
		var guard := Basis.from_euler(Vector3(-0.51 + 0.22 * swing, direction * 0.12, direction * 1.15))
		var close := Basis.from_euler(Vector3(-1.54 + 0.05 * swing, direction * 1.94, direction * 1.11)).rotated(Vector3.RIGHT, -0.35)
		var raised := side.arm.basis.slerp(body.transposed() * guard, lift)
		side.arm.basis = raised.slerp(body.transposed() * close, tuck)
		var bend := Vector3(-2.03 + 0.51 * tuck, 0, direction * (0.65 * tuck - 0.24))
		var flex := side.forearm.rotation.lerp(bend, lift * (1.7 - 0.7 * lift))
		side.forearm.basis = Basis.from_euler(flex) * Basis(Vector3.UP, direction * (1.0 - tuck) * lift)
		var wrist := Vector3(0.42 - 0.3 * tuck, direction * 0.42, direction * (0.09 - 0.21 * tuck))
		side.hand.rotation = side.hand.rotation.lerp(wrist, lift)

var _elder: Elder
var _arms: Array[Arm] = []
var _obstacles: Array[Obstacle] = []
var _previous: Vector2

func setup(elder: Elder) -> void:
	_elder = elder
	_previous = Vector2(elder.position.x, elder.position.z)
	for side in elder._sides:
		_arms.append(Arm.new(side))
	for solid in Paths.new()._troll.solids:
		_obstacles.append(Obstacle.new(solid))

func apply(delta: float) -> void:
	var center := Vector2(_elder.position.x, _elder.position.z)
	var lead := ((center - _previous) * (0.12 / delta)).limit_length(0.68) if delta else Vector2.ZERO
	_previous = center
	var forward := Vector2(_elder.basis.z.x, _elder.basis.z.z)
	for arm in _arms:
		var outward := forward.orthogonal() * arm.side.signum
		var flank := center + outward * 1.66
		var front := flank + forward * (0.8 + 0.65 * _elder._stride) + lead
		var back := flank - forward * 0.65
		var height := 0.0
		var tuck := 0.0
		var brim := 0.0
		for obstacle in _obstacles:
			if not obstacle.bounds.has_point(center):
				continue
			var amount := obstacle.proximity(back, front)
			height = maxf(height, amount * obstacle.lift)
			if obstacle.tall:
				tuck = maxf(tuck, smoothstep(0.25, 0.94, amount))
			elif obstacle.solid.center in Map.CAPS:
				brim = maxf(brim, smoothstep(0.0, 0.5, amount))
		arm.pose(_elder._body.basis, height, tuck * (1.0 - brim), delta)
