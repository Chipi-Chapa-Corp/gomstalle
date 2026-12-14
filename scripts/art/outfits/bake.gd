extends SceneTree

const ADVENTURERS := preload("res://scripts/art/outfits/adventurers.gd")
const HUNTERS := preload("res://scripts/art/outfits/hunters.gd")

func _initialize() -> void:
	_bake.call_deferred()

func _bake() -> void:
	var roster := load("res://scenes/player/looks.gd") as GDScript
	var requested := OS.get_cmdline_user_args()
	var template := preload("res://assets/models/Skeleton_Minion.glb").instantiate()
	var skeleton := template.get_node("Rig/Skeleton3D") as Skeleton3D
	DirAccess.make_dir_recursive_absolute("res://assets/outfits")
	var skin := Skin.new()
	for index in skeleton.get_bone_count():
		skin.add_named_bind(skeleton.get_bone_name(index), skeleton.get_bone_global_rest(index).affine_inverse())
	_save(skin, "res://assets/outfits/wardrobe.res")
	for hunter in [false, true]:
		var names: PackedStringArray = roster.outfit_names(hunter)
		for index in names.size():
			var design := names[index].to_snake_case()
			if not requested.is_empty() and not requested.has(design):
				continue
			var costume = HUNTERS.new() if hunter else ADVENTURERS.new()
			costume.start(skeleton)
			costume.call(design)
			var mesh: ArrayMesh = costume.finish()
			mesh.resource_name = names[index]
			print(names[index], "   ", mesh.surface_get_array_index_len(0) / 3, " triangles")
			_save(mesh, roster.outfit_path(hunter, index))
	template.free()
	root.get_node("CastleAudio").quit_game()

func _save(resource: Resource, path: String) -> void:
	var result := ResourceSaver.save(resource, path, ResourceSaver.FLAG_COMPRESS)
	assert(result == OK, "Could not save " + path)
