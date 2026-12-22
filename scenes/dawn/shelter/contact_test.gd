extends SceneTree

const Grove := preload("../grove.gd")
const Night := preload("../night.gd")
const Map := preload("../clearing.gd")
const Sculpt := preload("sculpt.gd")
const STEP := 1.0 / 60.0
const HATS: Array[int] = [0, 1, 2, 3, 4]

var grove := Grove.new()
var audio := Grove.Audio.new()
var failures := PackedStringArray()
var crown := PackedVector3Array()
var stem := PackedVector3Array()

func _initialize() -> void:
	_exercise.call_deferred()

func _exercise() -> void:
	root.add_child(audio)
	root.add_child(grove)
	_run_past()
	_reach()
	for failure in failures:
		push_error(failure)
	print("Mushroom contact failures ", failures.size())
	quit(int(not failures.is_empty()))

func _run_past() -> void:
	var night := Night.new()
	var actor := night.actors[Night.TROLL]
	var base: Vector2 = Map.CAPS[14]
	actor.pos = base + Vector2(2.17, -4.2)
	actor.face = Vector2.DOWN
	actor.bot = false
	grove.begin(night, HATS, Night.TROLL)
	grove.play(night, Night.TROLL, -PI, 1.0, 0.0, audio)
	var site := grove.mushrooms[14]
	_sample(site.model.mesh)
	var first := -1
	var moved := -1
	for tick in ceili(84.0 / Night.Abilities.PACE[night.kind]):
		night.control(Night.TROLL, Vector2.DOWN, Vector2.DOWN, 0)
		night.step(STEP)
		grove.play(night, Night.TROLL, -PI, 1.0, STEP, audio)
		if first < 0 and _touches(site.model):
			first = tick
		if moved < 0 and not site.flex.is_zero_approx():
			moved = tick
		_arc(site)
		_expect(site.position.is_equal_approx(Map.point(base)), "Uprooted mushroom")
	_expect(first > 0 and moved == first, "First touching frame %d, first response %d" % [first, moved])
	_expect(actor.pos.y > base.y + 3.0, "Crown blocked a sidelong run")
	grove.elder.position = Map.point(Night.SPAWNS[Night.TROLL])
	for tick in 180:
		site.bend(grove.elder, STEP)
	_expect(site.flex.is_zero_approx(), "Mushroom did not recover")

func _sample(mesh: Mesh) -> void:
	var arrays := mesh.surface_get_arrays(0)
	var styles: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var rings: Dictionary[float, Vector4] = {}
	for index in positions.size():
		var point := positions[index]
		if styles[index].x != Sculpt.IVORY or uv[index].y != point.y or uv[index].x == 1.0:
			continue
		rings[point.y] = rings.get(point.y, Vector4.ZERO) + Vector4(point.x, point.y, point.z, 1)
	for ring: Vector4 in rings.values():
		stem.append(Vector3(ring.x, ring.y, ring.z) / ring.w)
	_expect(stem.size() > 2, "Could not read stem cross sections")
	for index in indices:
		if int(styles[index].x) in [Sculpt.CROWN, Sculpt.WART, Sculpt.GILLS] and positions[index].y > 0.6:
			crown.append(positions[index])

func _arc(site: Grove.Shelter) -> void:
	for i in range(1, stem.size()):
		var normal := stem[i] - stem[i - 1]
		var bent := site.arc(stem[i]) - site.arc(stem[i - 1])
		_expect(absf(normal.length() - bent.length()) < 0.001, "Stem changed length")
		_expect(normal.angle_to(bent) <= deg_to_rad(15.0), "Stem bent beyond 15 degrees")

func _touches(model: MeshInstance3D) -> bool:
	for part: MeshInstance3D in grove.elder.find_children("*", "MeshInstance3D", true, false):
		var local := part.global_transform.affine_inverse() * model.global_transform
		if part == grove.drawcord or not part.get_aabb().intersects(local * model.get_aabb()):
			continue
		var surface := part.mesh.generate_triangle_mesh()
		var points := local * crown
		for i in range(0, points.size(), 3):
			for j in 3:
				if not surface.intersect_segment(points[i + j], points[i + (j + 1) % 3]).is_empty():
					return true
	return false

func _reach() -> void:
	var elder := grove.elder
	elder.position = Map.point(Map.CAPS[14] + Vector2(0, -2.16))
	elder.rotation.y = 0.0
	var base := Map.point(Map.CAPS[14])
	var target := Vector3(1.0, 0.5, 1.7)
	for empty in [true, false]:
		elder.animate(0.0, 0.0, &"idle", 0.0)
		elder.set_target(Vector3.INF if empty else elder.to_global(target))
		for i in 55:
			elder.animate(Night.GRAB_TIME / 100.0, 0.0, &"grab", (i + 1) / 100.0)
		var palm := elder.grip_position()
		if empty:
			var point := elder.to_global(palm)
			point.y = base.y
			_expect(point.distance_to(base) > 1.2, "Empty grab went through stem")
		else:
			_expect(palm.distance_to(target) < 0.001, "Nearby stem deflected a live catch")

func _expect(condition: bool, message: String) -> void:
	if not condition and message not in failures:
		failures.append(message)
