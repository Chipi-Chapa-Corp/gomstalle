extends SceneTree

const Pressure := preload("pressure.gd")
const Elder := preload("../troll/troll.gd")

var trail := Pressure.new()
var errors := PackedStringArray()

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var elder := Elder.new()
	root.add_child(elder)
	elder.setup()
	for yaw: float in [0.0, 0.7, PI * 0.5, PI]:
		trail.clear()
		elder.rotation.y = yaw
		elder.position = Vector3.UP
		elder.animate(0.0, 0.0, &"idle", 0.0)
		trail.walk(elder)
		_expect(_blank(), "Airborne feet pressed the ground")
		elder.position = Vector3.ZERO
		trail.walk(elder)
		for side in elder._sides:
			var boot := side.foot.global_transform
			var center := boot * Pressure.FOOT
			var mark := _nearest(center)
			_expect(_offset(mark, center) < 0.01, "No print under a planted boot")
			_expect(absf(angle_difference(mark.b, atan2(boot.basis.z.x, boot.basis.z.z))) < 0.01, "Print lost the boot heading")
			_expect(_offset(_nearest(center + boot.basis.z * 0.6), center) < 0.01, "Toe lies outside the print's cells")
		var before := trail.field.duplicate() as Image
		_expect(trail.walk(elder) == null, "Standing still repeated the stomp")
		_expect(trail.field.get_data() == before.get_data(), "Standing still pressed again")
	var initial := elder._sides[0].foot.to_global(Pressure.FOOT)
	var landings := 0
	for tick in 120:
		elder.position += elder.basis.z * (5.65 / 60.0)
		elder.animate(1.0 / 60.0, 5.65, &"run", 0.0)
		var boot := trail.walk(elder)
		if boot:
			landings += 1
			var point := boot.to_global(Pressure.FOOT)
			_expect(point.y <= 0.04 and _offset(_nearest(point), point) < 0.01, "Footfall missed its own impression")
		for side in elder._sides:
			var sole := side.foot.to_global(Pressure.FOOT)
			if sole.y < 0.005:
				_expect(_offset(_nearest(sole), sole) < 0.26, "Planted boot slid off its print at %s" % sole)
	_expect(landings in [6, 7], "Unexpected step count %d" % landings)
	_expect(_offset(_nearest(initial), initial) < 0.01, "Walking erased an earlier step")
	_trample(elder)
	trail.clear()
	_expect(_blank(), "Footprints survived a new match")
	for failure in errors:
		push_error(failure)
	print("Pressure failures ", errors.size(), ", landings ", landings)
	quit(int(not errors.is_empty()))

func _trample(elder: Elder) -> void:
	trail.clear()
	var pressed: Array[Color] = []
	for leg in 13:
		var heading := PI * (leg % 2)
		var lane := Vector3((leg % 5) * 0.09, 0.0, -4.0 if leg % 2 == 0 else 4.0)
		for tick in 85:
			if leg == 12:
				heading = tick * 0.09
			elder.rotation.y = heading
			if tick == 0:
				elder.position = lane
			elif leg < 12:
				elder.position += elder.basis.z * (5.65 / 60.0)
			elder.animate(1.0 / 60.0, 5.65, &"run", 0.0)
			var boot := trail.walk(elder)
			if boot:
				var point := boot.to_global(Pressure.FOOT)
				pressed.append(Color(point.x, point.z, atan2(boot.global_basis.z.x, boot.global_basis.z.z), 1.0))
	var lost := 0
	for mark in pressed:
		var forward := Vector3(sin(mark.b), 0.0, cos(mark.b))
		for along: float in [-Pressure.HEEL, 0.0, Pressure.TOE]:
			var point := Vector3(mark.r, 0.0, mark.g) + forward * along
			if not _covered(point):
				lost += 1
	print("Trampled ", pressed.size(), " prints, lost spots ", lost)
	_expect(pressed.size() > 40, "Trampling test barely walked")
	_expect(lost == 0, "Repeated traffic erased pressed ground at %d spots" % lost)

func _covered(point: Vector3) -> bool:
	var at := Vector2(point.x, point.z)
	var cell := Vector2i(((at - Pressure.ORIGIN) / Pressure.CELL).floor())
	for layer in Pressure.LAYERS:
		var held := trail.field.get_pixel(cell.x * Pressure.LAYERS + layer, cell.y)
		if held.a > 0.0 and Pressure.spine(at, held) < 0.43:
			return true
	return false

func _blank() -> bool:
	return trail.field.get_data().count(0) == trail.field.get_data().size()

func _nearest(point: Vector3) -> Color:
	var cell := Vector2i(((Vector2(point.x, point.z) - Pressure.ORIGIN) / Pressure.CELL).floor())
	var best := Color(INF, INF, 0.0, 0.0)
	for layer in Pressure.LAYERS:
		var held := trail.field.get_pixel(cell.x * Pressure.LAYERS + layer, cell.y)
		if held.a > 0.0 and _offset(held, point) < _offset(best, point):
			best = held
	return best

func _offset(mark: Color, point: Vector3) -> float:
	return Vector2(mark.r, mark.g).distance_to(Vector2(point.x, point.z))

func _expect(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
