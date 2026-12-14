extends RefCounted

const BRASS := "MidnightLibrary_Brass_metal"

static func install(stage: Node3D) -> void:
	stage.get_node(BRASS).hide()
	stage.add_child(preload("res://assets/castle/midnight_library/afterhours.scn").instantiate())
