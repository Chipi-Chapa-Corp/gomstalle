extends RefCounted

const ARCADES := preload("res://assets/castle/stonework/arcades.scn")

static func install(scenery: Node3D) -> void:
	var cloister := scenery.get_node("Cloister")
	var limestone: ShaderMaterial = cloister.get_node("Stonework/Ancestors").get_active_material(0)
	var arcades := ARCADES.instantiate()
	for wall: MeshInstance3D in arcades.get_children():
		wall.material_override = limestone
	cloister.add_child(arcades)
