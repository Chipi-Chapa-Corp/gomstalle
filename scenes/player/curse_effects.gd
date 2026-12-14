extends RefCounted

enum Kind { WARDEN, LORD, FROST, HARVEST, CROW, WITCH }

static func cast(caster: CharacterBody3D, kind: int, origin: Vector3, direction: Vector3, length: float) -> void:
	if kind == Kind.FROST or DisplayServer.get_name() == "headless":
		return
	var effect := Spell.new()
	effect.top_level = true
	caster.add_child(effect)
	effect.global_transform = Transform3D(Basis.looking_at(direction, Vector3.UP, true), origin)
	effect.begin(kind, length)
	GameState.state_changed.connect(effect.queue_free.unbind(1))

class Spell extends Node3D:
	var _start := GameState.simulation_msec
	var _paint := ShaderMaterial.new()
	var _ghost: ShaderMaterial
	var _light := OmniLight3D.new()
	var _path := PackedVector3Array()
	var _index := 0
	var _duration: float
	var _rush := 0.0
	var _release := 0.0

	func begin(kind: int, reach: float) -> void:
		process_physics_priority = 1
		match kind:
			Kind.WARDEN:
				_paint.shader = preload("res://scenes/player/curses/warden.gdshader")
				_batch(14, 32, 4)
				_batch(92, 1, 1)
				_light.light_color = Color("ff5623")
				_rush = 0.65
				_duration = 1.14
			Kind.LORD:
				_paint.shader = preload("res://scenes/player/curses/choir.gdshader")
				_batch(2, 64, 1)
				_batch(3, 144, 1)
				_batch(12, 4, 18)
				_light.light_color = Color("79ffdc")
				_release = 0.55
				_duration = 1.5
			Kind.HARVEST:
				_paint.shader = preload("res://scenes/player/curses/briars.gdshader")
				_batch(18, 8, 24)
				_batch(108, 6, 6)
				_batch(54, 4, 2)
				_light.light_color = Color("ff8c24")
				_release = 0.65
				_duration = 4.0
			Kind.CROW:
				_paint.shader = preload("res://scenes/player/curses/flock.gdshader")
				_batch(26, 2, 14)
				_batch(10, 48, 1)
				_batch(74, 2, 8)
				_light.light_color = Color("52ffc5")
				_rush = 0.45
				_duration = 1.53
			Kind.WITCH:
				_paint.shader = preload("res://scenes/player/curses/mirror.gdshader")
				_batch(13, 6, 5)
				_batch(25, 2, 2)
				_reflection()
				_light.light_color = Color("e78afb")
				_release = 0.7
				_duration = 5.19
		if _rush > 0.0:
			_path.resize(41)
			_paint.set_shader_parameter(&"path", _path)
		if kind == Kind.HARVEST or kind == Kind.WITCH:
			translate_object_local(Vector3.BACK * reach)
			_paint.set_shader_parameter(&"reach", reach)
		_light.position.y = 1.06
		_light.omni_range = 4.0
		_light.light_bake_mode = Light3D.BAKE_DISABLED
		_light.light_energy = 0.0
		add_child(_light)

	func _batch(count: int, columns: int, rows: int) -> void:
		var grid := PlaneMesh.new()
		grid.subdivide_width = columns - 1
		grid.subdivide_depth = rows - 1
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = true
		batch.mesh = grid
		batch.instance_count = count
		batch.custom_aabb = AABB(Vector3(-12, -2, -12), Vector3(24, 8, 24))
		for slot in count:
			var seed := _index + 1
			batch.set_instance_transform(slot, Transform3D.IDENTITY)
			batch.set_instance_custom_data(slot, Color(_index, fmod(seed * 0.618, 1.0), fmod(seed * 0.414, 1.0), fmod(seed * 0.732, 1.0)))
			_index += 1
		var layer := MultiMeshInstance3D.new()
		layer.multimesh = batch
		layer.material_override = _paint
		layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(layer)

	func _reflection() -> void:
		var double := preload("res://assets/models/Skeleton_Minion.glb").instantiate() as Node3D
		double.scale.z = -1.0
		add_child(double)
		var costume := CharacterLooks.dress_preview(double, true, Kind.WITCH)
		_ghost = ShaderMaterial.new()
		_ghost.shader = preload("res://scenes/player/curses/reflection.gdshader")
		costume.material_override = _ghost
		costume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var animation := double.get_node("AnimationPlayer") as AnimationPlayer
		animation.play(&"Idle")

	func _physics_process(_delta: float) -> void:
		var age := (GameState.simulation_msec - _start) * 0.001
		if age >= _duration:
			queue_free()
			return
		_paint.set_shader_parameter(&"age", age)
		if _ghost:
			_ghost.set_shader_parameter(&"age", age)
		if _rush > 0.0 and age < _rush + 0.017:
			var position_now := to_local((get_parent() as CharacterBody3D).global_position)
			_path[mini(40, roundi(age * 60.0))] = position_now
			_paint.set_shader_parameter(&"path", _path)
			_light.position = position_now + Vector3.UP * 1.26
		var flash := exp(-absf(age - _release) * 8.0)
		var decay := _rush if _rush > 0.0 else _duration - 0.35
		var pulse := 1.08 + 0.17 * sin(age * 17.0) + 2.45 * flash
		_light.light_energy = pulse * smoothstep(0.0, 0.092, age) * (1.0 - smoothstep(decay, decay + 0.25, age))
