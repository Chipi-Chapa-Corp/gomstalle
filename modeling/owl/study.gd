extends "res://modeling/owl/pose.gd"

func _ready() -> void:
	super()
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	assert(document.append_from_file("res://modeling/owl/study.glb", state) == OK)
	var draft := document.generate_scene(state)
	for part: MeshInstance3D in draft.find_children("*", "MeshInstance3D", true, false):
		var target := find_child(part.name, true, false) as MeshInstance3D
		target.mesh = part.mesh
		target.material_override = ShaderMaterial.new()
		target.material_override.shader = preload("res://modeling/owl/study.gdshader")
	draft.free()
