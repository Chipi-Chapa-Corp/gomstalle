extends RefCounted

const LIMIT := Vector2(20.3, 15.4)
const MILL := Vector2(-14, -8)
const DECK := Vector3(5, 3, -17)
const ROOTS := [Vector2(-16, 5), Vector2(-6.3, -3.1), Vector2(6.7, 3.8), Vector2(14.5, -7.5), Vector2(-5.4, 12.0), Vector2(16.8, 11)]
const STONES := [Vector2(-17.5, 11), Vector2(1.4, -7.8), Vector2(16.2, 1.8), Vector2(2.2, 12.8)]
const LOGS := [Vector2(-9.4, 5.2), Vector2(7.5, -4.1), Vector2(10.2, 10.3), Vector2(-16.2,-1.7)]
const ANGLES := [0.35, -0.5, 1.24, -0.29]
const CAPS := [Vector2(-3, 2.6), Vector2(-3.9, 8), Vector2(1.2, 5.8), Vector2(11.9, 2.4),
	Vector2(-10.2, 11.6), Vector2(-11.6, 0.7), Vector2(-17.7, -6.5), Vector2(9.8,-9.6),
	Vector2(-5.2, -10.4), Vector2(17, -3.9), Vector2(4, -0.8), Vector2(13.9, 7.8)]
const THICKET_RADII: Array[float] = [0.85, 1.08, 0.74]
const THICKETS: Array[Vector2] = [
	Vector2(-6.2, 1.1), Vector2(-17, -12), Vector2(-9.9, -4.1),
	Vector2(2.5, -3.5), Vector2(5, -7.9), Vector2(10.5, -0.65),
	Vector2(13.7, -12.1), Vector2(17.6, 5.5), Vector2(-7.2, -7),
	Vector2(-12.6, 8.6), Vector2(6.2, 12.6), Vector2(-1.35, 12.15)
]

static func thicket_radius(index: int) -> float:
	return THICKET_RADII[index % THICKET_RADII.size()]

static func thicket_at(at: Vector2) -> int:
	for index in THICKETS.size():
		var radius := thicket_radius(index)
		if at.distance_squared_to(THICKETS[index]) < radius * radius:
			return index
	return -1

static func point(at: Vector2, height := 0.0) -> Vector3:
	return Vector3(at.x, height, at.y)
