extends "res://modeling/owl/pose.gd"

func _ready() -> void:
	super()
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	assert(document.append_from_file("res://modeling/owl/study.glb", state) == OK)
	var draft := document.generate_scene(state)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://modeling/owl/study.gdshader")
	for part: MeshInstance3D in draft.find_children("*", "MeshInstance3D", true, false):
		var target := find_child(part.name, true, false) as MeshInstance3D
		if target:
			target.mesh = part.mesh
			target.material_override = mat
		else:
			var parent_name := part.get_parent().name if part.get_parent() else &""
			var host := find_child(parent_name, true, false) as Node3D
			if not host:
				host = self
			var dup := MeshInstance3D.new()
			dup.name = part.name
			dup.mesh = part.mesh
			dup.position = part.position
			dup.material_override = mat
			host.add_child(dup)
	draft.free()
