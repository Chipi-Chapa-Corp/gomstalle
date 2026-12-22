extends RefCounted

const HOLLOW := Vector2(29.4, 22.0)
const BEND := 7.5
const WAVES := [Vector3(3, 0.5, 0.4), Vector3(7, 0.55, 1.9), Vector3(13, 0.28, 4.2)]
const LIMIT := Vector2(31.0, 23.5)
const SPURS := [Vector4(-29.6, 6.5, 3.2, 9.0)]
const LAIR := Vector2(-24, 6)
const BURROW := Vector2(23, -4)
const SPRUCE := Vector2(-10, -16.5)
const MILL := Vector2(-14, -8)
const DEN := Vector2(-8.8, 1.6)
const PEN_RADIUS := 0.9
const LANTERNS := [Vector2(-7.6, -2.95), Vector2(8.9, 2.2), Vector2(13.9, -6.3), Vector2(-19.5, -8.6), Vector2(19.6, -1.5), Vector2(0.6, -9.6)]
const DECK := Vector3(5, 7.8, -34)
const ROOTS := [Vector2(-16, 5), Vector2(-6.3, -3.1), Vector2(8.9, -4.6), Vector2(14.5, -7.5), Vector2(-9.9, 14.8), Vector2(16.8, 11),
	Vector2(20.6, -15.2), Vector2(-21.8, 15.4), Vector2(9.6, 18.2)]
const STONES: Array[Vector2] = []
const PLAZA := Vector2(0.5, 4.0)
const PLAZA_RADIUS := 10.4
const DAIS := 1.55
const MASTS: Array[Vector2] = [Vector2(9.6, 7.2), Vector2(8.9, 12.3), Vector2(0.4, 13.9), Vector2(-6.6, 11.1), Vector2(-9.3, 4.6), Vector2(-3.2, -4.4), Vector2(5.4, -4.0), Vector2(8.7, -0.6)]
const STALL := 6
const LOGS := [Vector2(-17.2, 12.6), Vector2(10.2, -12.4), Vector2(21.4, 8.4), Vector2(-16.2, -1.7), Vector2(-13.2, 17.6), Vector2(23.6, 12.4),
	Vector2(4.4, 7.9), Vector2(-3.4, 7.9), Vector2(-3.4, 0.1), Vector2(4.4, 0.1),
	Vector2(0.9, -6.4), Vector2(-8.9, 8.2), Vector2(-4.4, 13.6), Vector2(5.6, 13.5), Vector2(11.6, 10.2)]
const ANGLES := [0.35, -0.5, 1.24, -0.29, 0.18, 1.02, -2.27, 2.29, 0.87, -0.72, 0.05, 1.99, 2.67, -2.65, -2.08]
const CAPS := [Vector2(-12.9, 4.4), Vector2(1.9, 17.4), Vector2(6.0, -10.2), Vector2(12.4, 2.8),
	Vector2(-12.6, 11.0), Vector2(-11.6, 0.7), Vector2(-17.7, -6.5), Vector2(9.8, -9.6),
	Vector2(-5.2, -10.4), Vector2(17, -3.9), Vector2(25.6, 2.4), Vector2(15.4, 7.2),
	Vector2(-17.6, -15.6), Vector2(13.4, -17.4), Vector2(24.8, -8.6), Vector2(19.4, 16.6),
	Vector2(-7.4, 18.4), Vector2(-25.4, -1.0)]
const THICKET_RADII: Array[float] = [0.85, 1.08, 0.74]
const THICKETS: Array[Vector2] = [
	Vector2(12.4, 15.0), Vector2(-17, -12), Vector2(-9.9, -4.1),
	Vector2(18.0, -8.2), Vector2(4.2, -9.2), Vector2(10.5, -0.65),
	Vector2(13.7, -12.1), Vector2(18.2, 5.0), Vector2(-7.2, -7),
	Vector2(-13.4, 8.2), Vector2(5.4, 17.4), Vector2(-3.4, 17.4),
	Vector2(-21.0, -13.9), Vector2(9.6, -15.6), Vector2(24.4, -13.2),
	Vector2(15.4, 18.4), Vector2(-18.6, 1.4), Vector2(-1.4, 19.8)
]

static func rim(at: Vector2) -> float:
	var corner := at.abs() - (HOLLOW - Vector2.ONE * BEND)
	var outside := corner.max(Vector2.ZERO).length() + minf(maxf(corner.x, corner.y), 0.0) - BEND
	var angle := at.angle()
	for wave: Vector3 in WAVES:
		outside += wave.y * sin(angle * wave.x + wave.z)
	for spur: Vector4 in SPURS:
		outside += spur.z * (1.0 - smoothstep(0.0, spur.w, at.distance_to(Vector2(spur.x, spur.y))))
	return outside

static func inside(at: Vector2, inset: float) -> Vector2:
	for attempt in 4:
		var depth := rim(at) + inset
		if depth <= 0.0:
			return at
		var gradient := Vector2(rim(at + Vector2.RIGHT * 0.05) - rim(at + Vector2.LEFT * 0.05), rim(at + Vector2.DOWN * 0.05) - rim(at + Vector2.UP * 0.05)) / 0.1
		at -= gradient * (depth + 0.0005) / gradient.length_squared()
	return at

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
