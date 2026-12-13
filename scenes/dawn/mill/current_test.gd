extends SceneTree

const Mill := preload("mill.gd")
const Current := preload("current.gd")

func _init() -> void:
	var mill := Mill.new()
	root.add_child(mill)
	mill.setup()
	mill._process(0.1)
	var rotor: Node3D = mill.get_node("Waterwheel")
	var turns_downstream := (rotor.basis * Vector3.UP).z > 0.0
	var river: MeshInstance3D = mill.get_node("Millrace")
	var data := river.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var flow: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	var channels: PackedColorArray = data[Mesh.ARRAY_COLOR]
	var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var course: Dictionary[int, int] = {}
	var joined: Dictionary[int, bool] = {}
	var aligned := true
	for index in indices.size():
		var start := indices[index]
		var end := indices[index - 2 if index % 3 == 2 else index + 1]
		if flow[start].x == 0.0 and flow[end].x == 0.0 and flow[start].y < flow[end].y:
			course[start] = end
		if absf(channels[start].r - channels[end].r) > 0.9:
			joined[start if channels[start].r > channels[end].r else end] = true
			for seam: int in [start, end]:
				if not is_equal_approx(points[seam].x, Current.IMPACT.x + flow[seam].x):
					aligned = false
	var downhill := _continuous(points, course)
	var full_width := aligned and joined.size() == Current.SECTIONS + 1
	print("Overshot wheel ", turns_downstream, ", continuous downhill course ", downhill, ", full-width seam ", full_width)
	quit(int(not turns_downstream or not downhill or not full_width))

func _continuous(points: PackedVector3Array, course: Dictionary[int, int]) -> bool:
	var position := points.find(Current.SOURCE)
	var crossed_wheel := false
	while course.has(position):
		var downstream := course[position]
		if points[downstream].y > points[position].y or points[downstream].z > 4.6:
			return false
		if points[position].distance_to(Current.LIP) < 0.02 and points[position].y > Mill.HUB.y:
			crossed_wheel = true
		position = downstream
	return crossed_wheel and points[position].x < -7.7 and points[position].y < 0.03
