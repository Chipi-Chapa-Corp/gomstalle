extends RefCounted

const STORES := preload("res://assets/castle/cover/stores.scn")

static func install(world: Node3D) -> void:
	var stores := STORES.instantiate()
	world.add_child(stores)
	var dressing: CastleDressing = world.get_node("CastleDressing")
	dressing.get_furniture_bounds().append_array(stores.get_meta("furniture_bounds"))
