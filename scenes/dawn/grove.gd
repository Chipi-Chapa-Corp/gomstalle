extends Node3D

const Map := preload("clearing.gd")
const Shelter := preload("shelter/shelter.gd")
const Gnome := preload("gnomes/gnome.gd")
const Elder := preload("troll/troll.gd")
const Night := preload("night.gd")
const Audio := preload("sound/sound.gd")
const DEFAULT_PITCH := -37.0 * PI / 180.0
const DISPLAY := [Vector3(1.25, 0, 1.16), Vector3(0.94, 0, 2.15), Vector3(3.68, 0, 2.65), Vector3(0.62, 0, 3.07), Vector3(2.8, 0, 2.88)]
const TURN := [2.45, 1.15, -1.48, 0.9, -0.57]

var lights := preload("light.gd").new()
var lens := Camera3D.new()
var elder := Elder.new()
var villagers: Array[Gnome] = []
var stones: Array[Shelter] = []
var deck := Node3D.new()
var market := preload("market/market.gd").new()
var pantry := preload("pantry/pantry.gd").new()
var marsh := preload("marsh/marsh.gd").new()
var owl := preload("owl/owl.gd").new()
var tracks := preload("tracks/tracks.gd").new()
var meadow := preload("meadow/meadow.gd").new()
var _feet := PackedVector3Array()
var scent := preload("scent/scent.gd").new()
var morning := preload("sunbreak/sunbreak.gd").new()
var cutaway := preload("cutaway.gd").new()
var hands := preload("troll/hands.gd").new()
var pitch := DEFAULT_PITCH
var has_trail := false
var mill := preload("mill/mill.gd").new()
var elapsed := 0.0
var _previous: Array[StringName] = []
var _steps := PackedFloat32Array()
var _caught := 0
var _saves := 0
var _sniff := 0.0
var _runes := 0
var _end := false
var _anchor := Vector3.ZERO
var _foot := 1.0
var _lifting := -1
var _lift_from := Vector3.ZERO

func _ready() -> void:
	add_child(lights)
	add_child(lens)
	lens.near = 0.045
	lens.far = 170
	lens.current = true
	add_child(deck)
	deck.position = Map.DECK
	var forest := preload("forest/forest.gd").new()
	add_child(forest)
	forest.setup()
	add_child(meadow)
	meadow.setup()
	_feet.resize(Night.TROLL + 1)
	var village := preload("village/village.gd").new()
	deck.add_child(village)
	village.setup()
	deck.add_child(market)
	market.setup()
	var cave := preload("cave/cave.gd").new()
	var tree := preload("cathedral/cathedral.gd").new()
	var house := preload("burrow/burrow.gd").new()
	cave.rotation.y = PI / 2
	house.rotation.y = -PI / 2
	cave.position = Vector3(-24, 0, 6)
	house.position = Vector3(23, 0, -4)
	tree.position = Vector3(-10, 0, -18)
	marsh.position = Vector3(14, 0, -1)
	owl.position = Vector3(7.7, 0, 4)
	mill.position = Map.point(Map.MILL)
	pantry.position.y = 30
	for site in [mill, marsh, owl, tree, house, cave, pantry]:
		add_child(site)
		site.setup()
	add_child(tracks)
	add_child(scent)
	add_child(morning)
	var lanterns := [Vector2(-7.6, -2.95), Vector2(1.95, 5.79), Vector2(13.9, -6.3)]
	for index in lanterns.size():
		var post := preload("beacon/beacon.gd").new()
		add_child(post)
		post.position = Map.point(lanterns[index])
		post.rotation.y = -Vector2.LEFT.angle_to(Map.MILL - lanterns[index])
		post.setup(index)
	for kind in 4:
		var sites: Array = [Map.CAPS, Map.LOGS, Map.ROOTS, Map.STONES][kind]
		for index in sites.size():
			var spot := Shelter.new()
			spot.position = Map.point(sites[index])
			spot.rotation.y = Map.ANGLES[index] if kind == 1 else index * 2.4 if kind != 3 else 0.0
			add_child(spot)
			spot.setup(kind, index % 4)
			if kind == 3:
				stones.append(spot)
	for index in 5:
		var actor := Gnome.new()
		add_child(actor)
		actor.setup(index)
		villagers.append(actor)
	add_child(elder)
	elder.setup()
	for part: MeshInstance3D in elder.find_children("*", "MeshInstance3D", true, false):
		part.layers = 1 << 18
	lens.add_child(hands)
	hands.setup(elder)
	cutaway.setup(self)
	stall(false, 0)

func compose(eye: Vector3, focus: Vector3, angle: float) -> void:
	lens.fov = angle
	lens.position = eye
	lens.look_at(focus)

func stall(hunter: bool, hat: int) -> void:
	scent.reveal(Vector3.ZERO, PackedVector3Array())
	pantry.visible = hunter
	cutaway.reset()
	lens.set_cull_mask_value(19, true)
	hands.hide()
	for stone in stones:
		stone.activate(false)
	dress([0, 1, 2, 3, 4])
	market.browsing = not hunter
	elapsed = 0
	for index in villagers.size():
		var actor := villagers[index]
		var mark := 0 if index == hat else hat if index == 0 else index
		actor.position = Map.DECK + DISPLAY[mark]
		actor.basis = Basis(Vector3.UP, TURN[mark])
		actor.show()
	elder.position = pantry.position
	elder.rotation.y = 0
	elder.visible = hunter
	elder.set_captives(0)
	if hunter:
		lights.night(0)
		compose(pantry.position + Vector3(0, 2.1, 7), pantry.position + Vector3(-1.55, 2.3, 0), 44.0)
	else:
		lights.village()
		compose(Map.DECK + Vector3(3.35,1.35,9.3), Map.DECK + Vector3(1.15,1.15,1.7), 34.0)

func dress(hats: Array[int]) -> void:
	for index in hats.size():
		if villagers[index].variant != hats[index]:
			villagers[index].queue_free()
			var actor := Gnome.new()
			add_child(actor)
			actor.setup(hats[index])
			villagers[index] = actor

func shop_idle(delta: float) -> void:
	elapsed += delta
	for index in villagers.size():
		villagers[index].animate(delta, 0.0, &"idle", 0.0)
	elder.animate(delta, 0.0, &"idle", 0.0)

func begin(night: Night, hats: Array[int]) -> void:
	pitch = DEFAULT_PITCH
	market.browsing = false
	pantry.hide()
	elder.show()
	dress(hats)
	_end = false
	has_trail = false
	_sniff = 0.0
	_caught = 0
	_lifting = -1
	_saves = 0
	_runes = 0
	_steps.resize(night.actors.size())
	_steps.fill(0.0)
	_previous.resize(night.actors.size())
	_previous.fill(&"idle")
	for stone in stones:
		stone.activate(false)
	for index in night.actors.size():
		var actor := night.actors[index]
		var body: Node3D = elder if index == Night.TROLL else villagers[index]
		body.position = Map.point(actor.pos)
		body.basis = Basis(Vector3.UP, atan2(actor.face.x, actor.face.y))

func play(night: Night, slot: int, yaw: float, zoom: float, delta: float, audio: Audio) -> void:
	var local := night.actors[slot]
	var giant := night.actors[Night.TROLL]
	var daylight := 1.0 - smoothstep(0.0, 20.0, night.seconds)
	lights.night(daylight)
	elder.set_captives(night.sack.size())
	if night.sack.size() > _caught:
		_lifting = night.sack.back()
		_lift_from = villagers[_lifting].position
	if _lifting >= 0 and (giant.action != &"grab" or giant.phase >= 0.94 or not night.actors[_lifting].captive):
		villagers[_lifting].basis = Basis(Vector3.UP, elder.rotation.y + PI)
		_lifting = -1
	owl.watch(elder.position)
	for index in range(Night.TROLL, -1, -1):
		var actor := night.actors[index]
		var massive := index == Night.TROLL
		var body: Node3D = elder if massive else villagers[index]
		var audible := slot == index or (massive and local.pos.distance_to(actor.pos) < 11)
		body.visible = slot != Night.TROLL or not actor.hidden
		if actor.captive:
			body.visible = index == night.sack.back()
			var destination := elder.to_global(elder.sack_position())
			if _lifting == index:
				var grip := elder.to_global(elder.grip_position() - Vector3.UP * 0.50)
				var lifted := _lift_from.lerp(grip, smoothstep(0.55, 0.64, giant.phase))
				destination = lifted.lerp(destination, smoothstep(0.82, 0.94, giant.phase))
			body.position = destination
			body.rotation.y = lerp_angle(body.rotation.y, elder.rotation.y + PI, 1.0 - exp(-delta * 18))
		else:
			var destination := Map.point(actor.pos)
			if actor.action == &"jump":
				destination.y = sin(actor.phase * PI) * 0.83
			var snap := actor.action == &"grab" or delta == 0
			var blend := 1.0 if snap else 1.0 - exp(-delta * 23)
			body.position = body.position.lerp(destination, blend)
			body.rotation.y = lerp_angle(body.rotation.y, atan2(actor.face.x, actor.face.y), blend)
		_feet[index] = body.position + Vector3.UP if actor.captive else body.position
		var speed := actor.velocity.length()
		body.animate(delta, speed, actor.action, actor.phase)
		if _previous[index] != actor.action:
			_previous[index] = actor.action
			if actor.action == &"dash" and body.visible:
				tracks.step(body.position, body.basis.z, false)
			if audible and actor.action in [&"dash", &"grab", &"jump"]:
				audio.play(actor.action)
		if speed > 0.1 and actor.action in [&"run", &"crouch"] and body.visible:
			_steps[index] += delta * speed
			var stride := 1.65 if massive else 0.7
			if _steps[index] >= stride:
				_steps[index] -= stride
				var foot := body.position
				if massive:
					_foot *= -1
					foot += body.basis.x * _foot * 0.68 + body.basis.z * 0.8
					tracks.step(foot, body.basis.z, true)
				if foot.distance_to(marsh.position) < 4:
					marsh.splash(foot)
				if audible:
					audio.play(&"stomp" if massive else &"rustle" if actor.hidden else &"step")
				elif slot == Night.TROLL and actor.action == &"run" and actor.pos.distance_to(giant.pos) < Audio.PATTER_RANGE:
					audio.patter(actor.pos - giant.pos, Vector2.UP.rotated(-yaw), speed > 4.0)
	meadow.bend(_feet)
	if _runes != night.lit.count(true):
		_runes = night.lit.count(true)
		for index in stones.size():
			stones[index].activate(night.lit[index])
		audio.play(&"rune")
	if night.sniff > _sniff:
		if slot == Night.TROLL:
			var targets := PackedVector3Array()
			for index in Night.TROLL:
				var actor := night.actors[index]
				if not actor.captive and not actor.hidden and actor.exposed > 0 and actor.pos.distance_to(giant.pos) <= 13 and night.paths.clear(giant.pos, actor.pos):
					targets.append(Map.point(actor.pos))
			has_trail = not targets.is_empty()
			scent.reveal(Map.point(giant.pos), targets)
		if local.pos.distance_to(giant.pos) <= 13:
			audio.play(&"sniff")
	_sniff = night.sniff
	if night.sack.size() > _caught:
		audio.play(&"catch")
	if night.rescued > _saves:
		audio.play(&"rescue")
	_saves = night.rescued
	_caught = night.sack.size()
	if night.outcome and not _end:
		_end = true
		if night.outcome == 1:
			morning.dawn(elder.position)
		audio.play(&"dawn" if night.outcome == 1 else &"defeat")
	hands.visible = slot == Night.TROLL and not _end
	lens.set_cull_mask_value(19, not hands.visible)
	if hands.visible:
		lens.fov = 74.0
		lens.position = Map.point(local.pos, 3.14 * elder.scale.y)
		lens.rotation = Vector3(pitch, yaw, 0.0)
		var smelling := night.sniff > 1.5 and local.action in [&"idle", &"run"]
		var target := Vector3.INF
		if _lifting >= 0:
			target = _lift_from + Vector3.UP * 0.5
		elif local.action == &"grab" and local.phase < 0.55:
			var candidate := night.in_reach(true)
			if candidate >= 0:
				target = villagers[candidate].position + Vector3.UP * 0.5
		hands.pose(local.velocity.length(), &"sniff" if smelling else local.action, 2.5 - night.sniff if smelling else local.phase, delta, target)
		if _lifting >= 0:
			villagers[_lifting].global_transform = hands.captive_transform()
	else:
		_follow(slot, local, yaw, zoom, delta)

func _follow(slot: int, local: Night.Actor, yaw: float, zoom: float, delta: float) -> void:
	var wide := slot == Night.TROLL or local.captive or _end
	var focus := elder.position if wide else Map.point(local.pos)
	var offset := Vector3(0, 7.5, 9.3) if wide else Vector3(0, 4.2, 5.6)
	var height := 1.45 if wide else 0.60
	if _end:
		yaw = elder.rotation.y + 0.34
		offset = Vector3(0, 2.45, 6.55)
		height = 2.1
		zoom = 1.0
	var blend := 1.0 if delta == 0 or _end else 1.0 - exp(-delta * 14)
	_anchor = _anchor.lerp(focus + Vector3.UP * height, blend)
	var eye := _anchor + (offset - Vector3.UP * height).rotated(Vector3.UP, yaw) * zoom
	compose(eye, _anchor, 53.0)
	cutaway.apply(eye, _anchor)
