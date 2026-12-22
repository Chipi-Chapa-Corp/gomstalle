extends RefCounted

const Bole := preload("../forest/bole.gd")
const HEAVY := 2500

var _light: Dictionary[Mesh, Mesh] = {}

func cast(root: Node3D, coarseness: float) -> void:
	for body: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if body.skin or body.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON or not body.mesh is ArrayMesh or _corners(body.mesh) < HEAVY * 3:
			continue
		var silhouette := MeshInstance3D.new()
		silhouette.mesh = _lighten(body.mesh)
		silhouette.material_override = body.material_override
		silhouette.layers = body.layers
		silhouette.lod_bias = coarseness
		silhouette.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		silhouette.add_to_group(&"thin")
		body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(silhouette)

func _lighten(mesh: ArrayMesh) -> Mesh:
	if not _light.has(mesh):
		_light[mesh] = mesh if RenderingServer.mesh_get_surface(mesh.get_rid(), 0).has("lods") else Bole.levels(mesh)
	return _light[mesh]

func _corners(mesh: ArrayMesh) -> int:
	var total := 0
	for surface in mesh.get_surface_count():
		total += mesh.surface_get_array_index_len(surface)
	return total
