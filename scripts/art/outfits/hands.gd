extends "res://scripts/art/outfits/tailor.gd"

var grip_radius := 0.0

func hand(side: int, glove: String) -> void:
	var suffix := ".l" if side > 0 else ".r"
	var radius := maxf(0.0, grip_radius * side)
	var knuckle := radius + 2.62 if radius > 0.0 else 4.8
	bind("hand" + suffix)
	frame.origin = rig.get_bone_global_rest(rig.find_bone("handslot" + suffix)).origin * 100
	var skin := SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	var palm: Array[PackedVector3Array] = []
	for section: Vector4 in [
		Vector4(-20, 5.75, 5.0, 5.5), Vector4(-15.5, 5.75, 5.38, 6.1),
		Vector4(-11.5, 5.4, 4.95, 6.5), Vector4(-8, 5.55, 4.85, 7.75),
		Vector4(-5.3, knuckle, 4.15, 8.75)
	]:
		var ring := PackedVector3Array()
		for sample in 20:
			var angle := TAU * sample / 20
			ring.append(Vector3(side * section.x, section.y - side * section.z * sin(angle), section.w * cos(angle)))
		palm.append(ring)
	var web := PackedVector3Array()
	for sample in 20:
		var column := mini(sample, 20 - sample)
		var lane: float = [9.05, 8.3, 6.3, 4.2, 2.1, -0.15, -2.35, -4.4, -6.25, -8.0, -8.65][column]
		var pad: float = [0, 1.83, 2.94, 2.66, 3.19, 2.78, 2.99, 2.48, 2.6, 1.55, 0][column]
		var reach := -1.35 - 0.022 * (lane - 1.3) ** 2
		web.append(Vector3(side * reach, knuckle - side * signi(10 - sample) * pad, lane))
	palm.append(web)
	_stitch(skin, palm, true)
	for digit in 4:
		var start := 1 + digit * 2
		var root := PackedVector3Array([
			web[0] if digit == 0 else web[start].lerp(web[-start], 0.5),
			web[start], web[start + 1], web[start + 2],
			web[10] if digit == 3 else web[start + 2].lerp(web[-start - 2], 0.5),
			web[-start - 2], web[-start - 1], web[-start]
		])
		var width: float = [2.4, 2.55, 2.38, 2.08][digit]
		var lane := web[start + 1].z
		var rows: Array[PackedVector3Array] = [root]
		if radius > 0.0:
			var curl: float = [3.38, 3.8, 3.67, 3.25][digit]
			for joint in 12:
				var progress: float = [0, 0.11, 0.2, 0.3, 0.405, 0.53, 0.65, 0.75, 0.845, 0.925, 0.98, 1][joint]
				var angle := curl * progress
				var thickness: float = width * [1.12, 1.1, 1.04, 1, 1.05, 0.98, 0.92, 0.95, 0.88, 0.78, 0.46, 0.11][joint]
				var reach := radius + maxf(thickness, width * 0.78) - 0.22
				var offset := lane * (1.0 - 0.15 * progress) + sin(angle) * (0.53 - digit * 0.28)
				_pad(rows, side, sin(angle) * reach, cos(angle) * reach, offset, angle, thickness)
		else:
			var length: float = [12.4, 13.4, 11.6, 8.3][digit]
			var curl: float = [6.45, 9.2, 10.65, 10.05][digit]
			_pad(rows, side, 1.15, 4.55, lane, 0.11, width * 1.06)
			_pad(rows, side, length * 0.4, 4.4 - curl * 0.13, lane * 1.07, 0.32, width * 0.93)
			_pad(rows, side, length * 0.56, 4.4 - curl * 0.22, lane * 1.12, 0.54, width * 0.97)
			_pad(rows, side, length * 0.78, 4.4 - curl * 0.5, lane * 1.19, 0.8, width * 0.84)
			_pad(rows, side, length * 0.95, 4.4 - curl * 0.82, lane * 1.22, 1.13, width * 0.82)
			_pad(rows, side, length, 4.4 - curl, lane * 1.18, 1.41, width * 0.54)
			_pad(rows, side, length, 3.84 - curl, lane * 1.16, 1.52, width * 0.12)
		_stitch(skin, rows, false)
	skin.generate_normals()
	var arrays := skin.commit_to_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var pigment := Color(glove)
	for vertex in points.size():
		_vertex(points[vertex], normals[vertex], 0.96 + normals[vertex].y * 0.07, pigment)
	if radius > 0.0:
		flow(glove, [
			[-11 * side, 5, 2, 3.9], [-9 * side, 2.3, 4.7, 4.1],
			[-side * (radius + 3.1), -1.6, 6.3, 3.5], [-side * (radius + 1.5), -radius - 2.1, 6.6, 3.05],
			[-side * 1.8, -radius - 5.1, 5.1, 2.85], [side * 1.25, -radius - 5.35, 2.65, 2.5],
			[side * 2.55, -radius - 4.85, 1.6, 1.34], [side * 2.85, -radius - 4.52, 1.32, 0.15]
		], 10)
	else:
		flow(glove, [[-11 * side, 5, 2, 4], [-8 * side, 2, 5, 4.05], [-5.7 * side, -1.6, 8, 3.1], [-2.4 * side, -4.7, 9.5, 2.55], [1.4 * side, -6.4, 9.2, 2.22], [2.8 * side, -6.8, 8.8, 0.2]], 9)

func _pad(rows: Array[PackedVector3Array], side: int, reach: float, height: float, lane: float, bend: float, size: float) -> void:
	var center := Vector3(side * reach, height, lane)
	var normal := Vector3(sin(bend), side * cos(bend), 0)
	var ring := PackedVector3Array()
	for sample in 8:
		var angle := TAU * sample / 8
		ring.append(center + size * (Vector3.BACK * cos(angle) * 0.96 - normal * sin(angle)))
	rows.append(ring)

func _stitch(skin: SurfaceTool, rows: Array[PackedVector3Array], palm: bool) -> void:
	var count := rows[0].size()
	for section in rows.size() - 1:
		var lower := rows[section]
		var upper := rows[section + 1]
		for edge in count:
			var next := (edge + 1) % count
			for point in [lower[edge], upper[edge], upper[next], lower[edge], upper[next], lower[next]]:
				skin.add_vertex(point)
	var cap := rows[0] if palm else rows[-1]
	for edge in range(1, count - 1):
		skin.add_vertex(cap[0])
		skin.add_vertex(cap[edge if palm else edge + 1])
		skin.add_vertex(cap[edge + 1 if palm else edge])
