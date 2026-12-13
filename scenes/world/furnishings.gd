extends RefCounted

const SUITE := preload("res://assets/castle/furnishings/furnishings.scn")
const CHAIR := preload("res://assets/castle/furnishings/chair.res")
const CHAIR_SCRIPT := preload("res://scenes/chair/script.gd")
const JOINERY := preload("res://assets/castle/gatehouse/joinery.gdshader")
const TIMBER := {
	"Scholar | wood": Color("905637"),
	"Scholar | oak": Color("582e24"),
	"Workshop | aged oak": Color("522e29"),
	"Workshop | worn oak": Color("89583b"),
	"Salon | polished walnut": Color("80442d"),
	"Salon | carved walnut": Color("633528"),
	"Treasury | iron-dark oak": Color("532e27"),
	"Treasury | worn counting oak": Color("865333"),
	"Banquet carved_oak": Color("844934"),
	"Banquet gold_oak": Color("a06842"),
	"Banquet oak": Color("623527"),
	"Grand Hall walnut": Color("633c2c"),
	"Grand Hall oak": Color("794833"),
	"Kitchen | cut_oak": Color("89583b"),
	"Kitchen | oak": Color("542e21"),
	"Kitchen | edge": Color("b18c5d")
}
const RETURNED_FOLIOS := AABB(Vector3(-30.15, 1.15, 1.05), Vector3(0.7, 0.46, 0.85))
const REAGENTS := AABB(Vector3(23.4, 1.06, -5.08), Vector3(0.9, 0.27, 1.22))
const MINERAL_CHEST := AABB(Vector3(23.74, 0, -8.42), Vector3(1.48, 1.36, 1.75))
const DISPATCH_CHEST := AABB(Vector3(38.08, 0, -5.27), Vector3(1.39, 0.86, 1.09))

static func install(scenery: Node3D) -> void:
	scenery.get_node("Cloister").add_child(SUITE.instantiate())
	for body: RigidBody3D in scenery.get_parent().find_children("*", "RigidBody3D", true, false):
		if body.get_script() == CHAIR_SCRIPT:
			body.get_node("Mesh").mesh = CHAIR
	var finishes: Dictionary[String, ShaderMaterial] = {}
	for wood in TIMBER:
		var finish := ShaderMaterial.new()
		finish.shader = JOINERY
		finish.set_shader_parameter(&"tint", TIMBER[wood])
		finishes[wood] = finish
	for room in scenery.get_children():
		if not room.has_meta("room_bounds"):
			continue
		for visual: MeshInstance3D in room.find_children("*", "MeshInstance3D", true, false):
			if room.name == &"TheOldKitchen":
				for index in visual.mesh.get_surface_count():
					var timber := "Kitchen | " + visual.get_active_material(index).resource_name
					if finishes.has(timber):
						visual.set_surface_override_material(index, finishes[timber])
				continue
			var source := visual.get_active_material(0).resource_name
			if finishes.has(source):
				visual.material_override = finishes[source]
			elif room.name == &"TheMidnightLibrary" and RETURNED_FOLIOS.encloses(visual.get_aabb()):
				visual.hide()
			elif room.name == &"TheAlchemistsStill":
				var bounds := visual.get_aabb()
				if REAGENTS.encloses(bounds) or MINERAL_CHEST.encloses(bounds) or DISPATCH_CHEST.encloses(bounds):
					visual.hide()
