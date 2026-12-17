extends SceneTree

const Troll := preload("res://scenes/dawn/troll/troll.gd")
const Lamp := preload("res://scenes/dawn/troll/lantern.gd")
var camera := Camera3D.new()
var folder: String

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	seed(31)
	folder = OS.get_cmdline_user_args()[0]
	var pose := preload("res://modeling/crag/pose.gd").new()
	root.add_child(pose)
	var troll := pose.get_child(0) as Troll
	var lamp := troll.get_child(1) as Lamp
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_energy = 0.39
	var sun := DirectionalLight3D.new()
	camera.add_child(sun)
	sun.rotation_degrees = Vector3(-39, 39, 0)
	sun.shadow_enabled = true
	var clay := StandardMaterial3D.new()
	clay.albedo_color = Color("b8ad9e")
	for mesh: MeshInstance3D in troll.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = clay
	troll._flame.hide()
	lamp._beam.hide()
	var west := troll._sides[0]
	if folder.contains("09-") or folder.contains("10-") or folder.contains("19-") or folder.contains("20-"):
		var cutaway := ShaderMaterial.new()
		cutaway.shader = Shader.new()
		cutaway.shader.code = """
shader_type spatial;
void fragment() {
	if (round(COLOR.a * 100.0) == 53.0) discard;
	ALBEDO = COLOR.rgb;
}
"""
		troll._body.material_override = cutaway
		troll._head.material_override = cutaway
		await _view("roots", troll._head.global_position + Vector3.UP * 0.79, Vector3(1, 1, 2), 4.86)
		await _view("socket", troll._body.to_global(Vector3(0, 1.48, -1.3)), Vector3(-1, 0.3, -1), 3.25)
		await _view("hitch", troll._sack.global_position, Vector3(0.66, 0.85, -1), 2.26)
		await _view("cuff", west.forearm.to_global(Vector3.DOWN * 0.71), Vector3(-1, 0.74, 0.48), 1.92)
		await _view("belt", troll._body.to_global(Vector3(0.52, 0.23, 0.71)), Vector3(0.41, -0.3, 1), 2.46)
		await _view("collar", troll._body.to_global(Vector3(0.0, 1.16, 1.1)), Vector3(0.13, -0.46, 1), 3.28)
		troll.animate(0, 0, &"leap", 0.80)
		await _view("landing", Vector3(0, 0.58, 1.23), Vector3(0.81, 0.16, 1), 3.88)
		troll.animate(0, 0, &"idle", 0)
		troll._body.material_override = clay
		troll._head.material_override = clay
		troll.animate(0.8, 3.3, &"run", 0.8)
		await _view("stride", Vector3(0, 1.24, 0), Vector3(0.36, 0.1, 1), 3.34)
		troll.animate(0.8, 0, &"idle", 0)
		troll.animate(0, 0, &"stoop", 0.55)
		await _view("bow", troll._sack.global_position, Vector3(0.69, 0.07, -1), 3.78)
		troll._body.material_override = troll._surface
		await _view("lead", troll._sack.global_position, Vector3(0.36, 0.41, -1), 1.94)
		troll.set_captives(3)
		troll.animate(0.8, 0, &"stoop", 0.55)
		await _view("loaded", troll._sack.global_position, Vector3(0.36, 0.41, -1), 1.94)
		troll.set_captives(0)
		troll._body.material_override = clay
		troll.animate(0.8, 0, &"idle", 0)
		lamp.pose(0.0)
	await _view("palm", lamp.global_position, -lamp.global_basis.z + Vector3.DOWN * 0.64 - lamp.global_basis.x, 1.65)
	lamp.hide()
	troll._sack.hide()
	await _view("curl", west.hand.to_global(Lamp.GRIP), -lamp.global_basis.z + Vector3.DOWN * 0.64 - lamp.global_basis.x, 1.65)
	await _view("clay", Vector3(0, 2.45, 0.3), Vector3(1, 0.23, 2), 6.5)
	var east := troll._sides[1]
	await _view("ankle", east.foot.global_position + Vector3.UP * 0.41, Vector3(1, 0.05, 0.46), 1.94)
	east.foot.hide()
	await _view("quarter", east.foot.global_position + Vector3.UP * 0.41, Vector3(1, -0.3, 0.68), 1.94)
	east.foot.show()
	troll.animate(0, 0, &"roar", 0.56)
	await _view("throat", troll._jaw.global_position, Vector3(0.7, -0.55, 1), 2.7)
	troll.animate(0, 0, &"grab", 0.55)
	await _view("knees", Vector3(0, 0.69, 0), Vector3(-1, -0.38, 1), 3.8)
	var upper := [troll._head, west.arm, east.arm]
	for part: Node3D in upper:
		part.hide()
	sun.shadow_enabled = false
	await _view("flex", west.foot.global_position + Vector3.UP * 0.29, Vector3(-0.74, 0.04, 1), 1.9)
	var thigh := west.thigh as MeshInstance3D
	var trousers := thigh.mesh
	thigh.mesh = null
	await _view("calf", west.foot.global_position + Vector3.UP * 0.29, Vector3(-0.74, 0.04, 1), 1.9)
	thigh.mesh = trousers
	await _view("bend", east.foot.global_position + Vector3.UP * 0.29, Vector3(0.54, 0.04, 1), 1.9)
	sun.shadow_enabled = true
	for part: Node3D in upper:
		part.show()
	troll.animate(0, 0, &"idle", 0)
	await _view("brow", troll._head.global_position + Vector3.UP * 0.24, Vector3(0.37, 0.43, 1), 1.96)
	for part: Node3D in troll._body.get_children():
		part.hide()
	await _view("shell", troll._body.to_global(Vector3(0, 1.15, 0)), Vector3(1, 0.1, -1.6), 4.85)
	quit()

func _view(label: String, center: Vector3, direction: Vector3, size: float) -> void:
	camera.size = size
	camera.look_at_from_position(center + direction.normalized() * 12, center)
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_webp(folder.path_join(label + ".webp"), true, 0.95)
	if error != OK:
		quit(error)
