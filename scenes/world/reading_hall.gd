extends RefCounted

const HALL := preload("res://assets/castle/reading/hall.scn")
const OAK := preload("res://assets/castle/reading/oak.res")
const MARQUETRY := preload("res://assets/castle/reading/marquetry.gdshader")
const TIMBERS := {
	"Library oak": Color("59382b"),
	"Library panel": Color("673d2c"),
	"Library edge": Color("875338")
}
const BINDINGS := ["Library burgundy", "Library forest", "Library navy", "Library ochre", "Library pages"]

static func install(scenery: Node3D) -> Array[ShaderMaterial]:
	scenery.get_node("Cloister").add_child(HALL.instantiate())
	for tile: MeshInstance3D in scenery.get_node("Floors").get_children():
		var origin := Vector2(tile.position.x, tile.position.z)
		if CastleDressing.ROOM_BOUNDS[0].has_point(origin):
			var floorboards := _wood(Color.WHITE)
			floorboards.set_shader_parameter(&"floorboards", true)
			floorboards.set_shader_parameter(&"floor_origin", origin)
			tile.material_override = floorboards
	var finishes: Dictionary[String, ShaderMaterial] = {}
	for wood in TIMBERS:
		finishes[wood] = _wood(TIMBERS[wood])
	var gallery := scenery.get_node("TheMidnightLibrary/ReadingGallery")
	for visual: MeshInstance3D in gallery.find_children("*", "MeshInstance3D", true, false):
		var source := visual.get_active_material(0).resource_name
		var bounds := visual.get_aabb()
		var stacks := bounds.position.z < -10.0 or bounds.position.x < -33.7
		if stacks and (source in BINDINGS or visual.name.ends_with("_brass_0")):
			visual.hide()
		elif visual.name.ends_with("_edge_0_003"):
			visual.hide()
		elif finishes.has(source):
			visual.material_override = finishes[source]
	return finishes.values()

static func _wood(tint: Color) -> ShaderMaterial:
	var finish := ShaderMaterial.new()
	finish.shader = MARQUETRY
	finish.set_shader_parameter(&"grain", OAK)
	finish.set_shader_parameter(&"timber", tint)
	return finish
