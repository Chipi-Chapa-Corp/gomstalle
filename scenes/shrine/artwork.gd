extends Node3D
class_name RitualArtwork

enum Kind { CAULDRON, GRIMOIRE, ORRERY }

const MODELS: Array[PackedScene] = [
	preload("res://assets/castle/rituals/cauldron.glb"),
	preload("res://assets/castle/rituals/grimoire.glb"),
	preload("res://assets/castle/rituals/orrery.glb"),
]
const COLORS: Array[Color] = [Color("76fa72"), Color("62f5fb"), Color("ffc362")]
const SUN_HEIGHT := 1.708

@export var kind := Kind.CAULDRON
@export var circle_shader: Shader
@export var meter_shader: Shader

@onready var _station: RitualStation = $Receiver
@onready var _glow: OmniLight3D = $Glow
@onready var _prompt: Label3D = $Prompt
@onready var _meter: MeshInstance3D = $Meter
@onready var _model: Node3D = MODELS[kind].instantiate()

var _circle_ink := ShaderMaterial.new()
var _gauge := ShaderMaterial.new()
var _pulse := 0.0
var _lift := 0.0
var _turn := 1.0
var _motion := 0.0
var _mist: GPUParticles3D
var _aura: ShaderMaterial
var _bubbles: MultiMesh
var _needle: Node3D
var _book: Node3D
var _page: Node3D
var _leaves: Array[Node3D] = []
var _rings: Array[Node3D] = []
var _sun: Node3D

func _ready() -> void:
	_circle_ink.shader = circle_shader
	_gauge.shader = meter_shader
	_gauge.render_priority = 4
	_prompt.modulate = CastleTheme.PAPER
	for ink in [_circle_ink, _gauge]:
		ink.set_shader_parameter("tint", COLORS[kind])
	$Circle.material_override = _circle_ink
	_meter.material_override = _gauge
	_glow.light_color = COLORS[kind]
	add_child(_model)
	global_rotation.y = 0.48
	_mist = _motes()
	_model.add_child(_mist)
	if kind != Kind.ORRERY:
		_setup_aura()
	match kind:
		Kind.CAULDRON:
			_setup_pool()
		Kind.GRIMOIRE:
			_book = _model.get_node("Codex")
			_page = _model.get_node("TurningLeaf")
			_page.reparent(_book, false)
			_leaves.assign([_model.get_node("LeftLeaf"), _model.get_node("RightLeaf")])
		Kind.ORRERY:
			_sun = _model.get_node("Sun")
			_sun.position.y = SUN_HEIGHT
			for index in 3:
				var orbit: Node3D = _model.get_node("Orbit%d" % index)
				orbit.position.y = SUN_HEIGHT
				_rings.append(orbit)

func highlight(enabled: bool) -> void:
	if _station.is_filled:
		return
	_circle_ink.set_shader_parameter("focus", enabled)
	_prompt.visible = enabled
	_meter.visible = enabled
	if not enabled:
		_lift = 0.0
		return
	_gauge.set_shader_parameter("primed", _station.current_amount > 0)
	if _station.current_amount == 0:
		_prompt.text = tr("E")
	elif kind == Kind.GRIMOIRE:
		_prompt.text = tr("Tap F")
	elif kind == Kind.CAULDRON:
		_prompt.text = tr("Hold F")
	else:
		_prompt.text = tr("F in gold")

func _place_prompt(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var origin := global_position + Vector3.UP * 3.36
	if camera == null or camera.is_position_behind(origin):
		return
	var upward := camera.global_basis.y
	var right := camera.global_basis.x
	var center := camera.unproject_position(origin)
	var unit := camera.unproject_position(origin + right).x - center.x
	var width := 0.98 if _station.current_amount > 0 else 0.29
	var bounds := Rect2(center - Vector2(width, 0.4) * unit, Vector2(width * 2.0, 0.65) * unit)
	var obstacles: Array[Rect2] = []
	for actor: CharacterBody3D in get_tree().get_nodes_in_group("players"):
		var label: Label3D = actor.label
		if not actor.is_visible_in_tree() or camera.is_position_behind(label.global_position):
			continue
		var span := 0.51
		var height := -0.22
		if label.visible:
			span = maxf(span, label.get_aabb().size.x * 0.5)
			height = (label.offset.y + label.font_size * 0.58) * label.pixel_size
		var top := camera.unproject_position(label.global_position - right * span + upward * height)
		var bottom := camera.unproject_position(label.global_position + right * span - upward * 0.82)
		obstacles.append(Rect2(top, bottom - top).grow(unit * 0.045))
	obstacles.sort_custom(func(first: Rect2, second: Rect2) -> bool: return first.position.y > second.position.y)
	for obstacle in obstacles:
		if bounds.intersects(obstacle):
			bounds.position.y = obstacle.position.y - bounds.size.y
	var needed := (center.y - bounds.position.y) / unit - 0.4
	_lift = maxf(needed, move_toward(_lift, 0.0, 3.5 * delta))
	_prompt.global_position = origin + upward * _lift
	_meter.global_position = _prompt.global_position + upward * (0.224 if _station.current_amount > 0 else 0.0)

func react(progress: float, skill: bool) -> void:
	_pulse = 1.0
	if kind == Kind.GRIMOIRE:
		_turn = 0.0
	var completed := _station.is_filled
	_gauge.set_shader_parameter("progress", progress)
	_gauge.set_shader_parameter("timing", kind == Kind.ORRERY)
	_gauge.set_shader_parameter("missed", skill and kind == Kind.ORRERY and not completed)
	_circle_ink.set_shader_parameter("progress", 1.0 if completed else 0.5 + progress * 0.5)
	_mist.amount_ratio = 1.0 if completed else 0.66
	if not completed:
		highlight(_prompt.visible)
		return
	_meter.hide()
	_circle_ink.set_shader_parameter("focus", false)
	if _prompt.visible:
		_prompt.text = [tr("Brewed"), tr("Decoded"), tr("Aligned")][kind]
		_prompt.modulate = COLORS[kind]
		var finish := create_tween()
		finish.tween_property(_prompt, "modulate:a", 0.0, 0.32).set_delay(0.85)
		finish.tween_callback(_prompt.hide)

func _motes() -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.position.y = 1.39
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.amount = 42
	particles.amount_ratio = 0.31
	particles.lifetime = 1.85
	particles.preprocess = 1.85
	var motion := ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	motion.emission_sphere_radius = 0.49
	motion.direction = Vector3.UP
	motion.spread = 27.0
	motion.gravity = Vector3(0, 0.23, 0)
	motion.initial_velocity_min = 0.21
	motion.initial_velocity_max = 0.79
	motion.scale_min = 0.35
	motion.scale_max = 1.2
	var size := CurveTexture.new()
	size.curve = Curve.new()
	size.curve.add_point(Vector2.ZERO)
	size.curve.add_point(Vector2(0.23, 1))
	size.curve.add_point(Vector2(1, 0))
	motion.scale_curve = size
	particles.process_material = motion
	var spark := SphereMesh.new()
	spark.radial_segments = 5
	spark.rings = 2
	spark.radius = 0.025
	spark.height = 0.076
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = COLORS[kind] * 2.0
	spark.material = light
	particles.draw_pass_1 = spark
	return particles

func _setup_aura() -> void:
	var steam := kind == Kind.CAULDRON
	_aura = ShaderMaterial.new()
	_aura.shader = preload("res://scenes/shrine/aura.gdshader")
	_aura.set_shader_parameter("tint", COLORS[kind])
	_aura.set_shader_parameter("steam", steam)
	var veil := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.38, 1.38) if steam else Vector2(1.8, 0.98)
	veil.position = Vector3(0, 1.85, 0.23) if steam else Vector3(0, 2.35, 0)
	veil.mesh = quad
	veil.material_override = _aura
	veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_model.add_child(veil)

func _setup_pool() -> void:
	_needle = _model.get_node("Needle")
	var pool: MeshInstance3D = _model.get_node("Elixir")
	var brew := ShaderMaterial.new()
	brew.shader = preload("res://scenes/shrine/elixir.gdshader")
	pool.material_override = brew
	var foam := SphereMesh.new()
	foam.radial_segments = 12
	foam.rings = 6
	foam.radius = 1.0
	foam.height = 2.0
	var film := StandardMaterial3D.new()
	film.albedo_color = Color("27cd54")
	film.emission_enabled = true
	film.emission = Color("2ad155")
	film.roughness = 0.14
	foam.material = film
	_bubbles = MultiMesh.new()
	_bubbles.transform_format = MultiMesh.TRANSFORM_3D
	_bubbles.mesh = foam
	_bubbles.instance_count = 15
	var bubbles := MultiMeshInstance3D.new()
	bubbles.multimesh = _bubbles
	bubbles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.add_child(bubbles)

func _process(delta: float) -> void:
	if _prompt.visible:
		_place_prompt(delta)
	_pulse = move_toward(_pulse, 0.0, delta * (0.95 if _station.is_filled else 1.7))
	_motion += delta * (1.0 + _pulse * 2.4)
	_glow.light_energy = 0.73 + sin(_motion * 3.2) * 0.064 + _pulse * 0.53
	_circle_ink.set_shader_parameter("pulse", _pulse)
	if _aura:
		_aura.set_shader_parameter("pulse", _pulse)
	match kind:
		Kind.CAULDRON:
			_boil()
		Kind.GRIMOIRE:
			_read(delta)
		Kind.ORRERY:
			_align()

func _boil() -> void:
	_needle.rotation.z = 0.36 + sin(3.1 * _motion) * 0.26 - _pulse * 1.3
	for index in _bubbles.instance_count:
		var phase := fposmod(_motion * (0.74 + 0.21 * (index % 4)) + index * 0.267, 1.0)
		var angle := index * 2.4 + _motion * 0.42
		var radius := 0.46 * sqrt((index + 0.5) / _bubbles.instance_count)
		var center := Vector3(cos(angle) * radius, -0.024 + 0.12 * pow(phase, 4), sin(angle) * radius)
		var size := (0.047 + 0.016 * (index % 4)) * sin(phase * PI)
		_bubbles.set_instance_transform(index, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), center))

func _read(delta: float) -> void:
	_book.position.y = 1.79 + sin(_motion * 1.84) * 0.047 + _pulse * 0.084
	_book.rotation.x = 0.37 + sin(_motion) * 0.025
	_turn = minf(1.0, _turn + delta * 2.65)
	_page.visible = _turn < 1.0
	_page.rotation.z = PI * smoothstep(0.0, 1.0, _turn)
	_page.position.y = 0.079 * _turn + 0.015
	for index in _leaves.size():
		var side := 2 * index - 1
		var drift := _motion * 1.48 + index * 2.43
		_leaves[index].position = Vector3(side * (0.73 + 0.12 * cos(drift)), 2.3 + 0.115 * sin(drift), -0.46)
		_leaves[index].rotation = Vector3(0.64 + 0.21 * cos(drift), 0.47 * sin(drift), side * 0.34)

func _align() -> void:
	_sun.rotation.y = -_motion * 0.85
	_sun.scale = Vector3.ONE * (1.0 + 0.05 * sin(_motion * 2.1) + _pulse * 0.21)
	_rings[0].rotation.x = 1.31 + 0.42 * sin(_motion * 0.75)
	_rings[1].rotation = Vector3(-0.49, _motion * 0.64, -0.68)
	_rings[2].rotation = Vector3(0.79, -_motion, 0.38)
	if _meter.visible:
		_gauge.set_shader_parameter("cursor", _station.alignment())
		_gauge.set_shader_parameter("pulse", _pulse)
