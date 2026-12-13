extends RefCounted

const GROUNDS := preload("res://assets/castle/grounds/grounds.scn")

static func install(scenery: Node3D) -> void:
	scenery.get_node("Cloister").add_child(GROUNDS.instantiate())
