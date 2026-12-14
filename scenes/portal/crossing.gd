extends SubViewport

var eye := Camera3D.new()

func _init() -> void:
	own_world_3d = true
	disable_3d = false
	handle_input_locally = false
	gui_disable_input = true
	render_target_update_mode = UPDATE_WHEN_VISIBLE
	screen_space_aa = SCREEN_SPACE_AA_FXAA
	var dusk := Environment.new()
	dusk.background_mode = Environment.BG_SKY
	dusk.sky = Sky.new()
	var twilight := ShaderMaterial.new()
	twilight.shader = preload("res://scenes/portal/twilight.gdshader")
	dusk.sky.sky_material = twilight
	dusk.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	dusk.ambient_light_color = Color("83b9e8")
	dusk.ambient_light_energy = 0.62
	dusk.fog_enabled = true
	dusk.fog_light_color = Color("35819a")
	dusk.fog_density = 0.018
	dusk.fog_sky_affect = 0.1
	eye.environment = dusk
	add_child(eye)
	var moon := DirectionalLight3D.new()
	moon.rotation = Vector3(-0.16, 3.08, 0)
	moon.light_color = Color("a4ddff")
	moon.light_energy = 0.67
	add_child(moon)
	add_child(preload("res://assets/castle/grounds/crossing.scn").instantiate())
	var grounds := preload("res://assets/castle/grounds/grounds.scn").instantiate()
	for item in grounds.get_children():
		if item.name.begins_with("GateBelfries") or item.name == &"Causeway":
			item.owner = null
			grounds.remove_child(item)
			item.position += Vector3(-4.3, -1.75, -4.5)
			if item.name == &"Causeway":
				twilight.set_shader_parameter(&"clouds", item.get_active_material(0).get_shader_parameter(&"clouds"))
			add_child(item)
	grounds.free()

func follow(camera: Camera3D, gate: Node3D) -> void:
	var window := camera.get_viewport().get_visible_rect().size
	var resolution := Vector2i((window * minf(1.0, 1440.0 / window.x)).round())
	if size != resolution:
		size = resolution
	var view := gate.global_transform.affine_inverse() * camera.get_camera_transform()
	view.origin.y += 1.94
	if view.origin.z < 0:
		view = view.rotated(Vector3.UP, PI)
	eye.transform = view.orthonormalized()
	eye.keep_aspect = camera.keep_aspect
	eye.fov = camera.fov
	eye.near = 0.04
