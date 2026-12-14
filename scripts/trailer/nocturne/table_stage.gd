extends Node3D

const Actor := preload("res://scripts/trailer/nocturne/table_actor.gd")
const LENGTH := 780
const FPS := 60.0
const MOON := Color("78bdff")
const WAX := Color("ff9c49")
const CHART := Vector3(0, 0.97, 1.4)
const FALLS := {Actor.BEAR: 9.02, Actor.ROGUE: 9.26, Actor.MAGE: 9.49}

var hall := preload("res://assets/castle/gathering.scn").instantiate() as Node3D
var camera := Camera3D.new()
var lens := CameraAttributesPractical.new()
var cast: Array[Actor]
var pieces: Dictionary[int, Node3D]
var fire: Array[OmniLight3D]
var spell: OmniLight3D
var touch: OmniLight3D
var frame := -36

func _ready() -> void:
	seed(8639)
	CastleAudio.music.stop()
	add_child(hall)
	for piece: Node3D in hall.get_children():
		if piece.name in [&"KingsTable", &"Miniature"] or piece.name.begins_with("Nimbus") and piece.position.z > 0.0:
			piece.position.y += 0.17
	var chart := MeshInstance3D.new()
	var vellum := StandardMaterial3D.new()
	vellum.albedo_texture = preload("res://scripts/trailer/nocturne/table_chart.svg")
	vellum.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	vellum.roughness = 1.0
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(1.34, 0.96)
	chart.mesh = sheet
	chart.material_override = vellum
	chart.position = Vector3(-0.04, 0.803, 1.55)
	add_child(chart)
	var material := Actor.finish()
	cast = [
		Actor.new(Actor.MAGE, Vector3(-0.77, 0.09, 0.34), 0.74, material),
		Actor.new(Actor.KNIGHT, Vector3(0.82, 0.12, 0.38), -0.74, material),
		Actor.new(Actor.BEAR, Vector3(1.94, 0.19, 0.85), -0.79, material),
		Actor.new(Actor.ROGUE, Vector3(-1.94, 0.04, 0.89), 0.77, material)
	]
	for actor in cast:
		add_child(actor.model)
	var foot := _tier(0.048, 0.051, 0.017, Color("cb8e43"))
	var inset := _tier(0.044, 0.044, 0.002, Color("702c21"))
	for role: int in [Actor.ROGUE, Actor.BEAR, Actor.KNIGHT, Actor.MAGE]:
		var pawn := Node3D.new()
		pawn.position = Vector3((pieces.size() - 1.5) * 0.19, 0.804, 2.013)
		pawn.rotation.y = -pawn.position.x * 0.8
		add_child(pawn)
		pieces[role] = pawn
		_place(pawn, foot, 0.009)
		_place(pawn, inset, 0.001)
		_figure(pawn, role, material)
	_light_chamber()
	_film(0.0)

func _tier(top: float, bottom: float, height: float, color: Color) -> CylinderMesh:
	var rim := CylinderMesh.new()
	rim.top_radius = top
	rim.bottom_radius = bottom
	rim.height = height
	var finish := StandardMaterial3D.new()
	finish.albedo_color = color
	finish.metallic = 0.49
	finish.roughness = 0.53
	rim.material = finish
	return rim

func _place(pawn: Node3D, rim: CylinderMesh, height: float) -> void:
	var tier := MeshInstance3D.new()
	tier.mesh = rim
	tier.position.y = height
	pawn.add_child(tier)

func _figure(pawn: Node3D, role: int, material: ShaderMaterial) -> void:
	var figure := Actor.new(role, Vector3.UP * 0.017, 0.0, material)
	figure.model.scale = Vector3.ONE * 0.073
	pawn.add_child(figure.model)
	var pose := WardrobePose.new()
	pose.outfit_index = role
	figure.rig.skeleton.add_child(pose)
	pose._process_modification_with_delta(0.0)
	pose.free()

func _topple(time: float) -> void:
	for role: int in FALLS:
		var pawn := pieces[role]
		var age: float = time - FALLS[role]
		var fall := clampf(age / 0.31, 0.0, 1.0)
		var bounce := maxf(0.0, age - 0.31)
		var angle := 1.63 * fall * fall - 0.14 * absf(sin(bounce * 31.0)) * exp(-bounce * 11.0)
		pawn.rotation.x = -angle
		pawn.position.y = 0.804 + 0.051 * sin(angle)
		pawn.position.z = 2.013 - 0.051 * (1.0 - cos(angle))

func _light_chamber() -> void:
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color("101733")
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("8696ce")
	air.ambient_light_energy = 0.095
	air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	air.tonemap_exposure = 0.85
	air.glow_enabled = true
	air.glow_intensity = 0.67
	air.ssao_enabled = true
	air.ssao_radius = 0.33
	air.ssao_intensity = 1.75
	air.fog_enabled = true
	air.fog_mode = Environment.FOG_MODE_DEPTH
	air.fog_depth_begin = 3.9
	air.fog_depth_end = 10.1
	air.fog_light_color = Color("354674")
	air.fog_density = 0.25
	camera.environment = air
	lens.dof_blur_far_enabled = true
	lens.dof_blur_near_enabled = true
	camera.attributes = lens
	add_child(camera)
	_light(Vector3(-0.36, 3.13, 2.61), Color("ffcb94"), 1.89, 5.2).shadow_enabled = true
	_light(Vector3(0, 3.13, -1.32), MOON, 6.35, 5.7).light_cull_mask = 1
	_light(Vector3(0.18, 1.98, 1.28), Color("ffcc94"), 0.62, 2.24).light_cull_mask = 1
	spell = _light(CHART + Vector3.UP * 0.22, Color("59ddff"), 0.28, 1.64)
	touch = _light(Vector3(-0.444, 0.916, 1.44), Color("57f7ff"), 0.0, 0.56)
	for side in [-1, 1]:
		_light(Vector3(2.64 * side, 2.62, -0.3), MOON, 3.61, 3.8).light_cull_mask = 1
		fire.append(_light(Vector3(1.2 * side, 1.26, 1.68), WAX, 0.38, 2.48))
		_light(Vector3(2.03 * side, 2.52, -2.34), WAX, 0.44, 2.06)
		_light(Vector3(3.91 * side, 2.46, -1.23), WAX, 0.57, 2.86)
		_light(Vector3(5.74 * side, 2.74, -0.48), WAX, 0.48, 2.63)

func _light(point: Vector3, hue: Color, strength: float, radius: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = point
	lamp.light_color = hue
	lamp.light_energy = strength
	lamp.omni_range = radius
	add_child(lamp)
	return lamp

func _process(_delta: float) -> void:
	if frame == 0:
		print("FILM_IN ", Engine.get_process_frames())
	if frame == LENGTH:
		set_process(false)
		await CastleAudio.shutdown()
		get_tree().quit()
		return
	_film(maxi(frame, 0) / FPS)
	frame += 1

func _film(time: float) -> void:
	_topple(time)
	for actor in cast:
		actor.perform(time)
	for index in fire.size():
		var phase := time * 6.1 + index * 5.32
		fire[index].light_energy = 0.38 + 0.046 * sin(phase) + 0.024 * sin(phase * 2.11)
	$CouncilChamber/Miniature.rotation.y = -0.25
	touch.light_energy = 0.061 * (smoothstep(2.78, 2.94, time) - smoothstep(2.94, 3.38, time))
	spell.light_energy = 0.17 + 0.44 * (smoothstep(2.89, 3.08, time) - smoothstep(3.12, 3.74, time))
	if time < 1.6:
		var glide := 1.0 - pow(1.0 - time / 2.0, 2)
		_shot(Vector3(-0.66, 2.64, 6.87).lerp(Vector3(0.14, 1.54, 5.78), glide), Vector3(0, 1.41, 0.78), 30.0, 0.65, 0.036)
	elif time < 2.45:
		var move := time - 1.6
		_shot(Vector3(1.45 - 0.16 * move, 1.6 - 0.06 * move, 1.97 - 0.09 * move), Vector3(-0.34, 1.43 - 0.07 * move, 0.57), 31.0, 0.26, 0.11)
	elif time < 3.55:
		var move := time - 2.45
		_shot(Vector3(-0.70 + 0.36 * move, 2.21 - 0.33 * move, 2.66 - 0.06 * move), Vector3(-0.16, 0.96, 1.51), 34.0, 0.25, 0.05)
	elif time < 5.95:
		var move := (time - 3.55) / 2.4
		_shot(Vector3(-1.41 + 0.31 * move, 1.65 - 0.17 * move, 2.11 - 0.39 * move), Vector3(0.31, 1.46 + 0.06 * move, 0.47), 29.0 - 4.0 * move, 0.22, 0.12)
	elif time < 7.65:
		var move := smoothstep(5.95, 7.49, time)
		_shot(Vector3(1.12 - 0.24 * move, 1.38 - 0.035 * move, 1.69 - 0.16 * move), Vector3(-0.28, 1.51 + 0.07 * move, 0.38), 25.0, 0.16, 0.093)
	elif time < 9.0:
		var dolly := smoothstep(8.35, 9.09, time)
		_shot(Vector3(-0.06, 1.28, 2.76).lerp(Vector3(-0.121, 0.959, 2.235), dolly), Vector3(-0.095 * dolly, 0.886 + 0.041 * dolly, 1.988), 32.0, 0.092, 0.16)
	elif time < 10.15:
		var lift := smoothstep(8.86, 10.26, time)
		_shot(Vector3(-0.06 + 0.08 * lift, 1.3 + 0.30 * lift, 2.72 - 0.34 * lift), Vector3(0, 0.872, 1.935), 32.0, 0.092, 0.16)
	elif time < 11.46:
		var move := (time - 10.15) / 1.31
		_shot(Vector3(1.19 - 0.21 * move, 1.51, 2.28 - 0.39 * move), Vector3(-0.27, 1.41 + 0.1 * move, 0.55), 31.0 - 3.0 * move, 0.21, 0.079)
	else:
		var move := (time - 11.46) / 1.54
		_shot(Vector3(-0.9 + 0.035 * move, 1.53, 1.77 - 0.058 * move), Vector3(0.29, 1.56, 0.48), 24.0, 0.17, 0.09)

func _shot(eye: Vector3, target: Vector3, angle: float, depth: float, blur: float) -> void:
	camera.position = eye
	camera.look_at(target)
	camera.fov = angle
	var focus := eye.distance_to(target)
	lens.dof_blur_far_distance = focus + depth
	lens.dof_blur_far_transition = 1.18
	lens.dof_blur_near_distance = focus - depth
	lens.dof_blur_near_transition = 0.95
	lens.dof_blur_amount = blur
