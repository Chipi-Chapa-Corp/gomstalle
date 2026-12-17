extends "res://scripts/art/capture_model.gd"

var model: Node3D
var output: String
var materials: Dictionary[MeshInstance3D, Material]

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	output = args[0]
	_setup_studio()
	studio.size = Vector2i(832, 720)
	studio.transparent_bg = false
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("26323c")
	seed(31)
	model = load(args[1]).new()
	studio.add_child(model)
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		materials[part] = part.material_override
	await call(args[2])
	await root.get_node("CastleAudio").shutdown()
	quit()

func shot(label: String, center: Vector3, size: float, direction: Vector3, meshes: Array, mode := "", cut := "") -> void:
	for part in materials:
		part.visible = part.name in meshes or (part.name == &"Breast" and (&"Head" in meshes or &"Shanks" in meshes))
		part.layers = 1 if part.name in meshes else 2
		part.material_override = materials[part]
		if mode or cut:
			var surface := ShaderMaterial.new()
			surface.shader = Shader.new()
			surface.shader.code = "shader_type spatial; render_mode cull_disabled%s; varying vec3 p; void vertex(){p = VERTEX;} void fragment(){%s ALBEDO=%s;}" % [
				",wireframe,unshaded" if mode == "wire" else "", cut, "vec3(0.65)" if mode else "COLOR.rgb"]
			part.material_override = surface
	camera.cull_mask = 1
	camera.size = size
	camera.near = size * .01
	camera.far = size * 10
	var up := Vector3.FORWARD if direction.abs() == Vector3.UP else Vector3.UP
	camera.look_at_from_position(center + direction.normalized() * size * 4, center, up)
	studio.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var path := output.path_join(label + ".webp")
	assert(not FileAccess.file_exists(path))
	assert(studio.get_texture().get_image().save_webp(path, true, 0.96) == OK)

func trunk() -> void:
	var base := Vector3(-.2,0,-.045)
	var tree := [&"Rowan"]
	await shot("a1", base, 1.49, Vector3.DOWN, tree, "wire")
	await shot("a2", base, 1.49, Vector3.UP, tree, "clay", "if(p.y>.42) discard;")
	await shot("a3", Vector3(-.34,1.98,0), .63, Vector3(.66,1,-1), tree)
	await shot("a3w", Vector3(-.40,2.14,-.03), .34, Vector3(.66,1,-1), tree, "wire")
	await shot("a4", Vector3(-.21,1.49,0), 1.21, Vector3.BACK, tree, "clay", "if(p.z>0.) discard;")
	await shot("a4w", Vector3(-.18,1.84,0), .44, Vector3(.2,-.35,1), tree, "wire")
	await shot("a5", Vector3(-.38,1.54,-.12), .55, Vector3(-.35,.8,-1), tree)
	await shot("a6", Vector3(.02,1.16,.14), .55, Vector3(.8,.85,1), tree)
	await shot("a7", Vector3(.34,2.00,.04), .32, Vector3(1,.82,.39), tree)
	await shot("a7w", Vector3(.34,2.00,.04), .32, Vector3(1,.82,.39), tree, "wire")

func dressing() -> void:
	var tree := [&"Rowan"]
	await shot("d3", Vector3(-.36,1.24,.12), .78, Vector3(-.65,.22,1), tree)
	await shot("d3b", Vector3(-.36,1.24,.12), .68, Vector3(.45,.05,1), tree)
	await shot("d4", Vector3(-.36,1.22,.12), .74, Vector3(-.72,-.52,1), tree)
	await shot("d5", Vector3(-.02,1.94,.02), .68, Vector3(.15,.48,1), tree)
	await shot("d5b", Vector3(-.02,1.94,.02), .68, Vector3(-.15,.42,-1), tree)
	await shot("d6", Vector3(.02,1.16,.15), .56, Vector3(.65,.45,1), tree)
	await shot("d7", Vector3(-.30,.18,.12), .62, Vector3(-.68,.28,1), tree)

func brackets_isolated() -> void:
	var tree := [&"Rowan"]
	await shot("d1", Vector3(-.38,1.24,.12), .72, Vector3(-.65,.35,1), tree)
	await shot("d2", Vector3(-.38,1.24,.12), .72, Vector3(.65,-.45,-1), tree)

func compare_shot() -> void:
	var tree := [&"Rowan", &"Breast", &"Head"]
	var tag := OS.get_cmdline_user_args()[3]
	await shot(tag + "_front", Vector3(-.15,1.28,0), 2.95, Vector3.BACK, tree)
	await shot(tag + "_fl", Vector3(-.15,1.28,0), 2.95, Vector3(-.72,.15,1), tree)

func feet() -> void:
	var all_n := [&"Rowan", &"Shanks"]
	var center := Vector3(0.0, 1.98, 0.0)
	await shot("f1_front", center, .36, Vector3(0.0, 0.22, 1.0), all_n)
	await shot("f2_back", center, .36, Vector3(0.0, 0.22, -1.0), all_n)
	await shot("f3_right", center, .34, Vector3(1.0, 0.14, 0.12), all_n)
	await shot("f4_left", center, .34, Vector3(-1.0, 0.14, 0.12), all_n)
	await shot("f5_low", center, .36, Vector3(0.18, -0.58, 1.0), all_n)
	await shot("f6_rear_low", center, .36, Vector3(-0.18, -0.58, -1.0), all_n)
	await shot("f6b_rear_west", Vector3(-0.06, 1.97, -0.02), .28, Vector3(0.72, -0.18, -1.0), all_n)
	# Max breathing stretch pose check (_breast.scale.y = 1.041) from matching front, back, and side angles
	var breast := model.find_child("Breast", true, false) as Node3D
	if breast:
		breast.scale.y = 1.041
	await shot("f7_breath_front", center, .36, Vector3(0.0, 0.22, 1.0), all_n)
	await shot("f7_breath_back", center, .36, Vector3(0.0, 0.22, -1.0), all_n)
	await shot("f7_breath_side", center, .34, Vector3(1.0, 0.14, 0.12), all_n)

func feet_isolated() -> void:
	var isolated := [&"Rowan", &"Shanks"]
	var center := Vector3(0.0, 1.99, 0.0)
	await shot("fi1_top", center, .32, Vector3(0.0, 1.0, 0.25), isolated)
	await shot("fi2_under", center, .32, Vector3(0.0, -1.0, 0.22), isolated)
	await shot("fi3_endon_e", center, .30, Vector3(1.0, 0.08, 0.0), isolated)
	await shot("fi4_endon_w", center, .30, Vector3(-1.0, 0.08, 0.0), isolated)
	await shot("fi5_rear", center, .32, Vector3(0.0, 0.18, -1.0), isolated)

func body() -> void:
	var parts := [&"Rowan", &"Breast"]
	var center := Vector3(0.0, 2.21, -0.02)
	await shot("b1_front", center, .72, Vector3(0.0, 0.08, 1.0), parts)
	await shot("b2_back", center, .72, Vector3(0.0, 0.10, -1.0), parts)
	await shot("b3_right", Vector3(0.0, 2.20, -0.05), .74, Vector3(1.0, 0.06, 0.05), parts)
	await shot("b4_left", Vector3(0.0, 2.20, -0.05), .74, Vector3(-1.0, 0.06, 0.05), parts)
	await shot("b4b_left_clear", Vector3(-0.04, 2.18, -0.05), .72, Vector3(-0.88, 0.12, 0.46), parts)
	await shot("b5_low_front", Vector3(0.0, 2.12, 0.02), .62, Vector3(0.32, -0.45, 1.0), parts)
	await shot("b6_under_tail", Vector3(0.0, 2.04, -0.14), .58, Vector3(0.28, -0.52, -1.0), parts)
	await shot("b7_top", Vector3(0.0, 2.24, -0.04), .66, Vector3(0.0, 1.0, 0.22), parts)
	await shot("b8_rear_seam", Vector3(0.0, 2.08, -0.18), .44, Vector3(0.24, 0.08, -1.0), parts)
	await shot("b10_clay_right", Vector3(0.0, 2.20, -0.05), .72, Vector3(0.85, 0.18, 0.52), parts, "clay")
	await shot("b11_clay_flank_r", Vector3(0.08, 2.18, 0.06), .42, Vector3(0.88, -0.08, 0.48), parts, "clay")
	await shot("b12_clay_flank_l", Vector3(-0.08, 2.18, 0.06), .42, Vector3(-0.88, -0.08, 0.48), parts, "clay")
	await shot("b13_section_roots", Vector3(0.0, 2.20, -0.04), .68, Vector3(1.0, 0.06, 0.12), [&"Breast"], "clay", "if(p.x>0.0) discard;")
	await shot("b14_section_wing", Vector3(0.12, 2.20, -0.08), .52, Vector3(0.15, 0.10, -1.0), [&"Breast"], "clay", "if(p.z<-0.06) discard;")
	var breast := model.find_child("Breast", true, false) as Node3D
	if breast:
		breast.scale.y = 1.041
	await shot("b9_breath_side", Vector3(0.0, 2.18, -0.06), .72, Vector3(1.0, 0.04, 0.06), parts)

func body_exploded() -> void:
	var parts := [&"Breast"]
	await shot("bi1_exploded_front", Vector3(0.0, 2.22, -0.04), 1.05, Vector3(0.18, 0.14, 1.0), parts)
	await shot("bi2_exploded_back", Vector3(0.0, 2.22, -0.04), 1.05, Vector3(-0.22, 0.14, -1.0), parts)
	await shot("bi3_tail_side", Vector3(0.0, 1.98, -0.34), .48, Vector3(0.88, 0.18, -0.45), parts)

func head() -> void:
	var all_n := [&"Rowan", &"Breast", &"Head"]
	var c_head := Vector3(0.0, 2.52, 0.03)
	await shot("h1_front", c_head, .54, Vector3(0.0, 0.04, 1.0), all_n)
	await shot("h2_fl", c_head, .54, Vector3(-0.58, 0.08, 0.82), all_n)
	await shot("h3_fr", c_head, .54, Vector3(0.58, 0.08, 0.82), all_n)
	await shot("h4_right", c_head, .54, Vector3(1.0, 0.04, 0.04), all_n)
	await shot("h5_left", c_head, .54, Vector3(-1.0, 0.04, 0.04), all_n)
	await shot("h6_back", c_head, .54, Vector3(0.0, 0.06, -1.0), all_n)
	await shot("h7_top", Vector3(0.0, 2.54, 0.03), .54, Vector3(0.0, 1.0, 0.20), all_n)
	await shot("h8_below", Vector3(0.0, 2.48, 0.06), .52, Vector3(0.16, -0.78, 0.65), all_n)
	await shot("h9_grazing", Vector3(0.0, 2.52, 0.08), .44, Vector3(0.92, -0.06, 0.38), all_n)
	await shot("h10_owl_front", Vector3(0.0, 2.34, 0.02), .88, Vector3(0.0, 0.06, 1.0), all_n)
	await shot("h11_owl_side", Vector3(0.0, 2.34, -0.04), .92, Vector3(1.0, 0.04, 0.04), all_n)
	await shot("h12_clay_front", c_head, .52, Vector3(0.32, 0.12, 0.94), [&"Breast", &"Head"], "clay")
	await shot("h13_section", Vector3(0.0, 2.51, 0.03), .52, Vector3(1.0, 0.04, 0.12), [&"Breast", &"Head"], "clay", "if(p.x>0.0) discard;")

func head_isolated() -> void:
	var h_only := [&"Head"]
	var c := Vector3(0.0, 2.51, 0.12)
	await shot("hi1_front", c, .44, Vector3(0.0, 0.04, 1.0), h_only)
	await shot("hi2_grazing", c, .44, Vector3(0.90, -0.04, 0.42), h_only)
	await shot("hi3_below", c, .44, Vector3(0.15, -0.82, 0.56), h_only)
	await shot("hi4_back", c, .44, Vector3(0.24, 0.08, -1.0), h_only)

func head_motion() -> void:
	var all_n := [&"Rowan", &"Breast", &"Head"]
	var c := Vector3(0.0, 2.48, 0.01)
	var breast := model.find_child("Breast", true, false) as Node3D
	var hd := model.find_child("Head", true, false) as MeshInstance3D
	# Intermediate & extreme yaw, pitch, roll, blink, and combined max-breath + extreme turn/tilt checks!
	hd.rotation = Vector3(0.13, 1.15, 0.08)
	await shot("hm1_yaw_mid", c, .64, Vector3(0.65, 0.06, 0.76), all_n)
	hd.rotation = Vector3(0.13, 2.32, 0.12)
	await shot("hm2_yaw_max_e", c, .66, Vector3(0.60, 0.08, -0.80), all_n)
	hd.rotation = Vector3(0.13, -2.32, -0.12)
	await shot("hm3_yaw_max_w", c, .66, Vector3(-0.60, 0.08, -0.80), all_n)
	hd.rotation = Vector3(-0.50, 0.0, 0.0)
	await shot("hm4_pitch_up", c, .62, Vector3(0.92, -0.10, 0.38), all_n)
	hd.rotation = Vector3(0.39, 0.0, 0.0)
	await shot("hm5_pitch_down", c, .62, Vector3(0.92, -0.08, 0.38), all_n)
	hd.rotation = Vector3(0.39, 1.65, 0.15)
	if breast:
		breast.scale.y = 1.041
	await shot("hm6_extreme_combo", c, .66, Vector3(0.88, 0.04, 0.46), all_n)
	if breast:
		breast.scale.y = 1.0
	hd.rotation = Vector3(0.0, 0.0, 0.0)
	hd.set_instance_shader_parameter(&"blink", 0.55)
	await shot("hm7_blink_half", Vector3(0.0, 2.52, 0.03), .48, Vector3(0.0, 0.04, 1.0), all_n)
	hd.set_instance_shader_parameter(&"blink", 1.0)
	await shot("hm8_blink_shut", Vector3(0.0, 2.52, 0.03), .48, Vector3(0.0, 0.04, 1.0), all_n)
