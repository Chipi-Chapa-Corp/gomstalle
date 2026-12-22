extends Node3D

const Map := preload("../clearing.gd")
const Night := preload("../night.gd")
const GLOW := Color("ffa63d")
const HOVER := 0.42
const FLIGHT := 0.55
const MOUTH := 4.3

class Seed:
	var body := Node3D.new()
	var light := OmniLight3D.new()
	var at := Vector2.INF
	var age := 0.0

class Arc:
	var from: Vector3
	var body: MeshInstance3D
	var age := 0.0

var _pool: Array[Seed] = []
var _halos: Array[OmniLight3D] = []
var _orbits: Array[Array] = []
var _arcs: Array[Arc] = []
var _kernel: Mesh
var _shell := ShaderMaterial.new()
var _age := 0.0
var _delivered := 0

func setup() -> void:
	_shell.shader = preload("seed.gdshader")
	_kernel = _grow()
	for slot in Night.TROLL:
		var halo := OmniLight3D.new()
		halo.light_color = GLOW
		halo.omni_attenuation = 1.1
		halo.light_volumetric_fog_energy = 1.5
		halo.hide()
		add_child(halo)
		_halos.append(halo)
		var ring: Array[MeshInstance3D] = []
		for index in Night.Harvest.CARRY:
			ring.append(_bead(0.42))
			ring[index].hide()
		_orbits.append(ring)

func reset() -> void:
	_delivered = 0
	for arc in _arcs:
		arc.body.queue_free()
	_arcs.clear()

func show_state(night: Night, villagers: Array, delta: float) -> bool:
	_age += delta
	var loose := night.harvest.loose
	while _pool.size() < loose.size():
		_pool.append(_sprout())
	for index in _pool.size():
		var sprout := _pool[index]
		sprout.body.visible = index < loose.size()
		if not sprout.body.visible:
			sprout.at = Vector2.INF
			continue
		if sprout.at != loose[index]:
			sprout.at = loose[index]
			sprout.age = 0.0
		sprout.age += delta
		var grown := smoothstep(0.0, 0.35, sprout.age) + 0.22 * sin(PI * clampf(sprout.age / 0.5, 0.0, 1.0))
		sprout.body.position = Map.point(sprout.at, HOVER + 0.06 * sin(_age * 2.1 + index * 1.7))
		sprout.body.basis = Basis(Vector3.UP, _age * 1.1 + index).scaled(Vector3.ONE * grown)
		sprout.light.light_energy = 1.1 * grown
	for slot in _halos.size():
		var actor := night.actors[slot]
		var body: Node3D = villagers[slot]
		var shown := actor.load > 0 and body.visible
		_halos[slot].visible = shown
		_halos[slot].position = body.position + Vector3.UP * 1.45
		_halos[slot].light_energy = 0.25 + 0.3 * actor.load
		_halos[slot].omni_range = 2.6 + 1.0 * actor.load
		for index in Night.Harvest.CARRY:
			var bead: MeshInstance3D = _orbits[slot][index]
			bead.visible = shown and index < actor.load
			var turn := _age * 2.6 + index * TAU / maxi(actor.load, 1) + slot
			bead.position = body.position + Vector3(0.44 * cos(turn), 0.72 + 0.07 * sin(_age * 3.0 + index * 2.0), 0.44 * sin(turn))
	var poured := night.harvest.delivered > _delivered
	if poured:
		_delivered = night.harvest.delivered
		for slot in Night.TROLL:
			if night.actors[slot].action == &"pour" and night.actors[slot].progress < 0.1:
				_launch(villagers[slot].position + Vector3.UP * 0.9)
				break
	_fly(delta)
	return poured

func _launch(from: Vector3) -> void:
	var arc := Arc.new()
	arc.from = from
	arc.body = _bead(0.8)
	_arcs.append(arc)

func _fly(delta: float) -> void:
	for arc: Arc in _arcs.duplicate():
		arc.age += delta / FLIGHT
		var share := minf(arc.age, 1.0)
		arc.body.position = arc.from.lerp(Map.point(Map.PLAZA, MOUTH), share) + Vector3.UP * 2.4 * sin(PI * share) * (1.0 - 0.3 * share)
		if arc.age >= 1.0:
			arc.body.queue_free()
			_arcs.erase(arc)

func _bead(size: float) -> MeshInstance3D:
	var bead := MeshInstance3D.new()
	bead.mesh = _kernel
	bead.material_override = _shell
	bead.scale = Vector3.ONE * size
	bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bead)
	return bead

func _sprout() -> Seed:
	var sprout := Seed.new()
	add_child(sprout.body)
	var bead := _bead(1.0)
	bead.reparent(sprout.body, false)
	sprout.light.light_color = GLOW
	sprout.light.omni_range = 3.4
	sprout.light.omni_attenuation = 1.2
	sprout.light.light_volumetric_fog_energy = 1.8
	sprout.light.position.y = 0.12
	sprout.body.add_child(sprout.light)
	return sprout

func _grow() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RINGS := 12
	const SIDES := 18
	for row in RINGS + 1:
		var share := row / float(RINGS)
		var girth := 0.13 * pow(sin(PI * pow(share, 0.78)), 0.8)
		for column in SIDES + 1:
			var turn := TAU * column / SIDES
			var rib := 1.0 + 0.07 * cos(turn * 6.0)
			tool.set_uv(Vector2(column / float(SIDES), share))
			tool.add_vertex(Vector3(cos(turn) * girth * rib, (share - 0.42) * 0.4, sin(turn) * girth * rib))
	for row in RINGS:
		for column in SIDES:
			var corner := row * (SIDES + 1) + column
			for index: int in [corner, corner + 1, corner + SIDES + 1, corner + 1, corner + SIDES + 2, corner + SIDES + 1]:
				tool.add_index(index)
	tool.generate_normals()
	return tool.commit()
