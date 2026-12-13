extends Node3D

const Shape := preload("../forest/forest.gd").Shape
const RADIUS := Vector2(3.6, 2.1)
const SURFACE := 0.079
const MIRROR_SIZE := Vector2(8.4, 4.9)
const WATER_LAYER := 20
const WAKES := 8

var _water := ShaderMaterial.new()
var _mirror := SubViewport.new()
var _camera := Camera3D.new()
var _spray := GPUParticles3D.new()
var _wakes := PackedVector3Array()
var _next := 0
var _clock := 0.0

func setup() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.076
	noise.fractal_octaves = 4
	var grain := noise.get_seamless_image(256, 256)
	grain.generate_mipmaps()
	var texture := ImageTexture.create_from_image(grain)
	_mirror.size = Vector2i(768, 448)
	_mirror.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_mirror.positional_shadow_atlas_size = 0
	add_child(_mirror)
	_mirror.add_child(_camera)
	_camera.rotation.x = PI * 0.5
	_camera.set_cull_mask_value(WATER_LAYER, false)
	_water.shader = preload("pool.gdshader")
	_water.set_shader_parameter(&"reflection", _mirror.get_texture())
	_water.set_shader_parameter(&"grain", texture)
	_water.set_shader_parameter(&"span", MIRROR_SIZE)
	_wakes.resize(WAKES)
	_wakes.fill(Vector3(0, 0, -2))
	_water.set_shader_parameter(&"wakes", _wakes)
	var pond := MeshInstance3D.new()
	pond.mesh = _basin()
	pond.material_override = _water
	pond.layers = 1 << (WATER_LAYER - 1)
	pond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pond)
	var leaves := ShaderMaterial.new()
	leaves.shader = preload("leaves.gdshader")
	leaves.set_shader_parameter(&"grain", texture)
	var bank := MeshInstance3D.new()
	bank.material_override = leaves
	bank.mesh = preload("bank.gd").new().build(SURFACE)
	add_child(bank)
	_droplets()

func _droplets() -> void:
	var bead := SphereMesh.new()
	bead.radial_segments = 8
	bead.rings = 4
	bead.radius = 0.009
	bead.height = 0.021
	var silver := StandardMaterial3D.new()
	silver.albedo_color = Color("99d2ee")
	silver.roughness = 0.11
	silver.emission_enabled = true
	silver.emission = Color("6486a0")
	bead.material = silver
	var motion := ParticleProcessMaterial.new()
	motion.scale_min = 0.43
	motion.scale_max = 1.15
	_spray.emitting = false
	_spray.amount = 72
	_spray.local_coords = true
	_spray.visibility_aabb = AABB(Vector3(-4, 0, -2.5), Vector3(8, 0.5, 5))
	_spray.lifetime = 0.48
	_spray.draw_pass_1 = bead
	_spray.process_material = motion
	_spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_spray)

func splash(at: Vector3) -> void:
	var position_local := to_local(at)
	var foot := Vector2(position_local.x, position_local.z)
	var relative := foot / RADIUS
	var radius := relative.length() / _shore(relative.angle())
	if radius > 1.0:
		return
	_wakes[_next] = Vector3(foot.x, foot.y, _clock)
	_next = (_next + 1) % WAKES
	_water.set_shader_parameter(&"wakes", _wakes)
	var center := Vector3(foot.x, _height(radius), foot.y)
	for bead in 11:
		var angle := bead * 2.4 + _next
		var direction := Vector3(cos(angle), 0.0, sin(angle))
		var offset := center + direction * 0.077
		var velocity := direction * (0.63 + 0.27 * sin(angle * 3.2)) + Vector3.UP * (1.35 + 0.84 * cos(angle * 1.8))
		_spray.emit_particle(Transform3D(Basis.IDENTITY, offset), velocity, Color.WHITE, Color.BLACK,
			GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY)

func _process(delta: float) -> void:
	_clock += delta
	_water.set_shader_parameter(&"clock", _clock)
	var eye := to_local(get_viewport().get_camera_3d().global_position)
	var clarity := 1.0 - smoothstep(8.0, 13.0, eye.length())
	_water.set_shader_parameter(&"clarity", clarity)
	_mirror.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if clarity > 0 else SubViewport.UPDATE_DISABLED
	if clarity <= 0.0:
		return
	var height := maxf(eye.y - SURFACE, 0.04)
	_camera.global_position = to_global(Vector3(eye.x, SURFACE - height, eye.z))
	_camera.set_frustum(MIRROR_SIZE.y, -Vector2(eye.x, eye.z), height + 0.002, height + 36.0)

func _shore(angle: float) -> float:
	var bend := 0.043 * sin(5 * angle) + 0.054 * cos(3 * angle) + 0.026 * sin(11 * angle)
	var edge := 0.011 * cos(17 * angle + 1.6) + 0.006 * sin(41 * angle + 0.4)
	return 0.986 + bend * pow(sin(2 * angle), 2) + edge

func _height(radius: float) -> float:
	return SURFACE * (1.0 - smoothstep(0.86, 1.015, radius)) - maxf(0.0, radius - 1.0)

func _basin() -> ArrayMesh:
	var pool := Shape.new()
	var sides := 224
	for radius: float in [1.01, 0.965, 0.9, 0.83, 0.6]:
		var height := _height(radius)
		for side in sides:
			var angle := TAU * side / sides
			var point := RADIUS * Vector2.from_angle(angle) * radius * _shore(angle)
			pool.point(Vector3(point.x, height, point.y), Vector3.UP, Color(radius, 0, 0))
		if pool.points.size() > sides:
			pool.strip(pool.points.size() - 2 * sides, sides, true)
	pool.crown(Vector3.UP * SURFACE, Vector3.UP, Color.BLACK, 1.0, sides)
	return pool.mesh()
