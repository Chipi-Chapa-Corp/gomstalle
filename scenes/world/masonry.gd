extends RefCounted

const READING := preload("res://scenes/world/reading_hall.gd")
const WOOD := {
	"The Midnight Library": Color("815034"),
	"The Scriptorium": Color("865e40"),
	"The Portrait Gallery": Color("884931"),
	"The Mirror Parlor": Color("784134"),
	"The Banquet Hall": Color("844e32"),
	"The Lost Archives": Color("795339"),
	"The Astronomer's Tower": Color("73503e")
}
const PAVING := {
	"The Alchemist's Still": Color("4a6668"),
	"The Apothecary": Color("647670"),
	"The Armory": Color("78808b"),
	"The Old Kitchen": Color("85543f"),
	"The Wine Cellar": Color("786054"),
	"The Grand Hall": Color("82808a"),
	"The Candle Chapel": Color("716879"),
	"The Treasury": Color("667973"),
	"The Ossuary": Color("837d75"),
	"The Arrival Hall": Color("757887")
}

static func install(scenery: Node3D) -> void:
	var finishes: Dictionary[String, ShaderMaterial] = {}
	var floors := scenery.get_node("Floors")
	var slate: ShaderMaterial = floors.get_child(0).material_override
	var limestone: ShaderMaterial = scenery.get_node("Cloister/Stonework/Ancestors").get_active_material(0)
	limestone.set_shader_parameter(&"mineral", slate.get_shader_parameter(&"grain"))
	for tile: MeshInstance3D in floors.get_children():
		var room := CastleDressing.get_room_name(tile.position)
		if room == "The Royal Crypt" or tile.get_aabb().size.x > 4.0:
			continue
		if not finishes.has(room):
			var bounds := CastleDressing.ROOM_BOUNDS[CastleDressing.ROOM_NAMES.find(room)]
			var center := bounds.get_center()
			var finish: ShaderMaterial
			if WOOD.has(room):
				finish = READING.timber(WOOD[room])
				finish.set_shader_parameter(&"floorboards", true)
				finish.set_shader_parameter(&"herringbone", room in ["The Midnight Library", "The Mirror Parlor"])
				finish.set_shader_parameter(&"gallery_aisle", room == "The Portrait Gallery")
			else:
				finish = slate.duplicate()
				finish.set_shader_parameter(&"paving", PAVING[room])
				finish.set_shader_parameter(&"hexagons", room in ["The Alchemist's Still", "The Apothecary"])
				finish.set_shader_parameter(&"brick", room in ["The Old Kitchen", "The Wine Cellar"])
			finish.set_shader_parameter(&"room", Vector4(center.x, center.y, bounds.size.x * 0.5, bounds.size.y * 0.5))
			finishes[room] = finish
		tile.material_override = finishes[room]
		RenderingServer.instance_geometry_set_lightmap(tile.get_instance(), RID(), Rect2(), 0)

static func sliding_finish(tile: MeshInstance3D) -> Material:
	if not tile.material_override is ShaderMaterial:
		return tile.material_override
	var finish := tile.material_override.duplicate() as ShaderMaterial
	finish.set_shader_parameter(&"sliding", true)
	finish.set_shader_parameter(&"floor_origin", Vector2(tile.position.x, tile.position.z))
	return finish
