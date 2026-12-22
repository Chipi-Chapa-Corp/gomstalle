extends RefCounted

const BARK := Color("b0784c")
const SHADED := Color("87604a")
const LICHEN := Color("bccb98")
const LOOP := 1.7
const LEAF: Array[Vector2] = [Vector2(0, 0), Vector2(0.55, 0.2), Vector2(0.42, 0.34), Vector2(1.0, 0.52), Vector2(0.62, 0.65), Vector2(0.72, 0.82), Vector2(0, 1.04),
	Vector2(-0.72, 0.82), Vector2(-0.62, 0.65), Vector2(-1.0, 0.52), Vector2(-0.42, 0.34), Vector2(-0.55, 0.2)]

var points := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var uvs := PackedVector2Array()
var styles := PackedVector2Array()
var indices := PackedInt32Array()

static var _plates := _noise(FastNoiseLite.TYPE_CELLULAR)
static var _drift := _noise(FastNoiseLite.TYPE_SIMPLEX_SMOOTH)

static func _noise(type: FastNoiseLite.NoiseType) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.noise_type = type
	noise.frequency = 1.0
	noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	noise.cellular_jitter = 0.95
	return noise

static func relief(ring: Vector3, along: float) -> Vector2:
	var wander := _drift.get_noise_3d(ring.x * 0.7, along * 0.42, ring.z * 0.7)
	var edge := _plates.get_noise_3d((ring.x + wander * 0.55) / 0.58, along / 3.1 + wander * 0.35, (ring.z - wander * 0.55) / 0.58) + 1.0
	var furrow := 1.0 - smoothstep(0.02, 0.36, edge)
	var split := _plates.get_noise_3d((ring.x - wander * 0.3) / 0.4, along / 1.15, (ring.z + wander * 0.3) / 0.4) + 1.0
	furrow = maxf(furrow, (1.0 - smoothstep(0.0, 0.2, split)) * 0.55)
	var burl := smoothstep(0.34, 0.62, _drift.get_noise_3d(ring.x * 1.3 + 31.0, along * 1.1, ring.z * 1.3))
	return Vector2(smoothstep(0.0, 0.85, edge) * 0.75 - furrow * 0.8 + burl * 0.55 + _drift.get_noise_3d(ring.x * 1.9, along * 2.1, ring.z * 1.9) * 0.18, furrow)

func tube(path: Array[Vector4], step: float, columns: int, buttresses := PackedFloat32Array()) -> int:
	var first := points.size()
	var centers := PackedVector3Array()
	var girths := PackedFloat32Array()
	var last := path.size() - 1
	for segment in last:
		var from := path[segment]
		var to := path[segment + 1]
		var span := Vector3(from.x, from.y, from.z).distance_to(Vector3(to.x, to.y, to.z))
		var parts := maxi(1, ceili(span / (step * maxf(1.0, from.y * 0.42))))
		for part in parts + (1 if segment == last - 1 else 0):
			var ring := from.cubic_interpolate(to, path[maxi(0, segment - 1)], path[mini(last, segment + 2)], float(part) / parts)
			centers.append(Vector3(ring.x, ring.y, ring.z))
			girths.append(maxf(0.012, ring.w))
	var thickest := 0.0
	for girth in girths:
		thickest = maxf(thickest, girth)
	var nominal := minf(thickest, 2.0)
	var loops := maxi(1, roundi(thickest * TAU / LOOP))
	var axis := Vector3.BACK
	var distance := 0.0
	var shades := PackedColorArray()
	for row in centers.size():
		var center := centers[row]
		var tangent := (centers[mini(row + 1, centers.size() - 1)] - centers[maxi(row - 1, 0)]).normalized()
		if absf(tangent.dot(axis)) > 0.97:
			axis = Vector3.UP
		var right := tangent.cross(axis).normalized()
		axis = right.cross(tangent)
		if row:
			distance += center.distance_to(centers[row - 1])
		var girth := girths[row]
		var carve := minf(0.2, girth * 0.15)
		var meander := _drift.get_noise_3d(center.x, distance * 0.3, center.z) * 0.5
		for column in columns + 1:
			var turn := float(column % columns) / columns
			var angle := turn * TAU + meander
			var radius := girth
			var swell := 0.0
			for buttress in buttresses:
				var offset := angle_difference(angle, buttress) / 0.27
				swell = maxf(swell, exp(-offset * offset))
			radius *= 1.0 + swell * 0.72 * exp(-maxf(0.0, center.y + 0.3) / 1.05)
			var wood := relief(Vector3(cos(angle), 0, sin(angle)) * nominal, distance)
			var seam := angle_difference(turn * TAU, 0.0) / (0.14 / nominal)
			var crevice := exp(-seam * seam)
			radius += carve * (wood.x - crevice * 1.6)
			points.append(center + (right * sin(angle) + axis * cos(angle)) * radius)
			uvs.append(Vector2(float(column) / columns * loops, distance))
			shades.append(Color(BARK.lerp(SHADED, smoothstep(-0.3, 0.3, _drift.get_noise_2d(angle, distance * 0.4))).darkened(maxf(wood.y * 0.42, crevice * 0.7)), 1.0))
	for row in centers.size():
		for column in columns + 1:
			var here := first + row * (columns + 1) + column
			var left := first + row * (columns + 1) + posmod(column - 1, columns)
			var right := first + row * (columns + 1) + posmod(column + 1, columns)
			var above := first + mini(row + 1, centers.size() - 1) * (columns + 1) + column
			var below := first + maxi(row - 1, 0) * (columns + 1) + column
			var normal := (points[right] - points[left]).cross(points[above] - points[below]).normalized()
			normals.append(normal)
			var point := points[here]
			var bloom := _drift.get_noise_3dv(point * 0.9)
			var shade := shades[row * (columns + 1) + column]
			colors.append(shade.lerp(LICHEN, smoothstep(0.3, 0.5, bloom) * 0.45))
			styles.append(Vector2(1, 0))
			if row and column:
				var corner := here - columns - 2
				indices.append_array(PackedInt32Array([corner, corner + columns + 1, corner + 1, corner + 1, corner + columns + 1, corner + columns + 2]))
	return first

func commit(mesh: ArrayMesh, material: Material) -> void:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_TEX_UV] = uvs
	data[Mesh.ARRAY_TEX_UV2] = styles
	data[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	mesh.surface_set_material(mesh.get_surface_count() - 1, material)

static func levels(mesh: ArrayMesh) -> ArrayMesh:
	var source := ImporterMesh.new()
	for surface in mesh.get_surface_count():
		source.add_surface(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(surface), [], {}, mesh.surface_get_material(surface), "", mesh.surface_get_format(surface))
	source.generate_lods(25.0, 60.0, [])
	return source.get_mesh()
