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
const DEN := Vector2(-9.25, 1.5)
const PEN_RADIUS := 0.9
const LANTERNS := [Vector2(-12.9, -4.9), Vector2(8.9, 2.2), Vector2(13.9, -6.3), Vector2(-19.5, -8.6), Vector2(19.6, -1.5), Vector2(0.6, -9.6)]
const DECK := Vector3(5, 7.8, -34)
const ROOTS := [Vector2(-16, 5), Vector2(-7.0, -3.4), Vector2(8.9, -4.6), Vector2(14.5, -7.5), Vector2(-9.9, 14.8), Vector2(16.8, 11),
	Vector2(20.6, -15.2), Vector2(-22.8, 17.0), Vector2(9.6, 18.2)]
const EXITS: Array[Vector2] = [Vector2(24.7, 1.5), Vector2(2.0, -17.2)]
const HOMEWARD: Array[Vector2] = [Vector2.RIGHT, Vector2.UP]
const PORCH := 1.7
const SPROUTS: Array[Vector2] = [Vector2(-19.5, -10.4), Vector2(-7.0, -13.0), Vector2(3.2, -13.2), Vector2(12.6, -10.2), Vector2(17.4, -12.8), Vector2(22.6, -10.6),
	Vector2(19.3, -6.2), Vector2(23.0, 4.8), Vector2(19.2, 2.0), Vector2(22.6, 15.0), Vector2(16.4, 14.6), Vector2(12.8, 18.4), Vector2(-5.0, 19.8),
	Vector2(-15.4, 15.4), Vector2(-20.8, 12.0), Vector2(-18.6, -4.2), Vector2(13.4, 5.2), Vector2(-6.3, 4.6), Vector2(7.2, 4.4), Vector2(0.6, 10.6), Vector2(1.4, -2.8)]
const PLAZA := Vector2(0.5, 4.0)
const PLAZA_RADIUS := 10.4
const DAIS := 1.55
const MASTS: Array[Vector2] = [Vector2(9.6, 7.2), Vector2(9.7, 13.4), Vector2(0.4, 13.9), Vector2(-6.8, 10.0), Vector2(-7.9, 5.2), Vector2(-3.2, -4.4), Vector2(3.5, -4.7), Vector2(8.5, 1.3)]
const STALL := 6
const LOGS := [Vector2(-16.3, 12.8), Vector2(10.2, -12.4), Vector2(21.4, 8.4), Vector2(-16.2, -1.7), Vector2(-15.7, 18.9), Vector2(23.6, 12.4),
	Vector2(4.4, 7.9), Vector2(-3.4, 7.9), Vector2(-3.4, 0.1), Vector2(4.4, 0.1),
	Vector2(0.9, -6.4), Vector2(-8.9, 8.2), Vector2(-3.5, 15.0), Vector2(5.6, 13.5), Vector2(11.6, 10.2)]
const ANGLES := [0.35, -0.5, 1.24, -0.29, 0.18, 1.02, -2.27, 2.29, 0.87, -0.72, 0.05, 1.99, 2.67, -2.65, -2.08]
const CAPS := [Vector2(-12.9, 4.4), Vector2(1.9, 17.4), Vector2(6.0, -10.2), Vector2(12.4, 2.8),
	Vector2(-11.0, 10.4), Vector2(-11.6, 0.7), Vector2(-17.7, -6.5), Vector2(11.6, -8.8),
	Vector2(-5.2, -10.4), Vector2(17, -3.9), Vector2(26.6, 9.0), Vector2(15.4, 7.2),
	Vector2(-17.6, -15.6), Vector2(13.4, -17.4), Vector2(24.8, -8.6), Vector2(19.4, 16.6),
	Vector2(-6.8, 19.4), Vector2(-25.4, -1.0)]
const THICKET_RADII: Array[float] = [0.85, 1.08, 0.74]
const THICKETS: Array[Vector2] = [
	Vector2(12.4, 15.0), Vector2(-17, -12), Vector2(-10.6, -4.4),
	Vector2(18.0, -8.2), Vector2(2.6, -11.2), Vector2(11.6, -0.65),
	Vector2(14.4, -12.4), Vector2(18.2, 5.0), Vector2(-7.4, -7.6),
	Vector2(-14.9, 9.0), Vector2(5.4, 17.4), Vector2(-13.9, 15.6),
	Vector2(-21.0, -13.9), Vector2(8.4, -16.6), Vector2(24.4, -13.2),
	Vector2(15.4, 18.4), Vector2(-18.6, 1.4), Vector2(-1.4, 19.8)
]

const CORNER := Vector2(2.36, 1.0)
const STATUE := 0.22
const FAIR: Array[Vector2] = [Vector2(0.4, 18.6), Vector2(1.2, 19.2), Vector2(2.8, 18.9), Vector2(-20.1, -9.0), Vector2(-20.5, -8.3), Vector2(-0.6, -8.3), Vector2(-1.9, -8.2), Vector2(10.9, 8.0)]

static var STATUES := _line_up()

static func _line_up() -> PackedVector2Array:
	var row := PackedVector2Array()
	for index in range(STALL, LOGS.size()):
		var side := 1.0 if index % 2 == 0 else -1.0
		for corner: Vector2 in [CORNER * Vector2(side, 1), CORNER * Vector2(-side, -1)]:
			row.append(LOGS[index] + corner.rotated(-ANGLES[index]))
	row.append_array(PackedVector2Array(FAIR))
	return row

static func gate(index: int) -> Vector2:
	return EXITS[index] + HOMEWARD[index] * PORCH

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
