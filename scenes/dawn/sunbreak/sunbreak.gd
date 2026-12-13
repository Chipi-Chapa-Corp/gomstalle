extends Node3D

const DURATION := 2.6
const SUN := Vector3(-1, 0.62, -1)
const RISE_SPEED := 6.1 / DURATION
const START_HEIGHT := -0.43
const HALF_GRAVITY := 6.0
const CHIP: Array[Vector3] = [
	Vector3(-0.74, 0.07, 0.19), Vector3(0.52, -0.44, 0.4), Vector3(0.68, 0.39, -0.26),
	Vector3(-0.16, -0.24, -0.63), Vector3(0.23, 1, 0.08), Vector3(-0.37, -0.82, -0.2)
]
const PETAL: Array[Vector3] = [
	Vector3(-1, 0.1, 0), Vector3(-0.08, 0.19, -0.37), Vector3(0.54, 0.26, -0.38),
	Vector3(1, 0.23, 0), Vector3(0.54, 0.41, 0.32), Vector3(-0.08, 0.16, 0.38), Vector3(0.1, -0.09, 0)
]

var _shaft: MeshInstance3D
var _rays := ShaderMaterial.new()
var _light: SpotLight3D
var _chips: MultiMeshInstance3D
var _petals: MultiMeshInstance3D
var _age := 0.0

func _ready() -> void:
	set_process(false)
	_rays.shader = preload("shaft.gdshader")

func dawn(feet: Vector3) -> void:
	_clear()
	_age = 0.0
	global_position = feet
	var volume := BoxMesh.new()
	volume.size = Vector3(9, 6, 32)
	volume.material = _rays
	_shaft = MeshInstance3D.new()
	_shaft.mesh = volume
	_shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shaft.basis = Basis.looking_at(-SUN)
	add_child(_shaft)
	_light = SpotLight3D.new()
	_light.position.z = 6.0
	_light.light_color = Color("ffae54")
	_light.spot_angle = 19.0
	_light.spot_range = 11.0
	_light.spot_attenuation = 0.72
	_shaft.add_child(_light)
	_chips = _scatter(CHIP, [0, 1, 4, 1, 2, 4, 2, 3, 4, 3, 0, 4, 1, 0, 5, 2, 1, 5, 3, 2, 5, 0, 3, 5], 48)
	_petals = _scatter(PETAL, [0, 1, 6, 1, 2, 6, 2, 3, 6, 3, 4, 6, 4, 5, 6, 5, 0, 6], 38)
	set_process(true)
	_process(0.0)

func _clear() -> void:
	for child in get_children():
		child.queue_free()

func _scatter(points: Array[Vector3], faces: PackedInt32Array, count: int) -> MultiMeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for index in faces:
		surface.set_color(Color(0.54, 0.05, 0.015).lerp(Color.WHITE, smoothstep(-1.0, 0.7, points[index].x)))
		surface.add_vertex(points[index])
	surface.generate_normals()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.set_material(material)
	var batch := MultiMesh.new()
	batch.mesh = surface.commit()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.instance_count = count
	var pieces := MultiMeshInstance3D.new()
	pieces.multimesh = batch
	pieces.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pieces)
	return pieces

func _process(delta: float) -> void:
	_age += delta
	if _age >= DURATION:
		_clear()
		set_process(false)
		return
	var phase := _age / DURATION
	var strength := smoothstep(0.0, 0.23, phase) * (1.0 - smoothstep(0.72, 1.0, phase))
	_shaft.position.y = START_HEIGHT + RISE_SPEED * _age
	_light.light_energy = 5.0 * strength
	_rays.set_shader_parameter(&"strength", strength)
	var fade := 1.0 - smoothstep(0.89, 1.0, phase)
	_fall(_chips.multimesh, fade)
	_lift(_petals.multimesh, fade)

func _fall(chips: MultiMesh, fade: float) -> void:
	var active := 0
	for index in chips.instance_count:
		var height := 0.38 + 3.93 * index / chips.instance_count
		var age := _age - (height - START_HEIGHT) / RISE_SPEED
		if age <= 0.0:
			break
		var travel := sqrt(height / HALF_GRAVITY)
		if age >= travel + 0.16:
			continue
		var angle := index * 2.4
		var size := (0.068 + 0.026 * sin(index * 5.38)) * fade
		size *= smoothstep(0.0, 0.07, age) * (1.0 - smoothstep(0.0, 0.16, age - travel))
		var origin := 0.87 + 0.42 * sin(height * 0.83)
		var distance := origin + minf(age, travel) * (1.38 + 0.55 * cos(index * 3.55))
		var drop := maxf(height - HALF_GRAVITY * age * age, 0.0)
		var point := Vector3(cos(angle) * distance, drop + size, sin(angle) * distance)
		var tumble := Basis.from_euler(Vector3(age * 8.3, angle, index + age * 5.4))
		chips.set_instance_transform(active, Transform3D(tumble * size, point))
		chips.set_instance_color(active, Color(3.1, 1.35, 0.39).lerp(Color(0.064, 0.079, 0.124), smoothstep(0.02, 0.22, age)))
		active += 1
	chips.visible_instance_count = active

func _lift(petals: MultiMesh, fade: float) -> void:
	var active := 0
	for index in petals.instance_count:
		var side := 1.0 if index % 2 == 0 else -1.0
		var gust := index * 2.4
		var age := _age - 0.19 - index * 0.034 - 0.11 * sin(gust)
		var flight := age / (1.71 + 0.31 * sin(index * 1.32))
		if flight <= 0.0 or flight >= 1.0:
			continue
		var bend := flight * 3.25 + 0.34 * sin(gust)
		var reach := 1.2 + sin(bend) * 1.02 + 0.37 * cos(gust)
		var height := flight * (4.38 + 0.72 * sin(gust)) + 0.15 * (sin(11.0 * flight + gust) - sin(gust))
		var point := Vector3(side * reach, 0.06 + height, -0.85 * cos(bend) + 0.58 * sin(gust))
		point += Vector3(1.09, 0.16, 0.72) * flight * flight
		var flutter := Basis.from_euler(Vector3(gust + 5.0 * age, bend * side, 0.65 + 0.76 * sin(gust + age * 7.6)))
		var size := (0.078 + 0.046 * cos(index * 4.12)) * smoothstep(0.0, 0.13, flight)
		size *= (1.0 - smoothstep(0.68, 1.0, flight)) * fade
		petals.set_instance_transform(active, Transform3D(flutter * size, point))
		petals.set_instance_color(active, Color(3.9, 1.35 + sin(gust), 0.18))
		active += 1
	petals.visible_instance_count = active
