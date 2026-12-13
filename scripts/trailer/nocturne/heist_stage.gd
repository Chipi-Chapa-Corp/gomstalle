extends Node3D

const PLAYER := preload("res://scenes/player/scene.tscn")
const Pile := preload("res://scenes/pile/script.gd")
const EMBER := CharacterInventory.InventoryItem.WOOD
const FPS := 60.0
const LENGTH := 1260
const WARMUP := 60
const BEAR_CLOSEUP_END := 76
const BEAR_HIT := 281
const ROGUE_HIT := 883
const MAGE_HIT := 1170

var world: Node3D
var player_container := Node3D.new()
var hud := CastleHud.new(self)
var mage: CharacterBody3D
var rogue: CharacterBody3D
var knight: CharacterBody3D
var bear: CharacterBody3D
var pumpkin: CharacterBody3D
var camera := Camera3D.new()
var ear := AudioListener3D.new()
var glass := CameraAttributesPractical.new()
var light := OmniLight3D.new()
var rim := OmniLight3D.new()
var flare := OmniLight3D.new()
var blackout := ColorRect.new()
var lamp: Pile
var book: RitualStation
var sky: RitualStation
var frame := -WARMUP
var spoken := OS.get_cmdline_user_args().has("--dialogue")

func _ready() -> void:
	seed(3316)
	CastleAudio.music.stop()
	CastleAudio._round_music.volume_linear = 0.0
	CastleAudio._variation.seed = 317
	GameState.game_state = GameState.State.HIDING
	GameState.hunter_peer_id = -10
	GameState.participant_peer_ids = [-1, -2, -3, -4, -10]
	GameState.remaining_seconds = 42.0
	GameState.shrines_total = 3
	GameState.shrines_completed = 2
	world = preload("res://scenes/world/scene.tscn").instantiate()
	world.set_script(null)
	world.get_node("UI").free()
	world.get_node("GridMap").hide()
	world.get_node("Light/Moonlight").hide()
	add_child(world)
	world.add_child(preload("res://scenes/world/castle_light.gd").new())
	var air: Environment = world.get_node("WorldEnvironment").environment
	air.adjustment_saturation = 1.04
	air.adjustment_contrast = 1.055
	air.tonemap_exposure = 1.08
	air.glow_hdr_threshold = 1.13
	book = world.get_node("Shrines/Library/Receiver")
	sky = world.get_node("Shrines/post_skull7/Receiver")
	for shrine in world.get_node("Shrines").get_children():
		shrine.visible = shrine in [book.artwork, sky.artwork]
	add_child(player_container)
	mage = _actor(-1)
	rogue = _actor(-2)
	knight = _actor(-3)
	bear = _actor(-4)
	if spoken:
		bear.looks._active.set_surface_override_material(0, preload("res://scripts/trailer/nocturne/table_actor.gd").finish())
	pumpkin = _actor(-10)
	add_child(hud)
	hud.hide()
	GameState.game_state = GameState.State.STARTED
	camera.attributes = glass
	RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_HIGH, true)
	camera.top_level = true
	bear.add_child(camera)
	bear.camera_utils.camera_override_active = true
	camera.make_current()
	add_child(ear)
	ear.make_current()
	add_child(light)
	light.light_color = Color("ffe6cd")
	light.omni_range = 5.5
	light.light_energy = 1.65
	add_child(rim)
	rim.light_color = Color("77bcff")
	rim.omni_range = 5.3
	rim.light_energy = 3.2
	flare.light_color = Color("ff743d")
	flare.omni_range = 5.0
	flare.light_energy = 0.0
	add_child(flare)
	blackout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blackout.color = Color.BLACK
	blackout.hide()
	add_child(blackout)
	var lotus := preload("res://scenes/pile/scene.tscn").instantiate()
	lotus.room = 6
	lotus.position = Vector3(36.45, 0.0, 15.78)
	lamp = lotus.get_node("Receiver")
	lamp.current_amount = 2
	add_child(lotus)
	rogue.inventory.add_item(EMBER, 1)
	mage.inventory.add_item(EMBER, 3)
	_watch(bear, [bear, pumpkin])

func _actor(peer: int) -> CharacterBody3D:
	var player := PLAYER.instantiate() as CharacterBody3D
	player._on_before_spawn({"peer_id": peer, "is_bot": true, "position": Vector3.ZERO})
	player_container.add_child(player)
	player.set_physics_process(false)
	player.pose.modification_processed.connect(_react.bind(player))
	player.anim_tree.advance(absf(peer * 0.097))
	player.label.hide()
	player.hide()
	return player

func _watch(hero: CharacterBody3D, cast: Array[CharacterBody3D]) -> void:
	CastleAudio.listener = hero
	hud._local_player = hero
	hud._refresh_elapsed = 1.0
	hud._refresh_team()
	for actor in player_container.get_children():
		actor.visible = actor in cast

func _process(_delta: float) -> void:
	if frame == 0:
		print("FILM_IN ", Engine.get_process_frames())
	if spoken and frame == BEAR_CLOSEUP_END:
		bear.looks._active.set_surface_override_material(0, CharacterLooks.FINISH)
	if frame == LENGTH:
		set_process(false)
		assert(GameState.captured_peer_ids == [bear.peer_id, rogue.peer_id, mage.peer_id])
		assert(rogue.inventory.items[EMBER] == 3 and book.is_filled and GameState.portal_active)
		print("FILM_OUT ", Engine.get_process_frames())
		await CastleAudio.shutdown()
		get_tree().quit()
		return
	GameState.remaining_seconds = 42.0 - frame / FPS
	if frame < 324:
		_buy_time()
	elif frame < 495:
		_embers()
	elif frame < 732:
		_ritual()
	elif frame < 936:
		_slide()
	else:
		_escape()
	frame += 1

func _react(actor: CharacterBody3D) -> void:
	if not actor.visible:
		return
	var rig: CharacterRig = actor.pose._rig
	if actor == bear:
		var check := smoothstep(13, 35, frame) - smoothstep(49, 70, frame)
		var protest := smoothstep(177, 201, frame) - smoothstep(241, 260, frame)
		var look := check * 0.69 + protest
		var shout := smoothstep(212, 219, frame) - smoothstep(223, 236, frame)
		rig.tilt(rig.chest, Vector3(-0.15, -0.21, 0) * look)
		rig.tilt(rig.head, Vector3(-0.11 - 0.17 * shout, -0.64 * look, 0.12 * look))
		actor.looks._active.set_instance_shader_parameter(&"alert", 1.0 - 1.45 * protest)
		if spoken and frame < BEAR_CLOSEUP_END:
			_panic(rig, actor.looks._active, check)
	elif actor == rogue and frame >= 761 and frame < 802:
		rig.tilt(rig.head, Vector3(0.06, 1.16, -0.12) * sin(PI * actor.movement.progress))
	elif actor == knight:
		var listen := smoothstep(939, 964, frame) - smoothstep(993, 1018, frame)
		rig.tilt(rig.head, Vector3(-0.08, -0.95 * listen, 0.12 * listen))
	elif actor == mage and frame >= 602 and frame < 732:
		var spark := smoothstep(603, 643, frame)
		rig.tilt(rig.head, Vector3(-0.54, -0.38, 0.08) * spark)
	elif actor == mage and frame >= 936:
		var call_out := smoothstep(933, 957, frame) - smoothstep(995, 1026, frame)
		var danger := smoothstep(1112, 1143, frame) - smoothstep(1154, 1172, frame)
		rig.tilt(rig.head, Vector3(-0.12 - 0.1 * call_out, call_out * 0.57 - danger * 0.98, 0.11 * danger))
	elif actor == pumpkin:
		var grin := smoothstep(296, 323, frame) - smoothstep(324, 336, frame)
		var turn := smoothstep(891, 918, frame) - smoothstep(936, 952, frame)
		rig.tilt(rig.chest, Vector3(0, turn * 0.35 - grin * 0.25, 0))
		rig.tilt(rig.head, Vector3(-0.09, turn * 0.97 - grin * 0.83, turn * 0.17 - grin * 0.14))

func _panic(rig: CharacterRig, face: MeshInstance3D, check: float) -> void:
	var jaw := 0.0
	for peak: int in [10, 31, 48, 65]:
		jaw += smoothstep(peak - 9, peak, frame) - smoothstep(peak, peak + 12, frame)
	rig.tilt(rig.head, Vector3(-0.11 * jaw, 0.0, -0.06 * jaw))
	face.set_instance_shader_parameter(&"brows", Vector4(-0.48 - 0.35 * jaw, -0.57 - 0.28 * jaw, -0.35, -0.35))
	face.set_instance_shader_parameter(&"eyeline", Vector4(-0.68 * check, 0.09, 0.0, 0.0))
	face.set_instance_shader_parameter(&"articulation", Vector2(0.13 + 0.87 * jaw, 0.0))

func _move(actor: CharacterBody3D, spot: Vector3, direction: Vector3, pace := 1.0) -> void:
	actor.position = spot
	if spot.y < 0.05:
		actor.apply_floor_snap()
	actor.model.rotation.y = atan2(direction.x, direction.z)
	actor.velocity = direction.normalized() * 8.0 * pace
	actor.movement._update_animation(1.0 / FPS, actor.velocity, pace > 0.5)
	if pace > 0.5 and spot.y < 0.05 and actor.movement.traversal == CharacterMovement.Traversal.NONE and frame >= 0:
		actor.stamina = maxf(0.0, actor.stamina - 10.0 / FPS)
		if actor.movement.planted_step():
			actor.play_footstep()

func _lens(target: Vector3, offset: Vector3, angle: float, bank := 0.0, gameplay := false) -> void:
	camera.global_position = target + offset
	camera.look_at(target)
	camera.rotate_object_local(Vector3.BACK, deg_to_rad(bank))
	camera.fov = angle
	bear.camera_utils.camera_override_target = target - Vector3.UP * 0.65
	ear.global_transform = Transform3D(camera.global_basis, target + camera.global_basis.z * 1.3)
	light.global_position = target + camera.global_basis * Vector3(-1.6, 1.4, 2.0)
	rim.global_position = target + camera.global_basis * Vector3(1.05, 1.28, -2.05)
	rim.visible = not gameplay
	glass.dof_blur_far_enabled = not gameplay
	glass.dof_blur_far_distance = offset.length() + 1.05
	glass.dof_blur_far_transition = 5.5
	glass.dof_blur_amount = 0.12
	hud.visible = gameplay

func _catch(hero: CharacterBody3D, hit: int, origin: Vector3, heading: Vector3) -> void:
	var age := frame - hit
	if age == -13:
		pumpkin.play_action_animation(&"Attack")
	if age < 0:
		return
	var recoil := 1.0 - smoothstep(0.0, 13.0, age)
	var outfit := hero.hider_parts.get_node("Outfit") as MeshInstance3D
	if age == 0:
		hero.play_action_animation(&"Stun")
		CastleAudio.play_at(&"capture", origin)
		flare.position = origin + Vector3.UP * 1.27
		outfit.set_surface_override_material(0, CharacterForces.GHOST)
		flare.light_color = Color("ffc06a") if hero == bear else Color("50ffbc") if hero == rogue else Color("c494ff")
	flare.light_energy = 8.0 * recoil * recoil
	camera.translate_object_local(Vector3(cos(age * 2.43) * 0.083, sin(age * 2.04) * 0.057, -0.35) * recoil)
	camera.rotate_object_local(Vector3.BACK, 0.052 * recoil * cos(age * 0.48))
	var duration := roundi(CharacterForces.CAPTURE_SECONDS * FPS)
	if age < duration:
		var lift := float(age) / duration
		outfit.set_instance_shader_parameter(&"capture_phase", lift)
		hero.position = origin + heading * (0.32 * (1.0 - recoil)) + Vector3.UP * sin(lift * PI) * 0.12
	elif age == duration:
		hero.hide()
		GameState.record_capture(hero.peer_id)

func _buy_time() -> void:
	var time := minf(frame, BEAR_HIT) / FPS
	var gap := 3.75 - 1.1 * smoothstep(0.0, 2.5, time) - 1.2 * smoothstep(3.1, 4.7, time)
	var stride := Vector3(-17.65 + 5.7 * time, 0.0, 25.72 + 0.56 * sin(time * 2.36))
	var leap := clampf((frame - 108) / 46.0, 0.0, 1.0)
	if frame == 108:
		bear.play_action_animation(&"Jump")
	if frame == 154:
		bear.play_action_animation(&"Land")
	if frame <= BEAR_HIT:
		_move(bear, stride + Vector3.UP * (4.38 * leap * (1.0 - leap)), Vector3.RIGHT)
		bear.sight.spotted = true
	var closing := smoothstep(BEAR_HIT, BEAR_HIT + 20, frame)
	_move(pumpkin, stride + Vector3(-gap + closing * 0.44, 0.0, -0.45), Vector3.RIGHT, 1.0 - closing)
	if frame < BEAR_CLOSEUP_END:
		var start := smoothstep(-8, 95, frame)
		_lens(stride + Vector3(-0.49, 1.17, 0), Vector3(3.83, 0.34, 1.55 + start * 1.28), 32.0 + start * 5.0, -3.2 + 3.0 * start)
	elif frame < 186:
		var follow := (frame - 76) / 110.0
		_lens(stride + Vector3(-0.98, 0.76, 0.0), Vector3(4.6 - follow * 2.0, 8.2, 6.65), 42.0, 0.0, true)
	elif frame < 253:
		var answer := (frame - 186) / 67.0
		_lens(stride + Vector3(-0.15, 1.48, 0.0), Vector3(2.51, 0.04, 1.72 - answer * 0.75), 33.0 - answer * 4.0, 3.0)
	else:
		var push := smoothstep(249, 324, frame)
		_lens(stride + Vector3(-0.65 - closing * 0.35, 1.07 + 0.21 * closing, 0), Vector3(2.2, 1.05, 4.21 - push * 0.93), 38.0 - closing * 6.0, -4.0)
	_catch(bear, BEAR_HIT, stride, Vector3.RIGHT)

func _embers() -> void:
	if frame == 324:
		_watch(rogue, [rogue])
	var time := frame - 324
	var approach := lamp.global_position + Vector3(1.84, 0, 0.07)
	var travel := maxf(0.0, (59 - time) / FPS)
	var turn := smoothstep(137.0, 153.0, time)
	var exit_run := maxf(0, time - 147) / FPS
	var position_on_floor := approach + Vector3.RIGHT * (6.6 * travel + exit_run * 7.3)
	_move(rogue, position_on_floor, Vector3.LEFT.rotated(Vector3.UP, PI * turn), 1.0 - smoothstep(54, 62, time) + smoothstep(144, 151, time))
	if time == 55:
		lamp.notice(true)
		rogue.closest_item = lamp
	if time == 65:
		CastleAudio.play_ui(&"deposit")
	if time >= 65 and lamp.current_amount > 0:
		lamp.siphon(rogue, true)
		if lamp.current_amount == 0:
			CastleAudio.play_ui(&"siphon")
			rogue.closest_item = null
	if time < 59:
		_lens(rogue.position + Vector3(-1.75, 0.86, 0), Vector3(3.66, 7.8, 5.35), 40.0 - time * 0.055, 0.0, true)
	else:
		var pull := smoothstep(58.0, 126.0, time)
		var catch_up := smoothstep(124, 163, time)
		var focus := lamp.global_position + Vector3(0.85 + pull * 0.34 + 0.88 * catch_up + 7.3 * exit_run, 1.1 + pull * 0.32 + 0.13 * sin(PI * pull), 0.0)
		_lens(focus, Vector3(-1.5 + pull * 0.8 + 1.95 * catch_up, 1.04 - 0.68 * pull, 3.53 - 0.64 * pull), 39.0 - pull * 4.0, 1.5 - pull * 3.35)

func _ritual() -> void:
	if frame == 495:
		_watch(mage, [mage])
	var time := frame - 495
	var altar := book.artwork.global_position
	_move(mage, altar + Vector3(0.05, 0.02, 1.6), Vector3.FORWARD, 0.0)
	if time == 0:
		book.notice(true)
		mage.closest_item = book
	if time in [6, 29, 42, 63, 74, 85, 108, 121, 134, 147]:
		book.interact_for_player(mage, true)
	if time < 91:
		var reveal := time / 91.0
		_lens(altar + Vector3(0.0, 1.86, 0.49), Vector3(5.15 - reveal * 0.89, 6.0 - reveal * 0.27, 4.91), 42.0, 0.0, true)
	elif time < 178:
		if time == 91:
			book.notice(false)
		var flip := (time - 91) / 87.0
		_lens(altar + Vector3(0, 1.59, 0.94), Vector3(2.89, 2.62 - flip * 2.26, 2.34 - flip * 2.4), 35.0 - 4.0 * flip, -3.5 + flip * 5.0)
	else:
		var align := (time - 178) / 59.0
		var globe := sky.artwork.global_position + Vector3.UP * 1.708
		if time == 178:
			mage.closest_item = null
			sky.current_amount = RitualStation.required_amount
			sky.step = RitualStation.ORBITS
			sky.is_filled = true
			sky.artwork.react(1.0, false, mage)
			CastleAudio.play_at(&"portal", globe)
			GameState.shrines_completed = 3
			GameState.portal_active = true
		_lens(globe, Vector3(1.47 - align * 1.83, 1.84 - align * 1.11, 3.26 - align * 2.27), 41.0 - align * 10.0, -7.0 + align * 15.0)

func _slide() -> void:
	if frame == 732:
		_watch(rogue, [rogue, pumpkin])
		rogue.stamina = 35.0
		rogue.sight.spotted = true
	var time := mini(frame, ROGUE_HIT) - 732
	var dodge := smoothstep(28.0, 71.0, time)
	var chase := smoothstep(72.0, 151.0, time)
	var runner := Vector3(22.5 - time * 0.105 - dodge * 1.84, 0.0, 59.13 - 1.03 * dodge)
	var gap := 2.75 - smoothstep(0.0, 31.0, time) + dodge * 1.84 - 2.16 * chase
	if time == 25:
		pumpkin.play_action_animation(&"Attack")
	if time == 29:
		rogue.movement._set_traversal(CharacterMovement.Traversal.SLIDE, 0.66, Vector3.ZERO)
		rogue.stamina -= CharacterMovement.SLIDE_STAMINA
	if time >= 29 and time < 70:
		rogue.movement.progress = (time - 29) / 40.0
	elif time == 70:
		rogue.movement._set_traversal(CharacterMovement.Traversal.NONE, 0.0, Vector3.ZERO)
	if frame <= ROGUE_HIT:
		var glide := smoothstep(29, 36, time) - smoothstep(61, 69, time)
		_move(rogue, runner + Vector3.UP * 0.117 * glide, Vector3.LEFT)
	var brake := smoothstep(ROGUE_HIT, ROGUE_HIT + 20, frame)
	_move(pumpkin, runner + Vector3(gap - brake * 0.45, 0, 0.35 + sin(dodge * PI) * 0.7), Vector3.LEFT, 1.0 - brake)
	if time < 75:
		_lens(runner + Vector3(0.82, 1.04 - 0.24 * sin(PI * dodge), 0), Vector3(-3.17, 1.28 - 0.64 * sin(PI * dodge), 3.56), 40.0, -4.0 + 7.5 * dodge)
	elif time < 140:
		_lens(runner + Vector3(0.91, 0.71, 0.0), Vector3(-4.3, 8.6, 6.68), 41.0, 0.0, true)
	else:
		_lens(runner + Vector3(0.62 + brake * 0.4, 1.16 + brake * 0.29, 0), Vector3(-2.45 + brake * 1.65, 1.36, 3.86 - brake * 0.84), 36.0, 2.0)
	_catch(rogue, ROGUE_HIT, runner, Vector3.LEFT)

func _escape() -> void:
	if frame == 936:
		_watch(mage, [knight, mage, pumpkin])
		mage.sight.spotted = true
		knight.sight.spotted = true
	var time := (mini(frame, MAGE_HIT) - 936) / FPS
	var escape := maxf(0.0, (frame - MAGE_HIT) / FPS)
	var drift := smoothstep(0.0, 3.65, time)
	var runner := Vector3(-0.65 + 5.9 * drift, 0.0, -5.15 + time * 4.12)
	var forward := Vector3(0.59 * sin(PI * drift), 0, 1)
	var gap := lerpf(3.55, 1.39, smoothstep(1.1, 3.9, time))
	var flank := 1.0 - smoothstep(0.7, 2.9, time)
	var brake := smoothstep(0.0, 0.29, escape)
	if frame <= MAGE_HIT:
		_move(mage, runner, forward)
	_move(knight, runner + Vector3(1.62 + escape * 4.9, 0, 1.55 + 0.12 * time + escape * 4.6), forward.rotated(Vector3.UP, 0.82 * brake))
	_move(pumpkin, runner + Vector3(-0.53 - 1.42 * flank, 0, -gap + 0.51 * brake), forward + Vector3.RIGHT * 0.33 * flank, 1.0 - brake)
	if frame < 1020:
		_lens(runner + Vector3(0.13, 1.17, 0.85), Vector3(-1.06 + 0.57 * time, 0.76, 5.28 - time * 0.48), 38.0, 2.6 - time * 2.0)
		glass.dof_blur_far_distance += 2.7
	elif frame < 1113:
		_lens(runner + Vector3(0.44, 0.62, 0.0), Vector3(5.4, 9.6, 6.65), 40.0, 0.0, true)
	else:
		var doom := smoothstep(1113.0, 1170.0, frame)
		var rush := smoothstep(0.21, 0.99, escape)
		var target := runner + Vector3(0.23 - 0.42 * doom - brake * 0.34, 1.19 + 0.45 * brake, 0.38 - doom * 0.82 - brake * 0.44)
		_lens(target, Vector3(-2.51, 0.68, 4.07 - doom * 0.73).lerp(Vector3(0.1, -0.1, 1.71), rush), 35.0, -2.0 - rush * 6.0)
	_catch(mage, MAGE_HIT, runner, Vector3.BACK)
	if frame == 1227:
		blackout.show()
		CastleAudio.play_ui(&"impact")
	blackout.color.a = smoothstep(1227.0, 1255.0, frame)
