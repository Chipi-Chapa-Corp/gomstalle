extends Node3D

const Sculpt := preload("sculpt.gd")
const Elder := preload("../troll/troll.gd")
const Stains := preload("../materials/stains.gd")
const Flora := preload("../flora/flora.gd")
const PAINT := preload("paint.gdshader")
const ROOT := 2
const ROOT_PATH := "res://scenes/dawn/shelter/root_%d.res"
const VARIANTS := 4
const SECTION := AABB(Vector3(-1.85, 1.26, -1.85), Vector3(3.7, 1.51, 3.7))
const MAX_ANGLE := 14.8 * PI / 180.0
const LEAN := 0.34
const FOOTPRINT := 1.5
const CROWN_REACH := 1.75
const SAMPLES := 16
const WIDTH := 0.25
const PITCH := 0.09
const LEVELS := 17
const DAMPING := 8.0
const FREQUENCY := 11.0
const STIFFNESS := DAMPING * DAMPING + FREQUENCY * FREQUENCY
const GLOW_HEIGHT := 1.07
const CASTER_LAYER := 1 << 15
const HAND_CENTER := Vector3(0, -0.43, -0.12)

static var meshes: Dictionary[Vector2i, ArrayMesh] = {}
static var surfaces: Dictionary[Mesh, TriangleMesh] = {}
static var supports: Dictionary[Mesh, PackedVector3Array] = {}
static var rings: Dictionary[Mesh, PackedVector2Array] = {}
static var material := ShaderMaterial.new()
static var leaves := Flora.dyed(preload("../flora/tree.gdshader"), ["noise", "foliage"], {"young": Vector3(0.16, 0.6, 1.9), "old": Vector3(0.34, 0.72, 1.2), "glow": 0.6})
static var sculpt_hash: String
var model := MeshInstance3D.new()
var glow: OmniLight3D
var flex := Vector4.ZERO
var pivots := Vector3.ZERO
var profile := PackedFloat32Array()
var _speed := 0.0
var _recovery := 0.0
var _near := false
var _crown: TriangleMesh
var _rings: PackedVector2Array
var _parts: Array[MeshInstance3D] = []

static func _static_init() -> void:
	material.shader = PAINT
	Stains.soak(material)
	Flora.soak(material, ["noise"])
	var script: Script = Sculpt
	if script.has_source_code():
		sculpt_hash = script.source_code.sha256_text()

static func _mesh(key: Vector2i) -> ArrayMesh:
	if key.x == ROOT:
		var path := ROOT_PATH % key.y
		var tree := load(path) as ArrayMesh if ResourceLoader.exists(path) else null
		if tree and (sculpt_hash.is_empty() or tree.resource_name == sculpt_hash):
			tree.surface_set_material(0, material)
			return tree
	return Sculpt.new().build(key, material)

func setup(kind: int, variant: int) -> void:
	var key := Vector2i(kind, posmod(variant, VARIANTS))
	if not meshes.has(key):
		meshes[key] = _mesh(key)
	model.mesh = meshes[key]
	add_child(model)
	if kind == ROOT:
		var places: Array[Transform3D] = []
		for crown: Vector4 in model.mesh.get_meta(&"crowns"):
			places.append(Transform3D(Basis(Vector3.UP, crown.x + crown.z).scaled(Vector3.ONE * crown.w), Vector3(crown.x, crown.y, crown.z)))
		Flora.plant(self, Flora.strain("bough", 3)[key.y % 3], places, leaves, true)
	if kind == 0:
		model.extra_cull_margin = 0.85
		if not rings.has(model.mesh):
			var data := model.mesh.surface_get_arrays(0)
			var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			var styles: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
			var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
			var faces := PackedVector3Array()
			for index in indices:
				if vertices[index].y > 0.6 and int(styles[index].x) in [Sculpt.CROWN, Sculpt.WART, Sculpt.GILLS]:
					faces.append(vertices[index])
			var crown := TriangleMesh.new()
			crown.create_from_faces(faces)
			surfaces[model.mesh] = crown
			var centers := PackedVector2Array()
			for row in [2, 4, 6]:
				var center := Vector2.ZERO
				for index in 104:
					var vertex := vertices[row * 105 + index]
					center += Vector2(vertex.x, vertex.z)
				centers.append(center / 104.0)
			rings[model.mesh] = centers
		_rings = rings[model.mesh]
		_crown = surfaces[model.mesh]
		profile.resize(SAMPLES)
		profile.fill(-2.0)
	if kind == 0 or kind == 3:
		glow = OmniLight3D.new()
		glow.position = Vector3(0, GLOW_HEIGHT, 0 if kind == 0 else 0.94)
		glow.light_color = Color("ffac56")
		glow.light_specular = 0.0
		glow.light_energy = 5.0 if kind == 0 else 0.65
		glow.light_volumetric_fog_energy = 0.7
		glow.omni_range = 4.54 if kind == 0 else 2.2
		glow.omni_attenuation = 2.0
		glow.shadow_enabled = kind == 0
		glow.shadow_caster_mask = CASTER_LAYER
		glow.shadow_blur = 2.0
		glow.shadow_opacity = 0.85
		glow.distance_fade_enabled = true
		glow.distance_fade_begin = 45.0
		glow.distance_fade_length = 8.0
		glow.distance_fade_shadow = 11.0
		glow.visible = kind == 0
		add_child(glow)
	if kind == 1:
		var bounce := OmniLight3D.new()
		bounce.position = Vector3(0, 0.62, 0)
		bounce.light_color = Color("ffb877")
		bounce.light_specular = 0.0
		bounce.light_energy = 0.3
		bounce.omni_range = 2.3
		bounce.omni_attenuation = 1.1
		bounce.light_volumetric_fog_energy = 0.0
		add_child(bounce)

func activate(wake: float) -> void:
	model.set_instance_shader_parameter(&"wake", wake)
	glow.visible = wake > 0.0
	glow.light_energy = 0.65 * wake

func _bind(elder: Elder) -> void:
	_parts.assign([elder._body, elder._head, elder._jaw, elder._braid, elder._sack, elder._lantern])
	var handle := elder._lantern.get_parent() as MeshInstance3D
	if handle != elder._body:
		_parts.append(handle)
	for side in elder._sides:
		_parts.append_array([side.arm, side.forearm, side.hand, side.brow, side.thigh])
	for part in _parts:
		var mesh := part.mesh
		if surfaces.has(mesh):
			continue
		surfaces[mesh] = mesh.generate_triangle_mesh()
		var vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var cells: Dictionary[Vector3i, Vector3] = {}
		var center := mesh.get_aabb().get_center()
		for vertex in vertices:
			var key := Vector3i((vertex * 10.0).floor())
			if not cells.has(key) or center.distance_squared_to(vertex) > center.distance_squared_to(cells[key]):
				cells[key] = vertex
		supports[mesh] = PackedVector3Array(cells.values())

func _trace(axis: Vector2, delta: float) -> float:
	var basis_x := Vector3(axis.x, 0, axis.y)
	var basis_z := Vector3(-axis.y, 0, axis.x)
	var cross_section := Basis(basis_x, Vector3.UP, basis_z)
	var frame := global_transform * Transform3D(cross_section, Vector3.ZERO)
	var inverse := frame.affine_inverse()
	var samples := PackedFloat32Array()
	samples.resize(SAMPLES)
	samples.fill(-2.0)
	var rays := PackedFloat32Array()
	rays.resize(SAMPLES * LEVELS)
	rays.fill(-2.0)
	for part in _parts:
		var pose := inverse * part.global_transform
		var bounds := SECTION.intersection(pose * part.get_aabb())
		if not bounds.has_volume():
			continue
		var surface := surfaces[part.mesh]
		var fingers := part.get_blend_shape_count() > 0
		var scan := pose.affine_inverse()
		var start := ceili(bounds.position.z / WIDTH + 7.5)
		var stop := floori(bounds.end.z / WIDTH + 7.5)
		var bottom := ceili(bounds.position.y / PITCH)
		var top := floori(bounds.end.y / PITCH)
		for column in range(start, stop + 1):
			var side := (column - 7.5) * WIDTH
			for row in range(bottom, top + 1):
				var index := column * LEVELS + row - 14
				var ray := Vector3(2, row * PITCH, side)
				var hit := surface.intersect_segment(scan * ray, scan * Vector3(rays[index], ray.y, side))
				if not hit.is_empty():
					var point: Vector3 = hit.position
					if fingers and point.y < -0.40:
						continue
					rays[index] = (pose * point).x
					samples[column] = maxf(samples[column], rays[index])
	var depth := 0.0
	for column in SAMPLES:
		if samples[column] <= -1.85:
			continue
		var side := (column - 7.5) * WIDTH
		for row in range(14, 14 + LEVELS):
			var reach := rays[column * LEVELS + row - 14]
			if reach <= -1.85:
				continue
			var start := cross_section * Vector3(-2, row * PITCH, side)
			var finish := cross_section * Vector3(reach, row * PITCH, side)
			var hit := _crown.intersect_segment(start, finish)
			if not hit.is_empty():
				var point: Vector3 = hit.position
				depth = maxf(depth, reach - basis_x.dot(point))
	if depth <= 0.0 and flex.w == 0.0 and Array(samples).max() <= -CROWN_REACH:
		return 0.0
	var grazing := depth <= 0.0
	var occupied := false
	for part in _parts:
		var pose := inverse * part.global_transform
		if not SECTION.grow(0.44).intersects(pose * part.get_aabb()):
			continue
		for point in pose * supports[part.mesh]:
			if point.y < 1.35 or point.y > 2.81 or point.x < -1.9 or absf(point.z) >= 2.0:
				continue
			var column := floori(point.z / WIDTH + 8.0)
			samples[column] = maxf(samples[column], point.x)
			var from_stem := Vector2(point.x, point.z).length()
			occupied = occupied or from_stem < FOOTPRINT
			if grazing and from_stem < CROWN_REACH:
				var hit := _crown.intersect_segment(cross_section * Vector3(-2, point.y, point.z), cross_section * point)
				if not hit.is_empty():
					var entry: Vector3 = hit.position
					depth = maxf(depth, point.x - basis_x.dot(entry))
	if depth <= 0.0:
		if flex.w == 0.0 or not occupied:
			return 0.0
		depth = maxf(flex.z / LEAN, 0.001)
	for i in SAMPLES:
		var neighbor := maxf(samples[maxi(i - 1, 0)], samples[mini(i + 1, SAMPLES - 1)])
		var side := maxf(samples[maxi(i - 2, 0)], samples[mini(i + 2, SAMPLES - 1)])
		var target := maxf(samples[i], maxf(neighbor - 0.045, side - 0.215)) + 0.105
		profile[i] = maxf(target, profile[i] - delta * 4.5) if flex.w > 0.15 else target
	return depth

func bend(elder: Elder, delta: float) -> void:
	if _parts.is_empty() or _parts.any(func(part: MeshInstance3D) -> bool: return not supports.has(part.mesh)):
		_bind(elder)
	var near := delta > 0.0 and global_position.distance_squared_to(elder.global_position) < 36.0
	if near or _near:
		_near = near
		var heel := Vector3(0, 0, 0.15)
		model.set_instance_shader_parameter(&"left_foot", to_local(elder._sides[0].foot.to_global(heel)))
		model.set_instance_shader_parameter(&"right_foot", to_local(elder._sides[1].foot.to_global(heel)))
		model.set_instance_shader_parameter(&"palm", to_local(elder._sides[1].hand.to_global(HAND_CENTER)))
	if not near and flex == Vector4.ZERO:
		return
	var origin := to_local(elder.global_position)
	var axis := -Vector2(origin.x, origin.z).normalized()
	var depth := _trace(axis, delta) if near else 0.0
	if depth <= 0.0 and flex == Vector4.ZERO:
		return
	if depth > 0.0:
		var angle := lerpf(flex.z, minf(MAX_ANGLE, depth * LEAN), 1.0 - exp(-delta * 23.0))
		pivots = Vector3(axis.dot(_rings[0]), axis.dot(_rings[1]), axis.dot(_rings[2]))
		var contact := minf(1.0, flex.w + delta * 34.0)
		flex = Vector4(axis.x, axis.y, angle, contact)
		_speed = 0.0
		_recovery = 0.0
		model.set_instance_shader_parameter(&"pivots", pivots)
		for i in 4:
			var base := i * 4
			var section := Vector4(profile[base], profile[base+1], profile[base+2], profile[base+3])
			model.set_instance_shader_parameter(&"profile%d" % i, section)
	else:
		_release(delta)
	model.set_instance_shader_parameter(&"flex", flex)
	glow.position = arc(Vector3.UP * GLOW_HEIGHT)

func arc(point: Vector3) -> Vector3:
	var axis := Vector2(flex.x, flex.y)
	var section := Vector2(axis.dot(Vector2(point.x, point.z)), point.y)
	var start := section.x
	var levels := Vector3(0.19, 0.57, 0.97)
	for i in range(2, -1, -1):
		if point.y > levels[i]:
			var center := Vector2(pivots[i], levels[i])
			section = center + (section - center).rotated(-flex.z / 3.0)
	return Vector3(point.x + axis.x * (section.x - start), section.y, point.z + axis.y * (section.x - start))

func _release(delta: float) -> void:
	if delta == 0.0:
		flex = Vector4.ZERO
		_speed = 0.0
		return
	var fade := exp(-DAMPING * delta)
	var oscillation := cos(FREQUENCY * delta) * fade
	var phase := sin(FREQUENCY * delta) * fade / FREQUENCY
	var angle := flex.z
	flex.z = angle * oscillation + (_speed + DAMPING * angle) * phase
	_speed = _speed * oscillation - (DAMPING * _speed + STIFFNESS * angle) * phase
	var recovery := _recovery + 18.0 * flex.w
	flex.w = (flex.w + delta * recovery) * exp(-delta * 18.0)
	_recovery = (_recovery - delta * 18.0 * recovery) * exp(-delta * 18.0)
	if absf(flex.z) + absf(_speed) + flex.w < 0.001:
		flex = Vector4.ZERO
		_speed = 0.0
