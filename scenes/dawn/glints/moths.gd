extends MultiMeshInstance3D

const Map := preload("../clearing.gd")
const Night := preload("../night.gd")
const Audio := preload("../sound/sound.gd")
const Joinery := preload("../village/joinery.gd")

var _wings := ShaderMaterial.new()
var _patch := -1
var _flight := 0.0

func _ready() -> void:
	hide()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wings.shader = preload("moths.gdshader")
	material_override = _wings
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _moth()
	multimesh.instance_count = 15
	multimesh.custom_aabb = AABB(Vector3(-3.5, 0, -3.5), Vector3(7, 4, 7))
	for index in multimesh.instance_count:
		multimesh.set_instance_transform(index, Transform3D.IDENTITY)

func brush(night: Night, slot: int, delta: float, audio: Audio) -> void:
	var actor := night.actors[slot]
	var patch := Map.thicket_at(actor.pos)
	if delta == 0.0 or night.outcome:
		hide()
	elif not visible and patch >= 0 and patch != _patch and night.thicket_intact(patch) and not actor.captive and actor.action != &"jump":
		position = Map.point(Map.THICKETS[patch])
		rotation.y = atan2(-actor.face.x, -actor.face.y)
		_flight = 0.0
		show()
		audio.play(&"rustle")
	_patch = patch
	if visible:
		_flight += delta
		_wings.set_shader_parameter(&"flight", _flight)
		visible = _flight < 3.5

func _moth() -> ArrayMesh:
	var moth := Joinery.new()
	for side: int in [-1, 1]:
		for upper in [true, false]:
			for row in 13:
				var reach := row / 12.0
				var span := pow(maxf(0.0, sin(PI * pow(reach, 1.21))), 0.67)
				for column in 4:
					var across := column / 1.5 - 1.0
					var edge := span * across
					var width := reach * (0.105 if upper else 0.059) - edge * 0.009
					var height := reach * (0.055 if upper else -0.056) + edge * (0.036 if upper else 0.024)
					var point := Vector3(side * width, height, span * (0.012 - 0.008 * across * across))
					moth.vertex(point, Vector3.BACK, Color(1, 1, 1, 1.0 if upper else 0.66), Vector2(reach, across))
				if row:
					moth.strip(3)
		moth.rod(Vector3.UP * 0.018, Vector3(side * 0.022, 0.052, 0.01), 0.0016, Color.WHITE, 0.42, 4)
	moth.oval(Vector3.ZERO, Vector3(0.008, 0.035, 0.01), Color.WHITE, Basis.IDENTITY, 6)
	for row in 2:
		for column in 2:
			var corner := Vector2(column * 2 - 1, row * 2 - 1)
			moth.vertex(Vector3(corner.x, corner.y, 0.0) * 0.24, Vector3.BACK, Color(1, 1, 1, 0.33), corner)
	moth.strip(1)
	return moth.bake()
