extends Node3D

const Map := preload("../clearing.gd")
const Stall := preload("stall.gd")
const Sunlamp := preload("sunlamp.gd")
const Workshop := preload("../market/workshop.gd")
const Flora := preload("../flora/flora.gd")
const MAST := 3.95
const HALO := 5.95
const PENNANTS := [Color("b03a36"), Color("e2b25a"), Color("2f7d79"), Color("e6cda0"), Color("6a4b93")]

var stalls: Array[Node3D] = []
var lamp := Sunlamp.new()
var _paving := ShaderMaterial.new()
var _bulbs := ShaderMaterial.new()
var _garland: Array[OmniLight3D] = []
var _beads := PackedVector3Array()
var _order := PackedFloat32Array()

func setup() -> void:
	_pave()
	for index in range(Map.STALL, Map.LOGS.size()):
		var stand := Node3D.new()
		stand.position = Map.point(Map.LOGS[index])
		stand.rotation.y = Map.ANGLES[index]
		add_child(stand)
		Stall.new().build(stand, (index - Map.STALL) as Stall.Trade)
		stalls.append(stand)
	lamp.position = Map.point(Map.PLAZA)
	add_child(lamp)
	lamp.setup()
	_festoon()
	kindle(0.0)

func kindle(fill: float) -> void:
	lamp.kindle(fill)
	_paving.set_shader_parameter(&"warmth", fill)
	_bulbs.set_shader_parameter(&"fill", fill)
	for index in _garland.size():
		_garland[index].light_energy = 0.35 + 2.6 * smoothstep(index / float(_garland.size()) - 0.1, (index + 1.0) / _garland.size(), fill)

func _pave() -> void:
	_paving.shader = preload("cobbles.gdshader")
	Flora.soak(_paving, ["noise"])
	_paving.set_shader_parameter(&"radius", Map.PLAZA_RADIUS)
	_paving.set_shader_parameter(&"dais", Map.DAIS)
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE * (Map.PLAZA_RADIUS + 1.0) * 2.0
	var floor_piece := MeshInstance3D.new()
	floor_piece.mesh = sheet
	floor_piece.material_override = _paving
	floor_piece.position = Map.point(Map.PLAZA, 0.055)
	floor_piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floor_piece.add_to_group(&"thin")
	add_child(floor_piece)

func _festoon() -> void:
	var rigging := Workshop.new()
	var peak := Map.point(Map.PLAZA, HALO)
	var tops := PackedVector3Array()
	for foot in Map.MASTS:
		var top := Map.point(foot, MAST)
		tops.append(top)
		rigging.rod(Map.point(foot, -0.2), top + Vector3.UP * 0.2, 0.075, Color("7d4b34"), Workshop.WOOD, 10)
		rigging.oval(top + Vector3.UP * 0.27, Vector3(0.11, 0.13, 0.11), Color("e0a64e"), Basis.IDENTITY, Workshop.BRASS)
		for band: float in [0.5, 1.4, 3.6]:
			rigging.ring(Map.point(foot, band), 0.082, 0.022, Color("a53733") if band < 3.0 else Color("e0a64e"), Basis.IDENTITY, Workshop.LINEN, 10)
	for index in tops.size():
		_string(rigging, peak, tops[index], 15, 0.95, index / float(tops.size()))
		_string(rigging, tops[index], tops[(index + 1) % tops.size()], 11, 0.6, index / float(tops.size()))
		_bunting(rigging, tops[index] + Vector3.DOWN * 0.24, tops[(index + 1) % tops.size()] + Vector3.DOWN * 0.24)
		var pool := OmniLight3D.new()
		pool.position = peak.lerp(tops[index], 0.62) + Vector3.DOWN * 0.9
		pool.light_color = Color("ffb468")
		pool.omni_range = 6.0
		pool.omni_attenuation = 1.3
		pool.light_specular = 0.4
		pool.light_volumetric_fog_energy = 0.8
		add_child(pool)
		_garland.append(pool)
	rigging.finish(self, "Rigging")
	get_node(^"Rigging").add_to_group(&"thin")
	var bead := SphereMesh.new()
	bead.radius = 0.058
	bead.height = 0.15
	bead.radial_segments = 10
	bead.rings = 6
	_bulbs.shader = preload("bulb.gdshader")
	var strand := MultiMesh.new()
	strand.transform_format = MultiMesh.TRANSFORM_3D
	strand.use_custom_data = true
	strand.mesh = bead
	strand.instance_count = _beads.size()
	for index in _beads.size():
		strand.set_instance_transform(index, Transform3D(Basis.IDENTITY, _beads[index]))
		strand.set_instance_custom_data(index, Color(_order[index], fmod(index * 0.618, 1.0), 0, 0))
	var chain := MultiMeshInstance3D.new()
	chain.multimesh = strand
	chain.material_override = _bulbs
	chain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chain.add_to_group(&"thin")
	add_child(chain)

static func _sag(from: Vector3, to: Vector3, share: float, slack: float) -> Vector3:
	return from.lerp(to, share) + Vector3.DOWN * slack * 4.0 * share * (1.0 - share)

func _string(rigging: Workshop, from: Vector3, to: Vector3, count: int, slack: float, order: float) -> void:
	var path := PackedVector3Array()
	for step in 25:
		path.append(_sag(from, to, step / 24.0, slack))
	rigging.cord(path, 0.012, Color("4a352b"), Workshop.LINEN, 5)
	for index in count:
		_beads.append(_sag(from, to, (index + 0.75) / (count + 0.5), slack) + Vector3.DOWN * 0.095)
		_order.append(order + index / float(count) / Map.MASTS.size())

func _bunting(rigging: Workshop, from: Vector3, to: Vector3) -> void:
	var count := roundi(from.distance_to(to) / 0.42)
	var path := PackedVector3Array()
	for step in count + 1:
		path.append(_sag(from, to, step / float(count), 0.75))
	rigging.cord(path, 0.01, Color("c9a26a"), Workshop.LINEN, 5)
	for index in count:
		var left := path[index].lerp(path[index + 1], 0.1)
		var right := path[index].lerp(path[index + 1], 0.9)
		var tip := (left + right) * 0.5 + Vector3.DOWN * 0.34
		var tint: Color = PENNANTS[index % PENNANTS.size()]
		rigging.panel(left, right, tip, tip + Vector3(0.001, 0, 0), tint)
