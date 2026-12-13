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
		_expect(trail.field.get_used_rect().size == Vector2i.ZERO, "Airborne feet pressed the ground")
		elder.position = Vector3.ZERO
		trail.walk(elder)
		_expect(_sample(Vector3.ZERO).a == 0.0, "Solid footprint between the legs")
		for side in elder._sides:
			var boot := side.foot.global_transform
			var center := boot * Pressure.FOOT
			var toe := center + boot.basis.z * 0.35
			var heel := center - boot.basis.z * 0.41
			var waist := center - boot.basis.z * 0.155 + boot.basis.x * 0.27
			_expect(_sample(toe).a > 0.9 and _sample(heel).a > 0.9, "Missing toe or heel")
			_expect(_sample(waist).a < 0.45, "Sole lost its arch")
		_expect(trail.walk(elder) == null, "Standing still repeated the stomp")
	var initial := elder._sides[0].foot.to_global(Pressure.FOOT)
	var before := _sample(initial)
	var landings := 0
	for tick in 120:
		elder.position += elder.basis.z * (5.65 / 60.0)
		elder.animate(1.0 / 60.0, 5.65, &"run", 0.0)
		var boot := trail.walk(elder)
		if boot:
			landings += 1
			var point := boot.to_global(Pressure.FOOT)
			_expect(point.y <= 0.04 and _sample(point).a > 0.85, "Footfall missed its own impression")
	_expect(landings in [6, 7], "Unexpected step count %d" % landings)
	_expect(before.a > 0.9 and _sample(initial).a >= before.a, "Walking erased an earlier step")
	trail.clear()
	_expect(trail.field.get_used_rect().size == Vector2i.ZERO, "Footprints survived a new match")
	for failure in errors:
		push_error(failure)
	print("Pressure failures ", errors.size(), ", landings ", landings)
	quit(int(not errors.is_empty()))

func _sample(point: Vector3) -> Color:
	return trail.field.get_pixelv(Vector2i(Pressure.CENTER + Vector2(point.x, point.z) * Pressure.PIXELS))

func _expect(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)
