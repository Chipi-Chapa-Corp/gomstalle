extends Node3D
class_name ClayStatues

const FolkGnome := preload("res://scenes/actors/folk/gnome.gd")
const FolkFigure := preload("res://scenes/actors/folk/figure.gd")

const SPOTS: Array[Dictionary] = [
	{"pos": Vector3(-16.6, 0.0, 10.4), "yaw": 0.45, "hat": 0},
	{"pos": Vector3(-11.2, 0.0, 17.6), "yaw": -0.35, "hat": 1},
	{"pos": Vector3(-20.4, 0.0, 1.2), "yaw": 1.15, "hat": 2},
	{"pos": Vector3(-21.1, 0.0, 8.8), "yaw": 1.45, "hat": 4},
	{"pos": Vector3(-7.6, 0.0, 15.2), "yaw": -0.65, "hat": 3},
	{"pos": Vector3(-4.2, 0.0, 18.4), "yaw": 0.25, "hat": 0},
	{"pos": Vector3(6.8, 0.0, 15.2), "yaw": -1.1, "hat": 1},
	{"pos": Vector3(11.6, 0.0, 12.2), "yaw": -1.8, "hat": 2},
	{"pos": Vector3(13.2, 0.0, -7.8), "yaw": 2.3, "hat": 3},
	{"pos": Vector3(-12.5, 0.0, -8.4), "yaw": 0.85, "hat": 4},
]

static var _glaze_material: StandardMaterial3D
static var _shard_mesh: BoxMesh

var _statues: Array[Node3D] = []
var _intact: Array[bool] = []
var _shards: Array[Dictionary] = []

static func glaze_material() -> StandardMaterial3D:
	if _glaze_material == null:
		_glaze_material = StandardMaterial3D.new()
		_glaze_material.albedo_color = Color("cfa886")
		_glaze_material.roughness = 0.24
		_glaze_material.metallic = 0.08
		_glaze_material.clearcoat_enabled = true
		_glaze_material.clearcoat = 0.85
		_glaze_material.clearcoat_roughness = 0.18
	return _glaze_material

func _ready() -> void:
	if _shard_mesh == null:
		_shard_mesh = BoxMesh.new()
		_shard_mesh.size = Vector3(0.11, 0.07, 0.14)
	_build_statues()

func _process(delta: float) -> void:
	if _shards.is_empty():
		return
	var index := _shards.size() - 1
	while index >= 0:
		var entry: Dictionary = _shards[index]
		var remaining: float = float(entry["life"]) - delta
		entry["life"] = remaining
		var piece: MeshInstance3D = entry["node"]
		if remaining <= 0.0:
			piece.queue_free()
			_shards.remove_at(index)
		else:
			var vel: Vector3 = entry["vel"]
			vel.y -= 14.0 * delta
			entry["vel"] = vel
			piece.position += vel * delta
			if piece.position.y < float(entry["floor_y"]):
				piece.position.y = float(entry["floor_y"])
				vel.y = absf(vel.y) * 0.22
				vel.x *= 0.65
				vel.z *= 0.65
				entry["vel"] = vel
			piece.rotation += entry["spin"] * delta
			if remaining < 0.4:
				piece.scale = Vector3.ONE * clampf(remaining / 0.4, 0.01, 1.0)
		index -= 1

func _build_statues() -> void:
	var clay := glaze_material()
	for index in SPOTS.size():
		var spot: Dictionary = SPOTS[index]
		var holder := Node3D.new()
		holder.name = "ClayStatue_%d" % index
		holder.position = spot["pos"]
		holder.rotation.y = float(spot["yaw"])
		add_child(holder)

		var plinth := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 0.24
		disc.bottom_radius = 0.28
		disc.height = 0.06
		disc.radial_segments = 14
		plinth.mesh = disc
		plinth.material_override = clay
		plinth.position.y = 0.03
		holder.add_child(plinth)

		var folk := FolkGnome.new()
		folk.position.y = 0.05
		holder.add_child(folk)
		folk.setup(int(spot["hat"]) % FolkGnome.FOLK.size())
		for _step in 18:
			folk.animate(0.05, 0.0, &"pose", 1.0)
		folk.clay = 1.0
		folk._flesh()
		folk.set_process(false)

		_statues.append(holder)
		_intact.append(true)

func reset() -> void:
	for index in _statues.size():
		_intact[index] = true
		_statues[index].visible = true
	for entry in _shards:
		var piece: MeshInstance3D = entry["node"]
		if is_instance_valid(piece):
			piece.queue_free()
	_shards.clear()

func find_intact_near(origin: Vector3, forward: Vector3, radius: float) -> int:
	var best_index := -1
	var best_distance := radius
	for index in _statues.size():
		if not _intact[index]:
			continue
		var pos: Vector3 = SPOTS[index]["pos"]
		if absf(pos.y - origin.y) > 1.4:
			continue
		var to_statue := pos - origin
		var flat := Vector3(to_statue.x, 0.0, to_statue.z)
		var dist := flat.length()
		if dist > best_distance:
			continue
		if dist > 0.4 and forward.length_squared() > 0.01 and flat.normalized().dot(forward.normalized()) < 0.1:
			continue
		best_distance = dist
		best_index = index
	return best_index

func shatter(index: int) -> Vector3:
	if index < 0 or index >= _statues.size() or not _intact[index]:
		return Vector3.ZERO
	_intact[index] = false
	_statues[index].visible = false
	var origin: Vector3 = SPOTS[index]["pos"]
	_spawn_shards(origin)
	return origin

func get_state() -> Array[bool]:
	return _intact.duplicate()

func apply_state(state: Array) -> void:
	for index in mini(state.size(), _statues.size()):
		var keep := bool(state[index])
		if _intact[index] and not keep:
			_spawn_shards(SPOTS[index]["pos"])
		_intact[index] = keep
		_statues[index].visible = keep

func _spawn_shards(origin: Vector3) -> void:
	var clay := glaze_material()
	for piece_index in 12:
		var angle := TAU * float(piece_index) / 12.0 + float(piece_index % 3) * 0.22
		var piece := MeshInstance3D.new()
		piece.mesh = _shard_mesh
		piece.material_override = clay
		piece.position = origin + Vector3(cos(angle) * 0.14, 0.24 + float(piece_index % 4) * 0.11, sin(angle) * 0.14)
		piece.rotation = Vector3(angle, angle * 1.4, angle * 0.7)
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(piece)
		_shards.append({
			"node": piece,
			"vel": Vector3(cos(angle) * (1.8 + float(piece_index % 3) * 0.7), 2.4 + float(piece_index % 4) * 0.5, sin(angle) * (1.8 + float(piece_index % 3) * 0.7)),
			"spin": Vector3(5.0, 6.5, 4.2),
			"floor_y": origin.y + 0.04,
			"life": 1.6,
		})
