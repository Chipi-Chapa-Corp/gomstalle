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
@onready var _stand := Node3D.new()

var participant: CharacterBody3D
var hand_target := Vector3.ZERO
var _reach := 0.0
var _distance := 0.0
var _circle_ink := ShaderMaterial.new()
var _gauge := ShaderMaterial.new()
var _pulse := 0.0
var _lift := 0.0
var _turn := 0.0
var _folio := 0
var _motion := 0.0
var _mist: GPUParticles3D
var _aura: ShaderMaterial
var _bubbles: MultiMesh
var _needle: Node3D
var _ladle: Node3D
var _knob: Node3D
var _stir := 0.0
var _stir_speed := 0.0
var _elixir := ShaderMaterial.new()
var _book: Node3D
var _page: Node3D
var _sigils: Array[Node3D] = []
var _leaves: Array[Node3D] = []
var _rings: Array[Node3D] = []
var _sun: Node3D
var _wheel: Node3D
var _axle: Node3D
var _locks := Vector3.ZERO
var _missed := false
var _trace := -1

func _ready() -> void:
	_circle_ink.shader = circle_shader
	_gauge.shader = meter_shader
	_gauge.set_shader_parameter("kind", kind)
	_gauge.render_priority = 4
	_prompt.modulate = CastleTheme.PAPER
	for ink in [_circle_ink, _gauge]:
		ink.set_shader_parameter("tint", COLORS[kind])
	$Circle.material_override = _circle_ink
	_meter.material_override = _gauge
	_glow.light_color = COLORS[kind]
	add_child(_model)
	add_child(_stand)
	global_rotation.y = 0.48
	_mist = _motes()
	_model.add_child(_mist)
	if kind != Kind.ORRERY:
		_setup_aura()
	match kind:
		Kind.CAULDRON:
			_model.reparent(_stand, false)
			_setup_pool()
		Kind.GRIMOIRE:
			_book = _model.get_node("Codex")
			_book.reparent(_stand, false)
			_page = _model.get_node("TurningLeaf")
			_page.reparent(_book, false)
			for index in RitualStation.PAGES + 1:
				var sigil: Node3D = _model.get_node("Sigil%d" % index)
				sigil.reparent(_book, false)
				sigil.visible = index == 0
				_sigils.append(sigil)
			_leaves.assign([_model.get_node("LeftLeaf"), _model.get_node("RightLeaf")])
		Kind.ORRERY:
			_wheel = _model.get_node("Handwheel")
			_axle = _model.get_node("Axle")
			_wheel.reparent(_stand, false)
			_axle.reparent(_stand, false)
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
		_trace = -1
		return
	_gauge.set_shader_parameter("primed", _station.current_amount > 0)
	if _station.current_amount == 0:
		_prompt.text = tr("E")
	else:
		_prompt.font_size = 74
		match kind:
			Kind.CAULDRON:
				_prompt.text = tr("Stir   1/2") if _station.step < 4 else tr("Reverse   2/2")
				_gauge.set_shader_parameter("arrow", RitualStation.STIR[_station.step])
			Kind.GRIMOIRE:
				var start: int = RitualStation.PAGE_STARTS[_station.page]
				var count: int = RitualStation.PAGE_STARTS[_station.page + 1] - start
				var glyphs := Vector4.ZERO
				for index in count:
					glyphs[index] = _station.runes[start + index]
				_prompt.text = tr("Page   %d/%d") % [_station.page + 1, RitualStation.PAGES]
				_gauge.set_shader_parameter("glyphs", glyphs)
				_gauge.set_shader_parameter("count", count)
				_gauge.set_shader_parameter("revealed", _station.step - start)
			Kind.ORRERY:
				_prompt.text = tr("Orbit   %d/%d") % [_station.step + 1, RitualStation.ORBITS]
				_gauge.set_shader_parameter("target", _station.target)
				_gauge.set_shader_parameter("window", _station.window)

func _place_prompt(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var origin := global_position + Vector3.UP * (2.91 if kind == Kind.CAULDRON else 3.36)
	if camera == null or camera.is_position_behind(origin):
		return
	var upward := camera.global_basis.y
	var right := camera.global_basis.x
	var center := camera.unproject_position(origin)
	var unit := camera.unproject_position(origin + right).x - center.x
	var primed := _station.current_amount > 0 and not _station.is_filled
	var width := 1.54 if primed else 0.45
	var height_above := (1.96 if kind == Kind.CAULDRON else 1.0) if primed else 0.38
	var bounds := Rect2(center - Vector2(width, height_above) * unit, Vector2(width * 2.0, height_above + 0.2) * unit)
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
	var needed := (center.y - bounds.position.y) / unit - height_above
	_lift = maxf(needed, move_toward(_lift, 0.0, 3.5 * delta))
	var ceiling := (center.y - get_viewport().get_visible_rect().size.y * 0.13) / unit - height_above
	_prompt.global_position = origin + upward * minf(_lift, ceiling)
	_meter.global_position = _prompt.global_position + upward * ((height_above + 0.16) * 0.5 if primed else 0.0)

func _working() -> bool:
	return is_instance_valid(participant) and participant.is_inside_tree() and participant.task_focus == _station

func _exit_tree() -> void:
	if _working():
		participant.task_focus = null

func trace_arrow(pointer: Vector2) -> int:
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_trace = -1
		return -1
	var camera := get_viewport().get_camera_3d()
	var center := camera.unproject_position(_meter.global_position)
	var unit := camera.unproject_position(_meter.global_position + camera.global_basis.x).x - center.x
	var offset := (pointer - center) / unit
	var sector := posmod(roundi(atan2(offset.x, -offset.y) / (PI * 0.5)), 4)
	var mark := Vector2.UP.rotated(sector * PI * 0.5) * 0.53
	if sector == _trace or offset.distance_squared_to(mark) > 0.36 ** 2:
		return -1
	_trace = sector
	return sector

func react(progress: float, missed: bool, caller: CharacterBody3D) -> void:
	if participant != caller:
		if _working():
			participant.task_focus = null
		participant = caller
		_reach = 0.0
	_pulse = 1.0
	_missed = missed
	var completed := _station.is_filled
	_gauge.set_shader_parameter("progress", progress)
	_gauge.set_shader_parameter("missed", missed)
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
	_model.scale.y = 0.86
	_needle = _model.get_node("Needle")
	_ladle = _model.get_node("Ladle")
	_knob = _model.get_node("Knob")
	_ladle.reparent(_stand, false)
	_knob.reparent(_stand, false)
	var pool: MeshInstance3D = _model.get_node("Elixir")
	_elixir.shader = preload("res://scenes/shrine/elixir.gdshader")
	pool.material_override = _elixir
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
	var working := _working()
	_reach = move_toward(_reach, 1.0 if working else 0.0, delta * (3.6 if working else 2.0))
	if working:
		var offset := to_local(participant.global_position) * Vector3(1, 0, 1)
		_distance = offset.length()
		_stand.rotation.y = rotate_toward(_stand.rotation.y, atan2(offset.x, offset.z), delta * 10.7)
	elif _reach == 0.0:
		_stand.rotation.y = rotate_toward(_stand.rotation.y, 0.0, delta * 1.7)
	_pulse = move_toward(_pulse, 0.0, delta * (0.95 if _station.is_filled else 1.7))
	if _meter.visible:
		_gauge.set_shader_parameter("pulse", _pulse)
		if kind == Kind.GRIMOIRE:
			_gauge.set_shader_parameter("recall", _station.recalling)
		_prompt.modulate = CastleTheme.PAPER.lerp(Color("ff754c") if _missed else COLORS[kind], _pulse)
	_motion += delta * (1.0 + _pulse * 2.4)
	_glow.light_energy = 0.73 + sin(_motion * 3.2) * 0.064 + _pulse * 0.53
	_circle_ink.set_shader_parameter("pulse", _pulse)
	if _aura:
		_aura.set_shader_parameter("pulse", _pulse)
	match kind:
		Kind.CAULDRON:
			_boil(delta)
		Kind.GRIMOIRE:
			_read(delta)
		Kind.ORRERY:
			_align(delta)

func _span(part: Node3D, anchor: Vector3, axis: Vector3) -> void:
	var frame := Basis(Quaternion(Vector3.UP, axis.normalized()))
	part.transform = Transform3D(frame.scaled_local(Vector3(1, axis.length(), 1)), anchor)

func _boil(delta: float) -> void:
	var grip := smoothstep(0.0, 1.0, _reach)
	var turns := mini(_station.step, RitualStation.STIR.size() - _station.step)
	var arc := turns * PI * 0.5
	var drift := _stir - arc
	var impulse := (_stir_speed + drift * 14.0) * delta
	var decay := exp(-14.0 * delta)
	_stir = arc + (drift + impulse) * decay
	_stir_speed = (_stir_speed - impulse * 14.0) * decay
	var sweep := Vector3(-cos(_stir), 0.0, -sin(_stir))
	var basin := Vector3(0, 1.21 * _model.scale.y, 0.22)
	var dip := basin + sweep * 0.292
	var center := Vector3(0.23, 1.39, _distance - 0.56)
	var palm := center + Vector3(sweep.x * 0.214, sweep.z * 0.038, sweep.z * 0.159)
	var hold := Vector3(0.47, 1.52, 0.76).lerp(palm, grip)
	var length := center.distance_to(basin)
	var shaft := (hold - dip).normalized() * lerpf(1.0, length * 1.14, grip)
	var end := hold + shaft * 0.123
	_span(_ladle, end, shaft)
	_knob.transform = Transform3D(_ladle.basis.orthonormalized(), end)
	hand_target = _ladle.to_global(Vector3.DOWN * 0.123)
	_elixir.set_shader_parameter("stir", _stir)
	_elixir.set_shader_parameter("dip", Vector2(sweep.x, sweep.z) * 0.49)
	_aura.set_shader_parameter("whirl", sweep.x * grip)
	_needle.rotation.z = 0.36 + sin(3.1 * _motion) * 0.26 - _pulse * 1.3
	for index in _bubbles.instance_count:
		var phase := fposmod(_motion * (0.74 + 0.21 * (index % 4)) + index * 0.267, 1.0)
		var angle := index * 2.4 + _motion * 0.42 + _stir * 0.67
		var radius := 0.46 * sqrt((index + 0.5) / _bubbles.instance_count)
		var bubble := Vector3(cos(angle) * radius, -0.024 + 0.12 * pow(phase, 4), sin(angle) * radius)
		var size := (0.047 + 0.016 * (index % 4)) * sin(phase * PI)
		_bubbles.set_instance_transform(index, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), bubble))

func _read(delta: float) -> void:
	var grip := smoothstep(0.0, 1.0, _reach)
	var close := 1.0 - smoothstep(1.25, 1.72, _distance)
	var reading := Vector3(0, 1.585 + close * 0.14, _distance - 1.108 + close * 0.08)
	_book.position = Vector3(0, 1.79 + sin(_motion * 1.84) * 0.047, 0).lerp(reading, grip)
	_book.rotation.x = lerpf(0.37 + sin(_motion) * 0.025, 0.46, grip)
	if _station.page > _folio and (_reach == 1.0 or _turn > 0.0 or not _working()):
		if _turn == 0.0:
			_sigils[_folio].reparent(_page, false)
			_sigils[_folio + 1].show()
		_turn += delta * 2.22
		if _turn >= 1.0:
			_sigils[_folio].hide()
			_folio += 1
			_turn = 0.0
	_page.visible = _turn > 0.0
	var flip := smoothstep(0.0, 1.0, _turn)
	_page.rotation = Vector3(-0.43 * sin(PI * flip) ** 2, 0, PI * flip)
	_page.position.y = 0.016 + 0.25 * smoothstep(0.1, 1.0, _turn)
	var corner := Vector3(0.47, 0.129, 0.46)
	var release := smoothstep(0.11, 0.36, _turn)
	var return_to_margin := smoothstep(0.49, 1.0, _turn)
	var follow := Vector3(0.22, 0.012, 0.647).lerp(corner, return_to_margin)
	follow.z += 0.074 * sin(PI * return_to_margin)
	hand_target = _page.to_global(corner).lerp(_book.to_global(follow), release)
	for index in _leaves.size():
		var side := 2 * index - 1
		var drift := _motion * 1.48 + index * 2.43
		_leaves[index].position = Vector3(side * (0.73 + 0.12 * cos(drift)), 2.3 + 0.115 * sin(drift), -0.46)
		_leaves[index].rotation = Vector3(0.64 + 0.21 * cos(drift), 0.47 * sin(drift), side * 0.34)

func _align(delta: float) -> void:
	var grip := smoothstep(0.0, 1.0, _reach)
	for ring in RitualStation.ORBITS:
		_locks[ring] = move_toward(_locks[ring], 1.0 if ring < _station.step else 0.0, delta * 2.3)
	var aligned := smoothstep(0.0, 1.0, _locks.z)
	var cursor := _station.alignment()
	var angle := (cursor - 0.5) * 4.6 if _station.current_amount > 0 else -2.3
	_wheel.position = Vector3(0.19, 1.16, lerpf(0.77, _distance - 0.674, grip))
	var turn := lerpf(angle, 0.0, aligned)
	_wheel.basis = Basis(Vector3.BACK, turn) * Basis(Vector3.RIGHT, PI / 2.0)
	var bearing := Vector3(0.19, 0.81, 0.431)
	_span(_axle, bearing, _wheel.position - bearing)
	hand_target = _wheel.to_global(Vector3(0.273, 0.173, 0))
	var drive := turn * grip
	_sun.basis = Basis(Vector3.RIGHT, 0.98 * aligned) * Basis(Vector3.UP, -_motion * 0.85)
	_sun.scale = Vector3.ONE * (1.0 + 0.05 * sin(_motion * 2.1) + _pulse * 0.21 + 0.42 * sin(PI * aligned))
	_rings[0].rotation.x = lerpf(1.31 + 0.42 * sin(_motion * 0.75) + drive * 0.45, 0.98, _locks.x)
	_rings[1].basis = Basis.from_euler(Vector3(lerpf(-0.49, 0.98, _locks.y), _motion * 0.64 + drive, -0.68 * (1.0 - _locks.y)), EULER_ORDER_XZY)
	_rings[2].basis = Basis.from_euler(Vector3(lerpf(0.79, 0.98, aligned), -_motion - drive, 0.38 * (1.0 - aligned)), EULER_ORDER_XZY)
	if _meter.visible:
		_gauge.set_shader_parameter("cursor", cursor)
