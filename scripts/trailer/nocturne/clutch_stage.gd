extends Node3D

const Actor := preload("res://scripts/trailer/nocturne/clutch_actor.gd")
const Art := preload("res://theme/castle/hud_art.gd")
const FRAMES := 1425
var rim_contact: Vector3
const EXIT := Vector3(0, 0.102, -4.7)
const VAULT := Vector3(-1.29, 1.19, 2.03)
const CHASE := [
	Vector3(5, -1.72, -3.4), Vector3(5.48, -1.94, -1.61), Vector3(5.88, -1.22, -0.54),
	Vector3(6.54, 1.39, 0.94), Vector3(7.23, 1.99, 3.82), Vector3(7.75, 1.58, 5.94),
	Vector3(8.15, 1.22, 7.12), Vector3(8.48, 0.19, 7.42), Vector3(8.65, 0, 7.42)
]
const HUNT := [
	Vector3(5, -2.97, -5.38), Vector3(5.65, -2.56, -2.58), Vector3(6.1, -1.17, -1.21),
	Vector3(6.66, 0.42, 0.05), Vector3(7.2, 1.16, 1.64), Vector3(7.8, 1.09, 3.52),
	Vector3(8.39, 0.04, 4.65), Vector3(8.9, -0.53, 4.44)
]
const SNEAK := [
	Vector3(14.23, 0, 7.42), Vector3(14.93, -0.72, 7.46), Vector3(15.83, -1.86, 7.4),
	Vector3(16.65, -2.67, 6.91), Vector3(17.42, -2.76, 6.01)
]
const FLIGHT := [
	Vector3(18, -2.76, 6.01), Vector3(18.37, -2.38, 4.78), Vector3(18.79, -1.35, 3.06),
	Vector3(19.17, -1.28, 1.61), Vector3(19.55, -1.05, 0.15)
]
const BREAKAWAY := [
	Vector3(20.03, -1.05, 0.73), Vector3(20.27, -0.99, -0.11), Vector3(20.78, -0.08, -1.68),
	Vector3(21.2, 0.12, -2.88), Vector3(21.84, 0, -4.7), Vector3(22.2, 0, -6.24),
	Vector3(23.8, 0.12, -12.98)
]
const FOLLOW := [
	Vector3(18.08, 1.48, 6.49), Vector3(18.63, 1.12, 4.21), Vector3(19.29, 0.69, 1.62)
]
const LUNGE := [
	Vector3(20.01, 0.81, 1.94), Vector3(20.38, 0.43, 0.68), Vector3(20.78, -0.68, -0.46),
	Vector3(21.17, -0.83, -1.67), Vector3(21.56, -0.57, -2.96), Vector3(21.92, -0.24, -4.03),
	Vector3(22.21, -0.35, -4.16), Vector3(22.83, -0.61, -3.93)
]

var knight := Actor.new(false)
var fiend := Actor.new(true)
var escaped := Actor.new(false)
var foley := preload("res://scripts/trailer/nocturne/clutch_foley.gd").new()
var camera := Camera3D.new()
var lens := CameraAttributesPractical.new()
var portal := preload("res://scenes/portal/scene.tscn").instantiate() as PortalVisual
var hud := CanvasLayer.new()
var dial := Art.title("", 31, CastleTheme.DANGER)
var status := Art.title("", 21)
var stamina := Art.gauge(178)
var ability := CastleHud.Action.new()
var cover := preload("res://assets/castle/cover/stores.scn").instantiate()
var key: OmniLight3D
var rim: OmniLight3D
var fire: OmniLight3D
var flash: OmniLight3D
var moon: OmniLight3D
var sky := Environment.new()
var frame := -32
var proofs := OS.get_environment("CLUTCH_PROOFS").split(",", false)

func _ready() -> void:
	seed(7819)
	CastleAudio.music.stop()
	CastleAudio.set_physics_process(false)
	CastleAudio.ambience.volume_db = -22.0
	add_child(camera)
	camera.near = 0.045
	camera.far = 64
	camera.attributes = lens
	camera.make_current()
	_library()
	_lighting()
	_interface()
	add_child(knight)
	add_child(fiend)
	add_child(foley)
	add_child(portal)
	portal.position = EXIT
	portal.set_diameter(4.7)
	portal.set_process(false)
	portal.face_viewer(Vector3.BACK)
	if portal.crossing:
		portal.crossing.add_child(escaped)
	else:
		add_child(escaped)
	escaped.hide()
	_direct(0.0)
	if not proofs.is_empty():
		set_process(false)
		_prints.call_deferred()

func _prints() -> void:
	for index in 12:
		await RenderingServer.frame_post_draw
	for proof in proofs:
		for index in 5:
			_direct(proof.to_float())
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(OS.get_environment("CLUTCH_DIR") + "/" + proof + ".jpg", 0.96)
	await CastleAudio.shutdown()
	get_tree().quit()

func _process(_delta: float) -> void:
	if frame == 0:
		print("FILM_IN ", Engine.get_process_frames())
	if frame >= 0:
		_direct(frame / 60.0)
		foley.follow(frame / 60.0, knight)
	if frame == FRAMES + 3:
		set_process(false)
		await CastleAudio.shutdown()
		get_tree().quit()
	frame += 1

func _library() -> void:
	var hall := preload("res://assets/castle/midnight_library/midnight_library.glb").instantiate()
	hall.scale = Vector3(1.33, 1.13, 1.43)
	add_child(hall)
	preload("res://assets/castle/midnight_library/afterhours.gd").install(hall)
	_prop("Gilding", Vector3(-0.408, 0.04, 6.185), 0.039, 1.02)
	for body in $Gilding.find_children("*", "CollisionShape3D", true, false):
		var shape := body.shape as BoxShape3D
		if shape and shape.size.y > 1.2:
			rim_contact = body.to_global(Vector3(-0.22, shape.size.y * 0.5, shape.size.z * 0.5))
	assert(rim_contact.y > 1.3)
	_prop("Cartography", Vector3(-0.98, 0.04, 1.63), -0.07)
	_prop("LettersOfPassage", Vector3(-4.83, 0.04, 4.42), -0.55)
	_prop("Valet", Vector3(3.43, 0.04, 9.16), -0.21)
	_prop("Cellarmaster", Vector3(3.31, 0.04, 1.04), -0.51)
	_prop("Bindings", Vector3(-4.6, 0.04, 9.46), 0.23)
	_prop("CoachmansToll", Vector3(3.96, 0.04, -6.93), 0.58)
	cover.free()

func _prop(title: String, location: Vector3, yaw: float, size := 1.0) -> void:
	var prop: Node3D = cover.get_node(title).duplicate()
	prop.position = location
	prop.rotation.y = yaw
	prop.scale = Vector3.ONE * size
	add_child(prop)

func _lighting() -> void:
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("10192f")
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("869ccd")
	sky.ambient_light_energy = 0.23
	sky.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	sky.tonemap_exposure = 1.07
	sky.adjustment_enabled = true
	sky.adjustment_contrast = 1.08
	sky.adjustment_saturation = 1.05
	sky.glow_enabled = true
	sky.glow_intensity = 0.76
	sky.glow_bloom = 0.034
	sky.glow_hdr_threshold = 1.13
	sky.ssao_enabled = true
	sky.ssao_radius = 0.75
	sky.ssao_intensity = 2.9
	sky.ssao_light_affect = 0.59
	sky.volumetric_fog_enabled = true
	sky.volumetric_fog_density = 0.009
	sky.volumetric_fog_albedo = Color("93acca")
	sky.volumetric_fog_emission = Color("17274d")
	sky.volumetric_fog_emission_energy = 0.29
	sky.volumetric_fog_ambient_inject = 0.17
	sky.volumetric_fog_length = 29
	sky.volumetric_fog_temporal_reprojection_enabled = false
	RenderingServer.environment_set_volumetric_fog_volume_size(192, 128)
	RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
	RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_HIGH, true)
	var world := WorldEnvironment.new()
	world.environment = sky
	add_child(world)
	var window := SpotLight3D.new()
	add_child(window)
	window.position = Vector3(0, 7.6, -14.83)
	window.look_at(Vector3(1, 0, 4.6))
	window.spot_range = 33.0
	window.spot_angle = 33
	window.spot_attenuation = 0.65
	window.light_color = Color("78baff")
	window.light_energy = 14
	window.light_volumetric_fog_energy = 2.3
	window.light_projector = preload("res://assets/castle/midnight_library/moon_window.png")
	window.shadow_enabled = true
	for side in [-1, 1]:
		for depth in [-9, 0, 8]:
			_light(Vector3(side * 7.6, 5.7, depth), Color("ffa054"), 1.93, 7.8)
	_light(Vector3(-3.58, 2, 4.26), Color("ff9c54"), 1.31, 4.8)
	_light(Vector3(3.48, 1.79, 0.36), Color("ffa851"), 1.6, 5.7)
	_light(Vector3(3.33, 1.7, 8.19), Color("ff9e4f"), 1.3, 5.5)
	_light(Vector3(-2.87, 5.5, 6.3), Color("73b6ff"), 3.5, 11.6, true)
	moon = _light(Vector3(2.42, 5.78, -1.47), Color("99baff"), 4.4, 11.8, true)
	_light(Vector3(-1.4, 3.6, -9.43), Color("60cef8"), 2.8, 9.4)
	key = _light(Vector3.ZERO, Color("ffac56"), 1.38, 4.8)
	key.light_cull_mask = 4
	rim = _light(Vector3.ZERO, Color("4ab8ff"), 3.25, 4.2)
	rim.light_cull_mask = 4
	fire = _light(Vector3.ZERO, Color("ff5424"), 2.59, 3.6)
	flash = _light(EXIT + Vector3(0, 1.62, 0.68), Color("71ffeb"), 0.0, 6.5)
	flash.light_volumetric_fog_energy = 2.1

func _light(location: Vector3, color: Color, energy: float, radius: float, shadows := false) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = location
	light.light_color = color
	light.light_energy = energy
	light.omni_range = radius
	light.omni_attenuation = 1.09
	light.light_volumetric_fog_energy = 0.21 if shadows else 0.064
	light.light_size = 0.16
	light.shadow_enabled = shadows
	add_child(light)
	return light

func _interface() -> void:
	add_child(hud)
	var clock := MarginContainer.new()
	clock.position.x = 870
	clock.add_child(CastleTheme.image(Art.DIAL, Vector2(180, 68)))
	hud.add_child(clock)
	var countdown := CastleTheme.row(clock, 5)
	countdown.alignment = BoxContainer.ALIGNMENT_CENTER
	countdown.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	countdown.custom_minimum_size.y = 48
	countdown.add_child(CastleTheme.image(Art.icon(Art.Icon.HOURGLASS), Vector2(27, 27)))
	countdown.add_child(dial)
	status.position = Vector2(780, 67)
	status.custom_minimum_size.x = 360
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(status)
	var controls := HBoxContainer.new()
	controls.position = Vector2(1494, 965)
	controls.add_theme_constant_override("separation", 13)
	hud.add_child(controls)
	var endurance := CastleTheme.column(controls, 0)
	endurance.size_flags_vertical = Control.SIZE_SHRINK_END
	var row := CastleTheme.row(endurance, 7)
	row.add_child(CastleTheme.image(Art.icon(Art.Icon.SPRINT), Vector2(46, 46)))
	row.add_child(Art.title(tr("Sprint"), 18))
	row.add_child(Art.key(tr("Shift")))
	endurance.add_child(stamina)
	var duck := CastleHud.Action.new()
	duck.bind(Art.Icon.CROUCH, tr("C"), tr("Crouch"))
	controls.add_child(duck)
	controls.add_child(ability)

func _path(points: Array, time: float) -> Vector3:
	var index := 0
	while index < points.size() - 2 and time > points[index + 1].x:
		index += 1
	var start: Vector3 = points[index]
	var end: Vector3 = points[index + 1]
	var before: Vector3 = points[maxi(index - 1, 0)]
	var after: Vector3 = points[mini(index + 2, points.size() - 1)]
	var weight := clampf(inverse_lerp(start.x, end.x, time), 0.0, 1.0)
	var point := start.cubic_interpolate_in_time(end, before, after, weight, end.x - start.x, before.x - start.x, after.x - start.x)
	return Vector3(point.y, 0.04 + 0.07 * (1.0 - smoothstep(-2.0, -1.59, point.z)), point.z)

func _move(actor: Node3D, points: Array, time: float) -> void:
	actor.position = _path(points, time)
	var heading := _path(points, time + 0.14) - _path(points, time - 0.14)
	actor.rotation.y = atan2(heading.x, heading.z)

func _direct(time: float) -> void:
	hud.visible = time >= 5.0 and time < 9.0
	if hud.visible:
		var concealed := time > 8.42
		dial.text = "0:%02d" % ceili(24.0 - time)
		status.text = tr("Concealed") if concealed else tr("Spotted")
		status.self_modulate = CastleTheme.MINT if concealed else CastleTheme.DANGER
		stamina.material.set_shader_parameter("fraction", 0.91 - 0.45 * inverse_lerp(5, 9, time) - 0.15 * smoothstep(5.98, 6.07, time))
		stamina.material.set_shader_parameter("tint", Color("75e4a8"))
		ability.bind(Art.Icon.SLIDE, tr("F"), tr("Roll"), 8.3 - time if time >= 6.0 else 0.0)
	_knight(time)
	_fiend(time)
	portal.visible = time >= 18.0
	portal.age = maxf(time - 18.0 - 0.55 * (1.0 - smoothstep(19.17, 19.62, time)), 0.0)
	flash.light_energy = 3.8 * exp(-absf(time - 19.62) * 9.2) + 10.0 * exp(-absf(time - 21.93) * 7.7)
	var alone := time < 4.32
	moon.light_energy = 0.54 if alone else 4.35
	sky.tonemap_exposure = 0.81 if alone else 1.07
	key.position = knight.position + (Vector3(-1.57, 1.85, 0.44) if alone else Vector3(-1.77, 2.28, 1.32))
	key.light_energy = 0.77 + 0.29 * sin(time * 3.7) if alone else 1.38
	rim.position = knight.position + (Vector3(1.44, 2.34, -0.27) if alone else Vector3(1.32, 2.72, -1.23))
	rim.light_energy = 2.4 if time < 17.4 or time > 18.24 else 1.0
	fire.visible = fiend.visible
	fire.position = fiend.eyes() + Vector3(0.64, -0.49, 0.47)
	fire.light_energy = 0.72 + 0.075 * sin(time * 17.0)
	_shot(time)
	portal._animate()

func _knight(time: float) -> void:
	knight.visible = time < 22.09 and not (time >= 19.31 and time < 20.14)
	escaped.visible = time >= 21.84
	if time < 5.0:
		knight.position = _path(CHASE, time)
		knight.rotation.y = 0
		knight.listen(time)
	elif time < 8.58:
		_move(knight, CHASE, time)
		knight.sprint(time, (time - 5.86) / 0.74, 0.0, VAULT)
		if time > 8.33:
			knight.transition(knight.hide_at_rim.bind(time, rim_contact), smoothstep(8.33, 8.58, time))
	elif time < 18.26:
		knight.position = _path(SNEAK, time) if time < 18.0 else _path(FLIGHT, time)
		knight.rotation.y = -PI * 0.5 - 1.57 * smoothstep(15.93, 17.38, time) - 0.3 * smoothstep(17.71, 18.23, time)
		knight.hide_at_rim(time, rim_contact)
		if time > 18:
			knight.transition(knight.sprint.bind(time, 0.0, 0.0, VAULT), smoothstep(18, 18.26, time))
	else:
		_move(knight, FLIGHT if time < 20.14 else BREAKAWAY, time)
		var vault := clampf((time - 18.79) / 0.76, 0.0, 1.0)
		knight.position.y += (smoothstep(0.0, 0.33, vault) - smoothstep(0.67, 1.0, vault)) * 1.15 + 0.19 * sin(PI * vault)
		knight.sprint(time, (time - 20.21) / 0.56, vault, VAULT)
		if time > 21.2:
			var leap := clampf((time - 21.29) / 0.92, 0.0, 1.0)
			knight.position.y += 0.67 * sin(leap * PI)
			var flight := smoothstep(21.2, 21.43, time) - smoothstep(22.05, 22.26, time)
			knight.transition(knight.perform.bind(&"Jump_Idle", leap * 0.61, 1.0, time, 1.0), flight)
			if escaped.visible:
				escaped.transform = portal.gate.global_transform.affine_inverse() * knight.global_transform
				escaped.position.y += 1.94
				escaped.sprint(time, 0, 0, VAULT)
				escaped.transition(escaped.perform.bind(&"Jump_Idle", leap * 0.61, 1.0, time, 1.0), flight)

func _fiend(time: float) -> void:
	fiend.visible = time >= 4.32 and not (time >= 19.31 and time < 20.14)
	if not fiend.visible:
		return
	var lean := 0.0
	var look := 0.0
	var chase := time < 8.9
	var attack := (time - 5.98) / 0.55
	if chase:
		_move(fiend, HUNT, time)
		if time < 5:
			fiend.position += Vector3(-1.26, 0.0, -2.27) * (5.0 - time)
			fiend.rotation.y = 0.47
		fiend.rotation.y = lerp_angle(fiend.rotation.y, -0.25, smoothstep(8.36, 8.9, time))
	elif time < 18.08:
		var step := smoothstep(10.49, 12.94, time)
		var creep := smoothstep(14.2, 16.86, time)
		fiend.position = Vector3(-0.53, 0.04, 4.44) + Vector3(1.69, 0, 0.65) * step + Vector3(0.32, 0, 1.4) * creep
		fiend.rotation.y = -0.25 + 0.27 * step - 0.31 * creep - 2.74 * smoothstep(17.66, 18.08, time)
		lean = smoothstep(11.57, 13.16, time) - 0.7 * smoothstep(14.43, 15.58, time) + 0.28 * smoothstep(15.88, 16.63, time)
		look = -0.26 * step + 0.39 * smoothstep(12.81, 13.71, time) - 0.81 * smoothstep(14.15, 15.46, time)
	else:
		chase = time < 22.04
		_move(fiend, FOLLOW if time < 20.14 else LUNGE, time)
		attack = (time - 20.25) / 0.42 if time < 20.98 else (time - 21.54) / 0.52
		fiend.rotation.y = lerp_angle(fiend.rotation.y, PI, smoothstep(21.69, 21.94, time))
		lean = 0.72 * smoothstep(22.02, 22.36, time) - 0.8 * smoothstep(22.44, 23.36, time)
		look = 0.25 * sin((time - 22.12) * 5.0) * smoothstep(22.06, 22.62, time)
	var stop := smoothstep(8.56, 8.9, time) if time < 9.0 else smoothstep(21.86, 22.04, time)
	fiend.pursuit(time, chase, attack, lean, look)
	if stop > 0.0 and stop < 1.0:
		fiend.transition(fiend.pursuit.bind(time, false, attack, lean, look), stop)

func _take(origin: Vector3, target: Vector3, fov: float, focus: Vector3, blur: float, bank := 0.0) -> void:
	camera.position = origin
	camera.look_at(target)
	camera.rotate_object_local(Vector3.BACK, bank)
	camera.fov = fov
	var range_to_focus := (focus - origin).dot(-camera.basis.z)
	lens.dof_blur_near_enabled = blur > 0
	lens.dof_blur_far_enabled = blur > 0
	lens.dof_blur_near_distance = maxf(0.05, range_to_focus - 0.34)
	lens.dof_blur_near_transition = 1.2
	lens.dof_blur_far_distance = range_to_focus + 0.33
	lens.dof_blur_far_transition = 3.3
	lens.dof_blur_amount = blur

func _shot(time: float) -> void:
	camera.near = 1.58 if (time >= 18.24 and time < 19.31) or (time >= 20.14 and time < 21.13) else 0.045
	var eyes := knight.eyes()
	var chase := knight.position
	if time < 4.32:
		var progress := time / 5.0
		var turn := smoothstep(0, 4.65, time)
		var focus := knight.position + Vector3(0.0, 1.477, 0.31)
		var origin := focus + Vector3(0.55 - 0.83 * turn, 0.16 - 0.26 * progress, 1.85 - 0.88 * turn)
		var target := focus.lerp(eyes, 0.51) + Vector3(-0.12 + 0.14 * turn, 0.035 - 0.03 * turn, 0)
		_take(origin, target, 32.0 - 7.0 * turn, eyes, 0.19, -0.043 + 0.053 * turn)
	elif time < 5.0:
		var anticipation := smoothstep(4.32, 5.0, time)
		var target := eyes.lerp(fiend.eyes(), 0.34 + 0.42 * anticipation)
		_take(Vector3(0.86 + anticipation * 0.54, 1.8, -2.02), target, 46.0, eyes.lerp(fiend.eyes(), smoothstep(0.0, 0.62, anticipation)), 0.11, -0.043)
	elif time < 9.0:
		var progress := (time - 5.0) / 4.0
		var focus := _path(CHASE, time - 0.08).lerp(fiend.position, 0.24) + Vector3(0.0, 0.71, 0.07)
		_take(focus + Vector3(3.82 - 1.74 * progress, 8.56 - progress, 6.45 - progress), focus, 34, chase, 0)
	elif time < 11.4:
		var progress := (time - 9.0) / 2.4
		var origin := Vector3(-2.36 + 0.71 * progress, 1.45 - 0.28 * progress, 9.31 - 0.59 * progress)
		_take(origin, eyes.lerp(rim_contact, 0.33 - progress * 0.19) + Vector3(0, -0.14, 0), 32.0 - 3.0 * progress, eyes, 0.17, 0.045)
	elif time < 14.76:
		var progress := smoothstep(11.4, 14.9, time)
		var focus := fiend.eyes()
		var target := Vector3(1.22, 1.55, 5.34).lerp(focus, 0.41 + 0.59 * progress)
		var origin := Vector3(1.19, 1.04, 9.18).lerp(Vector3(1.6, 1.36, 7.39), progress)
		_take(origin, target, 32.0 + 5.0 * progress, focus, 0.14, 0.038 - 0.11 * progress)
	elif time < 17.41:
		var progress := smoothstep(14.76, 17.44, time)
		var target := Vector3(0.02 - 1.03 * progress, 1.18, 6.58 - 0.28 * progress)
		var origin := Vector3(0.85 - 4.53 * progress, 2.42 + 1.03 * progress, 12.59 - 0.64 * progress)
		_take(origin, target, 36.0 - 3.4 * progress, eyes, 0.042)
	elif time < 18.24:
		var progress := smoothstep(17.41, 18.24, time)
		_take(eyes + Vector3(0.61, -0.16, -1.46 + 0.55 * progress), eyes + Vector3(0.08, 0.025, 0), 36, eyes, 0.18, -0.087)
	elif time < 19.31:
		var progress := (time - 18.24) / 1.07
		var target := _path(FLIGHT, time + 0.12) + Vector3(0.0, 1.07 + 0.81 * smoothstep(18.73, 19.13, time), 0)
		_take(target + Vector3(-3.31, 1.17 - 0.94 * progress, -1.35 + 2.14 * progress), target, 46, chase, 0.051, 0.077 - 0.16 * progress)
	elif time < 20.14:
		var progress := (time - 19.31) / 0.83
		var target := EXIT + Vector3(0, 2.03, 0)
		_take(target + Vector3(1.63 - 1.31 * progress, -1.11 + 0.64 * progress, 6.42 - 0.74 * progress), target, 46, target, 0.105, 0.092 * (1.0 - progress))
	elif time < 21.13:
		var progress := time - 20.14
		var target := knight.position.lerp(fiend.position, 0.42) + Vector3(0.0, 0.94, 0)
		_take(Vector3(-2.92, 3.27 - 0.98 * progress, target.z - 0.54 - 0.32 * progress), target, 55.0, chase, 0.024, 0.07 - 0.14 * progress)
	else:
		var progress := smoothstep(21.1, 23.75, time)
		var target := EXIT + Vector3(-0.18, 1.51 + 0.33 * progress, 1.66 - 1.54 * progress)
		_take(Vector3(4.12 - 2.81 * progress, 2.19 - 0.63 * progress, 1.58 - 1.12 * progress), target, 42 + 3.6 * progress, target, 0.022)
