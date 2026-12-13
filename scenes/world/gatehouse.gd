extends RefCounted

const JOINERY := preload("res://assets/castle/gatehouse/joinery.gdshader")
const FOYER := preload("res://assets/castle/gatehouse/foyer.scn")

static func install(scenery: Node3D) -> void:
	var hall := scenery.get_node("TheArrivalHall/CastleGatehouseReception/hall_arrival") as MeshInstance3D
	for index in hall.mesh.get_surface_count():
		var source := hall.mesh.surface_get_material(index) as StandardMaterial3D
		if source.resource_name in [&"oak", &"cut_oak", &"edge"]:
			var timber := ShaderMaterial.new()
			timber.shader = JOINERY
			timber.set_shader_parameter(&"tint", source.albedo_color)
			hall.set_surface_override_material(index, timber)
	var foyer := FOYER.instantiate()
	scenery.get_node("Cloister").add_child(foyer)
	var inlays := scenery.get_node("Cloister/Inlays")
	foyer.get_node("Parquet").reparent(inlays)
	var brocade := ShaderMaterial.new()
	brocade.shader = preload("res://assets/castle/gatehouse/brocade.gdshader")
	for runner in [^"Procession", ^"Reception"]:
		inlays.get_node(runner).material_override = brocade
