extends GutTest

func test_each_hero_can_track_with_both_eyes_and_react_independently_of_the_blink() -> void:
	var preview := preload("res://assets/models/Skeleton_Minion.glb").instantiate() as Node3D
	add_child_autofree(preview)
	for index in CharacterLooks.ADVENTURERS.size():
		var costume := CharacterLooks.dress_preview(preview, false, index)
		var hero := costume.mesh.resource_name
		assert_eq(costume.get_instance_shader_parameter(&"adventurer"), index, hero)
		var surface := costume.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray = surface[Mesh.ARRAY_COLOR]
		var bones: PackedInt32Array = surface[Mesh.ARRAY_BONES]
		var controls: PackedByteArray = surface[Mesh.ARRAY_CUSTOM0]
		var eyes: Array[Rect2] = [Rect2(), Rect2()]
		var moving: Dictionary[StringName, bool] = {}
		var brow := 0.0
		var mouth := 0.0
		for vertex in points.size():
			var offset := vertex * 8
			var shift := Vector2(controls.decode_half(offset + 4), controls.decode_half(offset + 6))
			if shift.is_zero_approx():
				continue
			moving[costume.skin.get_bind_name(bones[vertex * 4])] = true
			if colors[vertex].a < 0.35:
				var side := int(points[vertex].x > 0.0)
				eyes[side] = eyes[side].expand(shift)
				continue
			var blink := Vector2(controls.decode_half(offset), controls.decode_half(offset + 2))
			if not blink.is_zero_approx():
				fail_test("%s would move a facial feature while blinking" % hero)
				break
			if points[vertex].y > 1.4:
				brow = maxf(brow, shift.length())
			else:
				mouth = maxf(mouth, shift.length())
		assert_eq(moving.keys(), [&"head"], hero)
		for eye in eyes:
			assert_true(eye.encloses(Rect2(-0.5, -0.5, 1, 1)), hero)
		assert_between(brow, 0.01, 0.07, "%s needs a moving brow or visor" % hero)
		if hero in ["Star Mage", "Sun Alchemist", "Storm Bard"]:
			assert_between(mouth, 0.01, 0.06, "%s needs a moving mouth" % hero)
		var hunter := CharacterLooks.dress_preview(preview, true, index)
		assert_eq(hunter.get_instance_shader_parameter(&"adventurer"), -1, hunter.mesh.resource_name)
