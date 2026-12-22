extends Node3D

const Workshop := preload("res://scenes/map/sun_door/workshop.gd")
const SIDES := 8
const SILL := 1.72
const EAVE := 4.05
const CROWN := 5.7
const STONE := Color("8d7f78")
const MOSSY := Color("77785a")
const COPPER := Color("b9703f")
const GOLD := Color("e6ab52")
const IRON := Color("43323b")

var _glass := ShaderMaterial.new()
var _light := OmniLight3D.new()
var _bowl := OmniLight3D.new()
var _fill := -1.0
var _age := 0.0

func setup() -> void:
	var carve := Workshop.new()
	_dais(carve)
	_cage(carve)
	_crown(carve)
	carve.finish(self, "Sunlamp")
	_pane()
	_light.position.y = 2.95
	_light.light_color = Color("ffb257")
	_light.light_size = 0.45
	_light.omni_range = 26.0
	_light.omni_attenuation = 1.05
	_light.shadow_enabled = true
	_light.shadow_blur = 1.6
	_light.shadow_bias = 0.06
	_light.light_volumetric_fog_energy = 1.0
	add_child(_light)
	_bowl.position.y = 1.15
	_bowl.light_color = Color("ff9d4a")
	_bowl.omni_range = 4.6
	_bowl.omni_attenuation = 1.3
	_bowl.light_volumetric_fog_energy = 0.4
	add_child(_bowl)
	kindle(0.0)

func kindle(fill: float) -> void:
	if is_equal_approx(fill, _fill):
		return
	_fill = fill
	_glass.set_shader_parameter(&"fill", fill)
	_light.light_volumetric_fog_energy = lerpf(0.6, 2.4, fill)
	fade(0.0)

func fade(daylight: float) -> void:
	_light.light_energy = lerpf(1.6, 11.0, _fill * _fill) * (1.0 - 0.85 * daylight)
	_bowl.light_energy = lerpf(1.1, 4.5, _fill) * (1.0 - daylight)
	_glass.set_shader_parameter(&"daylight", daylight)

func _spin(angle: float) -> Basis:
	return Basis(Vector3.UP, angle)

func _dais(carve: Workshop) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 77
	for tier in 3:
		var radius := 1.55 - tier * 0.33
		var count := 16 - tier * 3
		for block in count:
			var pose := _spin(TAU * (block + 0.5 * (tier % 2)) / count)
			var width := TAU * radius / count
			var tint := STONE.lerp(MOSSY, random.randf_range(0.0, 0.6)).darkened(random.randf_range(0.0, 0.22))
			carve.board(pose * Vector3(0, 0.12 + tier * 0.21, radius - 0.24), Vector3(width * 0.985, 0.215 + random.randf_range(-0.01, 0.012), 0.5), tint, 0.035, pose, Workshop.MATTE)
		carve.spindle(Vector3(0, 0.12 + tier * 0.21, 0), radius - 0.3, 0.2, STONE.darkened(0.3), Basis.IDENTITY, Workshop.MATTE, 20)
	carve.lathe(Vector3(0, 0.62, 0), [Vector3(0.66, 0, 0), Vector3(0.62, 0.08, 0), Vector3(0.34, 0.2, 0), Vector3(0.27, 0.42, 0), Vector3(0.33, 0.6, 0), Vector3(0.66, 0.86, 0), Vector3(1.02, 1.0, 0), Vector3(1.08, 1.05, 0), Vector3(1.02, 1.12, 0), Vector3(0.0, 1.12, 0)] as Array[Vector3], COPPER, Basis.IDENTITY, Workshop.BRASS, 32)
	for petal in 12:
		var pose := _spin(TAU * petal / 12.0)
		carve.oval(pose * Vector3(0, 1.36, 0.6), Vector3(0.12, 0.27, 0.05), GOLD, pose * Basis(Vector3.RIGHT, 0.86), Workshop.BRASS, 10)
	for height: float in [0.9, 1.2, 1.67]:
		carve.ring(Vector3(0, height, 0), 0.31 if height < 1.0 else 0.37 if height < 1.5 else 1.06, 0.03, GOLD, Basis.IDENTITY, Workshop.BRASS, 32)

func _cage(carve: Workshop) -> void:
	for bar in SIDES:
		var pose := _spin(TAU * bar / SIDES)
		var path := PackedVector3Array()
		for step in 13:
			var share := step / 12.0
			path.append(pose * Vector3(0, lerpf(SILL, EAVE, share), _girth(share) + 0.045))
		carve.cord(path, 0.042, IRON, Workshop.BRASS, 8)
		var trim := PackedVector3Array()
		for point in path:
			trim.append(point + pose.z * 0.036)
		carve.cord(trim, 0.014, GOLD, Workshop.BRASS, 6)
		for level: float in [0.02, 0.5, 0.98]:
			carve.oval(pose * Vector3(0, lerpf(SILL, EAVE, level), _girth(level) + 0.09), Vector3(0.062, 0.062, 0.05), GOLD, pose, Workshop.BRASS, 10)
		var next := _spin(TAU * (bar + 1) / SIDES)
		var middle := _spin(TAU * (bar + 0.5) / SIDES)
		for level: float in [0.24, 0.76]:
			var arch := PackedVector3Array()
			for step in 9:
				var share := step / 8.0
				var lift := sin(PI * share) * (0.2 if level > 0.5 else -0.2)
				var height := level + lift * 0.5
				arch.append((pose * Vector3(0, 0, _girth(height) + 0.03)).slerp(next * Vector3(0, 0, _girth(height) + 0.03), share) + Vector3.UP * lerpf(SILL, EAVE, height))
			carve.cord(arch, 0.02, COPPER, Workshop.BRASS, 6)
		carve.oval(middle * Vector3(0, lerpf(SILL, EAVE, 0.5), _girth(0.5) + 0.0), Vector3(0.05, 0.09, 0.025), GOLD, middle, Workshop.BRASS, 8)
	for level: float in [0.0, 1.0]:
		carve.ring(Vector3(0, lerpf(SILL, EAVE, level), 0), _girth(level) + 0.05, 0.055, COPPER, Basis.IDENTITY, Workshop.BRASS, 40)

static func _girth(share: float) -> float:
	return 0.82 + 0.34 * sin(PI * (0.12 + 0.76 * share))

func _crown(carve: Workshop) -> void:
	carve.lathe(Vector3(0, EAVE, 0), [Vector3(1.0, 0.02, 0), Vector3(1.36, 0.0, 0), Vector3(1.38, 0.06, 0), Vector3(1.06, 0.2, 0), Vector3(0.7, 0.5, 0), Vector3(0.46, 0.92, 0), Vector3(0.4, 1.02, 0), Vector3(0.44, 1.07, 0), Vector3(0.36, 1.14, 0), Vector3(0.16, 1.32, 0), Vector3(0.05, 1.62, 0), Vector3(0, 1.65, 0)] as Array[Vector3], COPPER.darkened(0.12), Basis.IDENTITY, Workshop.BRASS, 32)
	for rib in 16:
		var pose := _spin(TAU * rib / 16.0)
		var path := PackedVector3Array()
		for mark: Vector2 in [Vector2(1.38, 0.06), Vector2(1.07, 0.215), Vector2(0.71, 0.515), Vector2(0.47, 0.93)]:
			path.append(pose * Vector3(0, EAVE + mark.y, mark.x))
		carve.cord(path, 0.018, GOLD, Workshop.BRASS, 6)
		carve.oval(pose * Vector3(0, EAVE - 0.05, 1.33), Vector3(0.035, 0.07, 0.035), GOLD, Basis.IDENTITY, Workshop.BRASS, 8)
	carve.ring(Vector3(0, EAVE + 0.03, 0), 1.37, 0.035, GOLD, Basis.IDENTITY, Workshop.BRASS, 48)
	for ray in 12:
		var turn := TAU * ray / 12.0
		var outward := Vector3(cos(turn), sin(turn), 0)
		var center := Vector3(0, CROWN + 0.22, 0)
		carve.rod(center + outward * 0.18, center + outward * (0.44 if ray % 2 == 0 else 0.33), 0.018, GOLD, Workshop.BRASS, 6)
	carve.oval(Vector3(0, CROWN + 0.22, 0), Vector3(0.17, 0.17, 0.07), GOLD, Basis.IDENTITY, Workshop.BRASS, 16)

func _pane() -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var charts := PackedVector2Array()
	var indices := PackedInt32Array()
	const RINGS := 12
	const SPOKES := 48
	for row in RINGS + 1:
		var share := row / float(RINGS)
		for column in SPOKES + 1:
			var outward := Vector3.BACK.rotated(Vector3.UP, TAU * column / SPOKES)
			points.append(outward * _girth(share) + Vector3.UP * lerpf(SILL, EAVE, share))
			normals.append(outward)
			charts.append(Vector2(column / float(SPOKES), share))
			if row > 0 and column > 0:
				var last := points.size() - 1
				var below := last - SPOKES - 1
				indices.append_array(PackedInt32Array([below - 1, last - 1, below, below, last - 1, last]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = charts
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_glass.shader = preload("sunglass.gdshader")
	var pane := MeshInstance3D.new()
	pane.mesh = mesh
	pane.material_override = _glass
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pane)
