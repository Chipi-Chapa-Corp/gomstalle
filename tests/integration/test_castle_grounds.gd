extends GutTest

var scenery := Node3D.new()
var grounds: Node3D

func before_all() -> void:
	add_child(scenery)
	var cloister := Node3D.new()
	cloister.name = "Cloister"
	scenery.add_child(cloister)
	preload("res://scenes/world/grounds.gd").install(scenery)
	grounds = cloister.get_node("Grounds")

func after_all() -> void:
	scenery.free()

func test_exterior_is_visual_only_and_lights_fade() -> void:
	assert_true(grounds.find_children("*", "CollisionObject3D", true, false).is_empty())
	assert_true(grounds.find_children("*", "NavigationRegion3D", true, false).is_empty())
	var lights := grounds.find_children("*", "OmniLight3D", true, false)
	assert_false(lights.is_empty())
	for light: OmniLight3D in lights:
		assert_false(light.shadow_enabled, light.name)
		assert_true(light.distance_fade_enabled, light.name)
		assert_eq(light.light_bake_mode, Light3D.BAKE_DISABLED, light.name)

func test_unmasked_geometry_stays_below_the_camera_sightline() -> void:
	var player := preload("res://scenes/player/scene.tscn").instantiate()
	var offset: Vector3 = player.get_node("Camera3D").position
	player.free()
	var pitch := offset.y / Vector2(offset.x, offset.z).length()
	var batches := grounds.find_children("*", "MeshInstance3D", true, false)
	assert_false(batches.is_empty())
	for batch: MeshInstance3D in batches:
		assert_eq(batch.mesh.get_surface_count(), 1, batch.name)
		assert_eq(batch.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, batch.name)
		var material := batch.get_active_material(0) as ShaderMaterial
		if material.shader == preload("res://assets/castle/tracery/enamel.gdshader"):
			continue
		var bounds := batch.global_transform * batch.get_aabb()
		if bounds.end.y < 0:
			continue
		var footprint := Rect2(bounds.position.x, bounds.position.z, bounds.size.x, bounds.size.z)
		var reach := footprint.grow(bounds.end.y / pitch)
		var vertices: PackedVector3Array = batch.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		vertices = batch.global_transform * vertices
		for room in CastleDressing.ROOM_BOUNDS:
			if not reach.intersects(room):
				continue
			for vertex in vertices:
				var location := Vector2(vertex.x, vertex.z)
				var nearest := location.clamp(room.position, room.end)
				if location.distance_to(nearest) * pitch < vertex.y:
					fail_test("%s can obscure a player at %s" % [batch.name, nearest])
					return
