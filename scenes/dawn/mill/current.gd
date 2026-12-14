extends "res://scenes/dawn/village/joinery.gd"

const SOURCE := Vector3(2.7, 4.07, -3.87)
const SILL := Vector3(2.7, 3.59, -2.57)
const LIP := Vector3(2.7, 3.22, 0.06)
const IMPACT := Vector3(2.7, 0.112, 1.73)
const SECTIONS := 24
const GRAVITY := 9.81
const DROP_AXES := [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD]

var left := PackedVector3Array()
var right := PackedVector3Array()
var levels := PackedFloat32Array()
var _previous := SOURCE
var _travel := 0.0

func build() -> void:
	for index in 17:
		var along := index / 16.0
		var spring := SOURCE.lerp(SILL, along)
		spring.y = lerpf(SOURCE.y, SILL.y, along * along * along)
		_course(spring, 0.35 + sin(along * PI) * 0.065, 1.8, 0.34 + 0.54 * along)
	for index in range(1, 19):
		var along := index / 18.0
		_course(SILL.lerp(LIP, along), 0.351, 2.1, 0.58 - 0.38 * along)
	var crest := Vector3(2.7, 2.77, 0.54)
	for index in range(1, 11):
		var along := index / 10.0
		var jet := LIP.lerp(crest, along)
		jet.y = lerpf(LIP.y, crest.y, along * along)
		_course(jet, 0.329 - 0.042 * sin(along * PI), 2.54, 0.38 + 0.62 * along)
	for index in range(1, 25):
		var angle := lerpf(atan2(crest.z, crest.y - 1.42), PI * 0.5, index / 24.0)
		var point := Vector3(2.7, 1.42 + 1.445 * cos(angle), 1.445 * sin(angle))
		_course(point, 0.339, 0.91, 0.59)
	var release := _previous
	for index in range(1, 32):
		var along := index / 32.0
		var drop := release.lerp(IMPACT, along)
		drop.y = lerpf(release.y, IMPACT.y, along * (0.32 + along * 0.68))
		var throat := 0.34 + along * 0.06 - 0.105 * sin(along * PI)
		_course(drop, throat, 1.4 + along * 3.2, 0.62 + 0.34 * along)
	var landing := _travel + _previous.distance_to(IMPACT) / 4.6
	var intake := vertices.size()
	for index in 31:
		var offset := (index - 30) * 0.11
		var center := IMPACT + Vector3(0, -offset * 0.003, offset)
		_trough(center, Vector3.RIGHT, 1.29 + offset * 0.059, landing + offset * 1.15, index > 0)
	for column in 8:
		var edge := intake - SECTIONS - 1 + column * 3
		var bed := vertices.size() - SECTIONS - 1 + 8 + column
		indices.append_array(PackedInt32Array([edge, bed, edge + 1, edge + 1, bed, bed + 1, edge + 1, bed + 1, edge + 2, edge + 2, bed + 1, edge + 3]))
	for index in range(1, 33):
		var angle := PI * index / 64.0
		var side := Vector3(cos(angle), 0, sin(angle))
		var center := IMPACT + (side - Vector3.RIGHT) * 1.8
		center.y -= index * 0.00072
		_trough(center, side, 1.29 + 0.132 * sin(angle * 2.0), _travel + center.distance_to(_previous) * 0.96)
	for index in range(1, 121):
		var distance := index * 0.1
		var depth := 3.53 + 0.252 * sin(distance * 0.608) * smoothstep(0.0, 1.5, distance)
		var altitude := 0.08896 - distance * 0.0071 - 0.035 * smoothstep(11.15, 12.0, distance)
		var center := Vector3(0.9 - distance, altitude, depth)
		var side := Vector3.UP.cross(center - _previous).normalized()
		var width := 1.29 + 0.17 * sin(distance * 1.47) - 0.096 * sin(distance * 2.4)
		_trough(center, side, width, _travel + center.distance_to(_previous) * width * 0.89)
	_spill(LIP, crest, 4, 0.25, 14)
	_spill(release, IMPACT, 7, 1.08, 26)
	_spray(IMPACT, 146, 0.59)
	_spray(release, 24, 0.18)
	_spray(crest, 44, 0.24)
	_spray(SILL, 18, 0.16)

func _course(center: Vector3, width: float, speed: float, foam: float) -> void:
	var normal := Vector3.UP if vertices.is_empty() else (center - _previous).cross(Vector3.RIGHT).normalized()
	_travel += _previous.distance_to(center) / speed
	_previous = center
	for column in SECTIONS + 1:
		var across := 1.0 - 2.0 * column / SECTIONS
		var rim := smoothstep(0.83, 1.0, absf(across))
		var point := center + Vector3.RIGHT * across * width - normal * rim * 0.063
		var outward := (normal + Vector3.RIGHT * across * rim * 1.8).normalized()
		vertex(point, outward, Color(1.0, foam, 0.5, absf(across)), Vector2(across * width, _travel))
	if vertices.size() > SECTIONS + 1:
		strip(SECTIONS)

func _trough(center: Vector3, side: Vector3, width: float, travel: float, connect := true) -> void:
	levels.append(center.y)
	_travel = travel
	_previous = center
	var heading := 0.5 + atan2(side.z, side.x) / TAU
	for column in SECTIONS + 1:
		var across := 1.0 - 2.0 * column / SECTIONS
		var shore := smoothstep(0.8, 1.0, absf(across))
		var rough := sin(travel * 8.0 + across) * 0.047 + sin(travel * 17.0 - across * 4.0) * 0.024
		var point := center + side * across * (width + rough * shore)
		point.y -= shore * (center.y + 0.046)
		if column == 0:
			right.append(Vector3(point.x, 0, point.z))
		if column == SECTIONS:
			left.append(Vector3(point.x, 0, point.z))
		var foam := 1.0 - smoothstep(0.24, 0.91, point.distance_to(IMPACT))
		vertex(point, Vector3.UP, Color(0, foam, heading, absf(across)), Vector2(across * width, travel))
	if connect:
		strip(SECTIONS)

func _spill(source: Vector3, basin: Vector3, count: int, speed: float, steps: int) -> void:
	const SIDES := 6
	var plunge := basin == IMPACT
	for index in count:
		var across := 2.0 * index / (count - 1) - 1.0
		var seed := fmod((index + 0.5) * 0.618034, 1.0)
		var offset := 0.263 * across + 0.046 * (seed - 0.5)
		var rise := 0.17 * sin(index * 2.37) if plunge else 0.0
		var origin := source + Vector3(offset, rise, -0.035)
		var height := origin.y - basin.y + 0.09
		var duration := (sqrt(speed * speed + 2.0 * GRAVITY * height) - speed) / GRAVITY
		var fan := across * (0.064 + seed * 0.144) if plunge else across * 0.09
		var overshoot := 0.019 + seed * 0.139 if plunge else 0.023 + seed * 0.042
		var drift := Vector2(fan, basin.z - origin.z + overshoot) / duration
		var velocity := Vector3(drift.x, -speed, drift.y)
		var radius := 0.025 + 0.019 * (1.0 - absf(across)) + 0.01 * seed
		for row in steps + 1:
			var age := float(row) / steps
			var time := age * duration
			var center := origin + velocity * time + Vector3.DOWN * (0.5 * GRAVITY * time * time)
			var tangent := velocity + Vector3.DOWN * (GRAVITY * time)
			var right := tangent.cross(Vector3.BACK).normalized()
			var outward := tangent.cross(right).normalized()
			var thickness := radius * sqrt(velocity.length() / tangent.length())
			var tint := Color(0.65, seed, thickness * 10.0, age)
			for corner in SIDES + 1:
				var angle := TAU * corner / SIDES
				var normal := right * sin(angle) + outward * cos(angle)
				var point := center + normal * thickness
				vertex(point, normal, tint, Vector2(point.x - source.x, time))
			if row > 0:
				strip(SIDES)
		for bead in 11:
			var phase := fmod(seed + 0.381966 * bead, 1.0)
			var spread := Vector2(sin(bead * 3.9), cos(index + bead * 1.9)) * 0.21
			_bead(origin, 0.006 + 0.006 * phase, phase, drift + spread, -speed, duration)

func _spray(center: Vector3, count: int, reach: float) -> void:
	for index in count:
		var angle := index * 2.4
		var base := center + Vector3(0.29 * cos(angle), -0.024, 0.077 * sin(angle))
		var distance := reach * (0.68 + 0.32 * sin(index * 3.1))
		var duration := sqrt(0.47 * distance)
		var drift := Vector2(cos(angle), sin(angle) + 0.46) * distance / duration
		_bead(base, 0.007 + 0.004 * sin(index), float(index) / count, drift, GRAVITY * duration * 0.5, duration)

func _bead(center: Vector3, radius: float, phase: float, drift: Vector2, speed: float, duration: float) -> void:
	var tint := Color(0.25, phase, duration, 0.5 + 0.18 * speed)
	var first := vertices.size()
	for axis: Vector3 in DROP_AXES:
		vertex(center + axis * radius, axis, tint, drift)
	for side in 4:
		var start := first + 2 + side
		var end := first + 2 + (side + 1) % 4
		indices.append_array(PackedInt32Array([first, start, end, first + 1, end, start]))
