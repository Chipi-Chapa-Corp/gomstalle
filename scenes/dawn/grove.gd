extends Node3D

const Map := preload("clearing.gd")
const Shelter := preload("shelter/shelter.gd")
const Gnome := preload("gnomes/gnome.gd")
const Elder := preload("troll/troll.gd")
const Night := preload("night.gd")
const Audio := preload("sound/sound.gd")
const DEFAULT_PITCH := -37.0 * PI / 180.0
const CAP_PROFILES := [0, 3, 1, 3, 2, 1, 2, 0, 3, 1, 2, 0, 1, 2, 0, 3, 1, 2]
const DISPLAY := [Vector3(1.25, 0, 1.16), Vector3(0.94, 0, 2.15), Vector3(3.68, 0, 2.65), Vector3(0.62, 0, 3.07), Vector3(2.8, 0, 2.88)]
const GNOME_TURN_RATE := 13.0
const PLAYER_LAYER := 18
const PLAYER_MASK := 1 << (PLAYER_LAYER - 1)
const LEASH := 1.45
const TURN := [2.45, 1.15, -1.48, 0.9, -0.57]

const HOMECOMING := 0.55
const TROPHY := Vector3(-3.3, 0.0, -0.4)
const PARTY: Array[Vector3] = [Vector3(0.1, 0, 1.5), Vector3(1.0, 0, 2.2), Vector3(-1.1, 0, 2.0), Vector3(2.1, 0, 1.4), Vector3(-2.3, 0, 2.5)]

class Veil:
	var parts: Array[MeshInstance3D] = []
	var amount := 0.0

var lights := preload("light.gd").new()
var player_fill := DirectionalLight3D.new()
var lens := Camera3D.new()
var flare := preload("glints/flare.gd").new()
var moths := preload("glints/moths.gd").new()
var petrify := preload("glints/petrify.gd").new()
var elder := Elder.new()
var villagers: Array[Gnome] = []
var hollows: Array[Node3D] = []
var bazaar := preload("bazaar/bazaar.gd").new()
var statues := preload("bazaar/statues.gd").new()
var seeds := preload("bazaar/seeds.gd").new()
var doors := preload("bazaar/doors.gd").new()
var pen := preload("den/den.gd").new()
var mushrooms: Array[Shelter] = []
var deck := Node3D.new()
var market := preload("market/market.gd").new()
var pantry := preload("pantry/pantry.gd").new()
var marsh := preload("marsh/marsh.gd").new()
var owl := preload("owl/owl.gd").new()
var tracks := preload("tracks/tracks.gd").new()
var pressure := preload("tracks/pressure.gd").new()
var meadow := preload("meadow/meadow.gd").new()
var forest := preload("forest/forest.gd").new()
var wildwood := preload("flora/wildwood.gd").new()
var undergrowth := preload("flora/undergrowth.gd").new()
var thicket := preload("thicket/thicket.gd").new()
var _feet := PackedVector3Array()
var scent := preload("scent/scent.gd").new()
var snare := preload("snare/snare.gd").new()
var morning := preload("sunbreak/sunbreak.gd").new()
var cutaway := preload("cutaway.gd").new()
var boom := preload("boom.gd").new()
var hands := preload("troll/hands.gd").new()
var sleeves := preload("gnomes/sleeves.gd").new()
var lantern := preload("troll/lantern.gd").new()
var drawcord := preload("troll/drawcord.gd").new()
var clearance := preload("troll/clearance.gd").new()
var effects := preload("troll/effects.gd").new()
var pitch := DEFAULT_PITCH
var _player_meshes: Array[MeshInstance3D] = []
var _veils: Array[Veil] = []
var _lock := 0.0
var _trauma := 0.0
var _party := 0.0
var _homing := PackedFloat32Array()
var watching := 0
var calm := false
var _fading := false
var tilt := 0.0
var _distance := 2.0
var _clearance := 0.0
var _carry := 0.0
var _leash := 0.0
var has_trail := false
var mill := preload("mill/mill.gd").new()
var elapsed := 0.0
var _previous: Array[StringName] = []
var _steps := PackedFloat32Array()
var _caught := 0
var _saves := 0
var _sniff := 0.0
var _glow := 0.0
var _loads := PackedInt32Array()
var _arrived := 0
var _opened := 0
var _end := false
var _anchor := Vector3.ZERO
var _lifting := -1
var _lift_from := Vector3.ZERO
var _escape: Array[float] = []
var _launch := PackedVector3Array()

func _ready() -> void:
	add_child(lights)
	add_child(lens)
	player_fill.light_cull_mask = PLAYER_MASK
	player_fill.light_volumetric_fog_energy = 0.0
	player_fill.light_specular = 0.18
	player_fill.light_color = Color("e1e4ff")
	player_fill.rotation_degrees = Vector3(-23, -66, 0)
	lens.add_child(player_fill)
	lens.add_child(flare)
	lens.add_child(petrify)
	add_child(moths)
	lens.near = 0.045
	lens.far = 170
	lens.current = true
	lens.cull_mask &= ~Shelter.CASTER_LAYER
	add_child(deck)
	deck.position = Map.DECK
	add_child(forest)
	forest.setup()
	add_child(wildwood)
	wildwood.setup(forest)
	add_child(undergrowth)
	undergrowth.setup(forest)
	add_child(meadow)
	meadow.setup()
	pressure.clear()
	forest.set_trail(pressure.texture)
	undergrowth.set_trail(pressure.texture)
	meadow.set_trail(pressure.texture)
	add_child(thicket)
	thicket.setup()
	moths.setup(thicket)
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
	cave.position = Map.point(Map.LAIR)
	house.position = Map.point(Map.BURROW)
	tree.position = Map.point(Map.SPRUCE)
	marsh.position = Vector3(14, 0, -1)
	owl.position = Vector3(10.6, 0, 5.6)
	mill.position = Map.point(Map.MILL)
	pantry.position.y = 30
	pen.position = Map.point(Map.DEN)
	for site in [mill, marsh, owl, tree, house, cave, pantry, pen]:
		add_child(site)
		site.setup()
	var scenery: Array[Node3D] = [forest, mill, owl, tree, house, cave, pen]
	add_child(tracks)
	add_child(scent)
	add_child(snare)
	add_child(morning)
	for index in Map.LANTERNS.size():
		var post := preload("beacon/beacon.gd").new()
		add_child(post)
		post.position = Map.point(Map.LANTERNS[index])
		post.rotation.y = -Vector2.LEFT.angle_to(Map.MILL - Map.LANTERNS[index])
		post.setup(index)
		scenery.append(post)
	for kind in 3:
		var sites: Array = [Map.CAPS, Map.LOGS.slice(0, Map.STALL), Map.ROOTS][kind]
		for index in sites.size():
			var spot := Shelter.new()
			spot.position = Map.point(sites[index])
			spot.rotation.y = Map.ANGLES[index] if kind == 1 else index * 2.4
			add_child(spot)
			spot.setup(kind, CAP_PROFILES[index] if kind == 0 else index)
			scenery.append(spot)
			if kind == 0:
				mushrooms.append(spot)
			elif kind == 1:
				hollows.append(spot)
	add_child(bazaar)
	bazaar.setup()
	hollows.append_array(bazaar.stalls)
	scenery.append(bazaar)
	add_child(statues)
	statues.setup()
	add_child(seeds)
	seeds.setup()
	add_child(doors)
	doors.setup()
	scenery.append(doors)
	for index in 5:
		var actor := Gnome.new()
		add_child(actor)
		actor.setup(index)
		villagers.append(actor)
	add_child(elder)
	elder.setup()
	elder.add_child(drawcord)
	drawcord.setup(elder)
	clearance.setup(elder)
	add_child(effects)
	effects.setup(elder, villagers, lens)
	lens.add_child(hands)
	hands.setup(elder)
	lens.add_child(sleeves)
	elder.add_child(lantern)
	lantern.setup(elder, elder._sides[0].hand)
	cutaway.setup(self)
	boom.setup(self, scenery)
	if RenderingServer.get_rendering_device():
		var shade := preload("look/shade.gd").new()
		for site: Node3D in scenery + ([statues, deck] as Array[Node3D]):
			shade.cast(site, 0.02)
		shade.cast(elder, 0.12)
	stall(false, 0)

func compose(eye: Vector3, focus: Vector3, angle: float) -> void:
	lens.fov = angle
	lens.position = eye
	lens.look_at(focus)

func stall(hunter: bool, hat: int) -> void:
	player_fill.hide()
	flare.hide()
	petrify.hide()
	moths.hide()
	_fade_player(0.0)
	scent.reveal(Vector2.ZERO)
	snare.hide()
	pantry.visible = hunter
	cutaway.reset()
	lens.set_cull_mask_value(19, true)
	lens.set_cull_mask_value(PLAYER_LAYER, true)
	hands.hide()
	sleeves.hide()
	drawcord.hide()
	statues.reset()
	seeds.reset()
	_shine(0.0)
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
	for mushroom in mushrooms:
		mushroom.bend(elder, 0.0)
	elder.rotation.y = 0
	elder.visible = hunter
	elder.set_captives(0)
	lantern.pose(0.0)
	if hunter:
		elder.dress(hat)
		lights.larder(pantry.position)
		compose(pantry.position + Vector3(0, 2.1, 7), pantry.position + Vector3(-1.55, 2.3, 0), 44.0)
	else:
		lights.village(Map.DECK)
		compose(Map.DECK + Vector3(3.35,1.35,9.3), Map.DECK + Vector3(1.15,1.15,1.7), 34.0)

func dress(hats: Array[int]) -> void:
	for index in villagers.size():
		if villagers[index].variant != hats[index]:
			villagers[index].queue_free()
			var actor := Gnome.new()
			add_child(actor)
			actor.setup(hats[index])
			villagers[index] = actor

func shop_idle(delta: float) -> void:
	elapsed += delta
	for index in villagers.size():
		villagers[index].animate(delta, 0.0, &"lounge", 0.0)
	elder.animate(delta, 0.0, &"idle", 0.0)
	lantern.pose(delta)
	effects.idle(delta)

func begin(night: Night, hats: Array[int], slot := 0) -> void:
	_fade_player(0.0)
	thicket.flatten(night.flattened, 0.0)
	pressure.clear()
	_player_meshes.clear()
	_veils.clear()
	watching = slot
	_trauma = 0.0
	pitch = DEFAULT_PITCH
	tilt = 0.0
	_carry = 0.0
	market.browsing = false
	pantry.hide()
	elder.show()
	dress(hats)
	elder.dress(night.kind)
	for part: MeshInstance3D in elder.find_children("*", "MeshInstance3D", true, false):
		part.layers |= Shelter.CASTER_LAYER
	for index in villagers.size():
		var veil := Veil.new()
		_veils.append(veil)
		for part: MeshInstance3D in villagers[index].find_children("*", "MeshInstance3D", true, false):
			veil.parts.append(part)
			part.layers = (PLAYER_MASK if index == slot else 1) | Shelter.CASTER_LAYER
			if index == slot:
				_player_meshes.append(part)
	if slot != Night.TROLL:
		_player_meshes.append(snare.kits[slot])
	_end = false
	has_trail = false
	_sniff = 0.0
	_caught = 0
	_lifting = -1
	_saves = 0
	_loads.resize(Night.TROLL)
	_loads.fill(0)
	_arrived = 0
	_opened = 0
	_homing.resize(Night.TROLL)
	_homing.fill(0.0)
	statues.reset()
	seeds.reset()
	_shine(night.harvest.fill())
	_steps.resize(Night.TROLL)
	_steps.fill(0.0)
	_previous.resize(night.actors.size())
	_previous.fill(&"idle")
	_escape.resize(night.actors.size())
	_escape.fill(0.0)
	_launch.resize(night.actors.size())
	for index in night.actors.size():
		var actor := night.actors[index]
		var body: Node3D = elder if index == Night.TROLL else villagers[index]
		body.position = Map.point(actor.pos)
		body.basis = Basis(Vector3.UP, atan2(actor.face.x, actor.face.y))

func play(night: Night, slot: int, yaw: float, zoom: float, delta: float, audio: Audio, lead := 0.0) -> void:
	var local := night.actors[slot]
	var giant := night.actors[Night.TROLL]
	var daylight := 1.0 - smoothstep(0.0, 24.0, night.seconds) if night.harvest.full() else 0.0
	if night.outcome == 1:
		daylight = maxf(daylight, smoothstep(0.0, 1.5, night.ending))
	lights.night(daylight, slot != Night.TROLL)
	bazaar.lamp.fade(daylight)
	forest.glaze(lights.environment.fog_light_color)
	elder.set_captives(night.sack.size())
	if night.sack.size() > _caught:
		_lifting = night.sack.back()
		_lift_from = villagers[_lifting].position
	if _lifting >= 0 and (giant.action != &"grab" or giant.phase >= 0.99 or not night.actors[_lifting].captive):
		villagers[_lifting].basis = Basis(Vector3.UP, elder.rotation.y + PI)
		_lifting = -1
	owl.watch(elder.position)
	var target := Vector3.INF
	if _lifting >= 0:
		target = _lift_from + Vector3.UP * 0.5
	elif giant.action == &"grab" and giant.phase < 0.55:
		var candidate := night.in_reach(true)
		if candidate >= 0:
			target = villagers[candidate].position + Vector3.UP * 0.5
	elif giant.action == &"stash":
		target = Map.point(Map.DEN, 0.75)
	elder.set_target(target)
	var pull := 0.0
	for actor in night.actors:
		if actor.target == Night.RESCUE:
			pull = maxf(pull, actor.progress)
	var uncover := 1.0 if night.sack.size() < _caught else smoothstep(0.18, 0.46, _escape.max())
	for index in range(Night.TROLL, -1, -1):
		var actor := night.actors[index]
		var massive := index == Night.TROLL
		var body: Node3D = elder if massive else villagers[index]
		var audible := slot == index or (massive and local.pos.distance_to(actor.pos) < 11)
		var flight := 0.0
		if _end and night.outcome == 1 and not massive:
			continue
		if actor.home:
			_enter(index, actor, delta)
			continue
		body.visible = (slot != Night.TROLL or not actor.hidden)
		if actor.captive:
			var beneath := _lifting >= 0 and night.sack.size() > 1 and index == night.sack[-2]
			var depth := smoothstep(0.62, 0.9, giant.phase) if beneath else uncover
			body.visible = (index == night.sack.back() or beneath) and depth < 1.0
			var destination := elder.to_global(elder.sack_position()) - Vector3.UP * 0.58 * depth
			if _lifting == index:
				var grip := elder.to_global(elder.grip_position() - Vector3.UP * 0.50)
				var lifted := _lift_from.lerp(grip, smoothstep(0.55, 0.60, giant.phase))
				destination = lifted.lerp(destination, smoothstep(0.905, 0.99, giant.phase))
			if giant.action == &"stash":
				destination = destination.lerp(elder.to_global(elder.grip_position() - Vector3.UP * 0.50), smoothstep(0.0, 0.16, giant.phase))
			body.position = destination
			body.rotation.y = lerp_angle(body.rotation.y, elder.rotation.y + PI, 1.0 - exp(-delta * 18))
		else:
			var destination := Map.point(actor.pos + actor.velocity * lead)
			if actor.action == &"jump":
				destination.y = sin(actor.phase * PI) * 0.83
			var snap := actor.action == &"grab" or delta == 0
			var blend := 1.0 if snap else 1.0 - exp(-delta * 23)
			if _previous[index] != actor.action and _previous[index] in [&"carried", &"caged"]:
				_escape[index] = Night.AIR_TIME
				_launch[index] = body.position
			if _escape[index] > 0.0:
				_escape[index] = maxf(0.0, _escape[index] - delta)
				flight = 1.0 - _escape[index] / Night.AIR_TIME
				var launch := _launch[index]
				body.position = launch.lerp(destination, smoothstep(0.08, 0.91, flight))
				body.position.y = lerpf(launch.y, destination.y, flight * flight) + 3.26 * flight * (1.0 - flight)
			else:
				body.position = body.position.lerp(destination, blend)
			var heading := lerp_angle(body.rotation.y, atan2(actor.face.x, actor.face.y), blend)
			body.rotation.y = heading if massive or snap else rotate_toward(body.rotation.y, heading, GNOME_TURN_RATE * delta)
		_feet[index] = body.position + Vector3.UP if actor.captive else body.position
		var speed := actor.velocity.length()
		if flight > 0.0:
			body.animate(delta, speed, &"jump", flight)
		elif actor.action == &"stash":
			body.animate(delta, speed, &"grab", 1.0 - actor.phase)
		elif actor.action == &"pose":
			body.animate(delta, speed, &"pose", actor.nerve)
		else:
			body.animate(delta, speed, actor.action, actor.phase)
		if massive:
			if actor.action in [&"idle", &"run"]:
				clearance.apply(delta)
				if night.sniff > Night.SCENT_DURATION:
					hands.sniff((Night.SNIFF_DURATION - night.sniff) / (Night.SNIFF_DURATION - Night.SCENT_DURATION))
				lantern.pose(delta, clearance._arms[0].lift, clearance._arms[0].tuck)
			else:
				lantern.pose(delta)
			drawcord.pose(delta, night.sack.size(), pull, night.struggle > 0)
		elif index == _lifting:
			villagers[index].clench(giant.phase)
		elif actor.action == &"plant":
			villagers[index].plant(actor.phase)
		elif actor.target == Night.RESCUE and actor.progress > 0.0:
			var approach := smoothstep(0.0, 0.28, actor.progress)
			var anchor := drawcord.knot_position() - elder.basis.z * 0.255
			anchor.y = 0.0
			body.position = body.position.lerp(anchor, approach)
			body.rotation.y = lerp_angle(body.rotation.y, elder.rotation.y, approach)
			villagers[index].untie(drawcord.brace_position(), drawcord.pull_position(), actor.progress)
		elif actor.action == &"pour":
			villagers[index].ritual(bazaar.lamp.global_position, actor.progress)
		elif actor.target >= Night.GATE and actor.progress > 0.0:
			villagers[index].ritual(Map.point(Map.EXITS[actor.target - Night.GATE], 0.8), fposmod(actor.progress * 4.0, 1.0))
		elif actor.action == &"sneeze":
			villagers[index].sneeze(actor.phase)
		if _previous[index] != actor.action:
			_previous[index] = actor.action
			if actor.action == &"dash" and body.visible:
				tracks.step(body.position, body.basis.z, false)
			if audible and actor.action in [&"dash", &"grab", &"jump"]:
				audio.play(actor.action)
			if actor.action in [&"pose", &"sneeze"] and local.pos.distance_to(actor.pos) < 12:
				audio.play(&"glaze" if actor.action == &"pose" else actor.action)
			if actor.action == &"plant" and local.pos.distance_to(actor.pos) < 10:
				audio.play(&"rustle")
			if actor.action == &"stoop" and audible:
				audio.play(&"stomp")
				audio.play(&"rustle")
		if massive:
			var boot := pressure.walk(elder)
			if boot and actor.action == &"run":
				var foot := boot.to_global(pressure.FOOT)
				tracks.step(foot, boot.global_basis.z, true)
				_rattle(actor.pos, 0.34 if slot != Night.TROLL else 0.2, 8.0)
				if foot.distance_to(marsh.position) < 4:
					marsh.splash(foot)
				if audible:
					audio.play(&"stomp")
		elif speed > 0.1 and actor.action in [&"run", &"crouch"] and body.visible:
			_steps[index] += delta * speed
			if _steps[index] >= 0.7:
				_steps[index] -= 0.7
				if body.position.distance_to(marsh.position) < 4:
					marsh.splash(body.position)
				if audible:
					audio.play(&"rustle" if actor.hidden else &"step")
				elif slot == Night.TROLL and actor.action == &"run" and actor.pos.distance_to(giant.pos) < Audio.PATTER_RANGE:
					audio.patter(actor.pos - giant.pos, Vector2.UP.rotated(-yaw), speed > 4.0)
	snare.pose(night, snare.Look.BRUSH if slot == Night.TROLL else snare.Look.OPEN, villagers)
	for mushroom in mushrooms:
		mushroom.bend(elder, delta)
	meadow.bend(_feet, slot)
	thicket.flatten(night.flattened, delta)
	var picking := night.lock > _lock
	_lock = night.lock
	pen.rotation.z = 0.012 * sin(night.elapsed * 41.0) * float(picking)
	audio.knot(pull if local.pos.distance_squared_to(giant.pos) < 36 else night.lock if picking and local.pos.distance_squared_to(Map.DEN) < 64 else 0.0)
	_tend(night, slot, delta, audio)
	for index in hollows.size():
		var shake := night.jolt / Night.SLAP_JOLT if index == night.slapped else 0.0
		hollows[index].position.y = 0.09 * shake * absf(sin(shake * 11.0))
		hollows[index].rotation.z = 0.035 * shake * sin(shake * 17.0)
	if night.sniff > _sniff and local.pos.distance_to(giant.pos) <= 13:
		audio.play(&"sniff")
	if slot == Night.TROLL and has_trail != (night.bearing != Vector2.ZERO):
		has_trail = night.bearing != Vector2.ZERO
		scent.reveal(night.bearing)
	_sniff = night.sniff
	if night.sack.size() > _caught:
		audio.play(&"catch")
		_rattle(giant.pos, 0.75, 12.0)
	if night.rescued > _saves:
		audio.play(&"rescue")
	_saves = night.rescued
	_caught = night.sack.size()
	if night.outcome and not _end:
		_end = true
		if night.outcome == 1:
			_party = 0.0
			_celebrate(0.0)
			morning.dawn(elder.position)
		audio.play(&"dawn" if night.outcome == 1 else &"defeat")
	hands.visible = slot == Night.TROLL and not _end
	lens.set_cull_mask_value(19, not hands.visible)
	if hands.visible:
		sleeves.hide()
		lens.fov = 74.0
		lens.position = elder.position + Vector3.UP * ((3.14 - elder.bow * 0.73) * elder.scale.y + elder.lift)
		lens.rotation = Vector3(pitch, yaw, 0.0)
		var stashing := local.action == &"stash"
		hands.pose(local.velocity.length(), &"grab" if stashing else local.action, 1.0 - local.phase if stashing else local.phase, delta, target)
	elif _end and night.outcome == 1:
		_celebrate(delta)
	else:
		_follow(watching, night.actors[watching], yaw, zoom if watching == slot else maxf(zoom, 0.9), delta, lead)
		_unveil()
	player_fill.visible = slot != Night.TROLL and lens.get_cull_mask_value(PLAYER_LAYER)
	player_fill.light_energy = 0.62 * (1.0 - daylight)
	flare.aim(daylight)
	petrify.creep(night.seconds if hands.visible and night.harvest.full() else Night.DURATION, delta)
	moths.brush(night, slot, delta, audio)
	effects.play(night, delta, audio)
	_quiver(night.elapsed, delta)

func _tend(night: Night, slot: int, delta: float, audio: Audio) -> void:
	var local := night.actors[slot]
	if seeds.show_state(night, villagers, delta):
		audio.play(&"pour")
	var broken := statues.show_state(night.harvest)
	if broken >= 0 and local.pos.distance_to(Map.STATUES[broken]) < 20:
		audio.play(&"shatter")
		_rattle(Map.STATUES[broken], 0.8, 14.0)
	for index in _loads.size():
		var load := night.actors[index].load
		if load > _loads[index] and index == slot:
			audio.play(&"pluck")
		_loads[index] = load
	doors.open(smoothstep(0.98, 1.0, _glow), PackedFloat32Array([1.0, 1.0]) if _end and night.outcome == 1 else night.gates)
	if night.gates.count(1.0) > _opened:
		audio.play(&"gate")
	_opened = night.gates.count(1.0)
	if night.home_count() > _arrived:
		audio.play(&"home")
	_arrived = night.home_count()
	if _glow != night.harvest.fill():
		var ignited := _glow < 1.0
		_shine(move_toward(_glow, night.harvest.fill(), delta * 0.35))
		if ignited and _glow == 1.0:
			audio.play(&"ignite")

func _celebrate(delta: float) -> void:
	var stage := Map.point(Map.EXITS[1])
	elder.position = stage + TROPHY
	elder.rotation.y = 0.22
	for index in villagers.size():
		var dancer := villagers[index]
		dancer.show()
		dancer.position = stage + PARTY[index] + Vector3.UP * 0.16 * absf(sin(_party * 5.2 + index * 1.7))
		dancer.rotation.y = 0.5 * sin(_party * 2.6 + index * 2.1)
		dancer.animate(delta, 0.0, &"cheer", fposmod(_party * 0.8 + index * 0.27, 1.0))
	_party += delta
	sleeves.hide()
	_fade_player(0.0)
	cutaway.reset()
	compose(stage + Vector3(-0.9, 1.3, 7.1 - 0.9 * smoothstep(0.0, 4.0, _party)), stage + Vector3(-0.75, 1.75, 0.0), 57.0)

func _rattle(at: Vector2, power: float, reach: float) -> void:
	_trauma = maxf(_trauma, power * (1.0 - smoothstep(1.5, reach, Vector2(lens.position.x, lens.position.z).distance_to(at))))

func _quiver(time: float, delta: float) -> void:
	_trauma = move_toward(_trauma, 0.0, delta * 1.9)
	var kick := _trauma * _trauma * 0.085
	lens.h_offset = (lens.h_offset + kick * sin(time * 53.0)) * float(not calm)
	lens.v_offset = (lens.v_offset + kick * sin(time * 67.0 + 1.0)) * float(not calm)

func _enter(index: int, actor: Night.Actor, delta: float) -> void:
	_homing[index] = minf(1.0, _homing[index] + delta / HOMECOMING)
	var body := villagers[index]
	var exit := 0 if actor.pos.distance_to(Map.EXITS[0]) < actor.pos.distance_to(Map.EXITS[1]) else 1
	var doorway := Map.gate(exit) + Map.HOMEWARD[exit] * 0.6
	body.visible = _homing[index] < 1.0
	body.position = Map.point(actor.pos.lerp(doorway, _homing[index]))
	body.rotation.y = rotate_toward(body.rotation.y, atan2(Map.HOMEWARD[exit].x, Map.HOMEWARD[exit].y), GNOME_TURN_RATE * delta)
	body.animate(delta, actor.pos.distance_to(doorway) / HOMECOMING, &"run", 0.0)
	_feet[index] = body.position

func _unveil() -> void:
	for index in villagers.size():
		var veil := _veils[index]
		var amount := 0.0 if index == watching else 1.0 - smoothstep(0.7, 1.25, lens.position.distance_to(villagers[index].position + Vector3.UP * 0.55))
		if index == watching or amount == veil.amount and amount in [0.0, 1.0]:
			continue
		veil.amount = amount
		for part in veil.parts:
			part.set_instance_shader_parameter(&"zoom_fade", Vector4(lens.position.x, lens.position.y, lens.position.z, amount))

func _shine(fill: float) -> void:
	_glow = fill
	bazaar.kindle(fill)

func _fade_player(amount: float) -> void:
	lens.set_cull_mask_value(PLAYER_LAYER, amount < 1.0)
	var transition := amount > 0.0 and amount < 1.0
	if not transition and not _fading:
		return
	_fading = transition
	var eye := lens.position
	var fade := Vector4(eye.x, eye.y, eye.z, amount) if transition else Vector4.ZERO
	for mesh in _player_meshes:
		mesh.set_instance_shader_parameter(&"zoom_fade", fade)

func _follow(slot: int, local: Night.Actor, yaw: float, zoom: float, delta: float, lead: float) -> void:
	if _end:
		sleeves.hide()
		_fade_player(0.0)
		yaw = elder.rotation.y + 0.34
		_anchor = elder.position + Vector3.UP * 2.1
		compose(boom.follow(_anchor, _anchor, _anchor + Vector3(0, 0.35, 6.55).rotated(Vector3.UP, yaw), delta, 5.0), _anchor, 53.0)
		cutaway.apply(lens.position, _anchor)
		return
	var blend := 1.0 if delta == 0 else 1.0 - exp(-delta * 16)
	_carry = lerpf(_carry, 1.0 if local.captive else smoothstep(0, Night.AIR_TIME, _escape[slot]), blend)
	var hero := villagers[slot]
	var behind := elder.rotation.y + PI
	_leash = lerpf(_leash, clampf(angle_difference(behind, yaw), -LEASH, LEASH), 1.0 if delta == 0 else 1.0 - exp(-delta * 9.0))
	yaw = lerp_angle(yaw, behind + _leash, _carry)
	var height := 0.68 - hero.sneaking * 0.16 + 0.32 * hero.position.y
	var focus := Map.point(local.pos + local.velocity * lead, height) + Vector3.RIGHT.rotated(Vector3.UP, yaw) * 0.32
	var bag := elder.to_global(elder.sack_position()) + Vector3.UP * 0.32
	if _lifting == slot or _escape[slot] > 0.0:
		bag = hero.position + Vector3.UP * 0.52
		focus = bag
	_anchor = _anchor.lerp(focus.lerp(bag, _carry), blend)
	var angle := lerpf(deg_to_rad(14) - tilt, deg_to_rad(18), _carry)
	var requested := 0.0 if zoom == 0.0 else maxf(1.0 + zoom, 2.0 * zoom)
	var distance := lerpf(requested, clampf(3.9 * zoom, 3.4, 5.2), _carry)
	var easing := 1.0 - exp(-delta * 10.5)
	var travel := minf(8.5 * delta, absf(distance - _distance) * easing + delta * 0.08)
	_distance = move_toward(_distance, distance, travel) if delta else distance
	var back_axis := Vector2(sin(yaw), cos(yaw))
	var offset := Vector2(elder.position.x - _anchor.x, elder.position.z - _anchor.z)
	var forward := offset.dot(back_axis)
	var side := absf(offset.cross(back_axis))
	var obstruction := smoothstep(0.0, 0.7, forward) * (1.0 - smoothstep(1.45, 2.6, side))
	var limit := lerpf(_distance, maxf(0.0, forward - 1.72), obstruction * (1.0 - _carry))
	_clearance = minf(limit, _clearance + delta * 7.0) if delta else limit
	var reach := minf(_distance, _clearance)
	var shoulder := smoothstep(0.0, 1.2, reach)
	var survey := smoothstep(2.0, 4.8, reach) * (1.0 - _carry)
	var eyes := hero.position + Vector3.UP * (0.62 - hero.sneaking * 0.16 - hero.reaching * 0.06)
	var cycle := TAU * hero.stride - 0.11
	var run := smoothstep(0.25, 2.8, hero.pace) * (1.0 - 0.73 * hero.sneaking)
	run *= (1.0 - hero.jumping) * (1.0 - hero.dashing) * (1.0 - _carry) * float(not calm)
	var sway := cos(cycle - 0.08) * run
	var rise := -cos(2.0 * cycle) * run
	var sprint := smoothstep(3.0, 5.8, hero.pace)
	eyes += Vector3.RIGHT.rotated(Vector3.UP, yaw) * sway * 0.017
	eyes.y += rise * lerpf(0.008, 0.016, sprint)
	angle = lerpf(deg_to_rad(5) - tilt, angle, shoulder) + deg_to_rad(9) * survey
	angle -= lerpf(0.009, 0.014, sprint) * rise * (1.0 - shoulder)
	var back := Vector3.BACK.rotated(Vector3.RIGHT, -angle).rotated(Vector3.UP, yaw)
	var pivot := eyes.lerp(_anchor, shoulder)
	var desired := pivot + back * reach
	desired.y = maxf(desired.y, lerpf(0.36, 0.47, shoulder))
	var eye: Vector3 = boom.follow(eyes, pivot, desired, delta)
	var focus_point: Vector3 = eye - boom.turned(back, boom.swing) * maxf(0.28, boom.length)
	compose(eye, focus_point, lerpf(74.0, 62.0, shoulder) + 3.0 * survey)
	lens.rotate_object_local(Vector3.BACK, lerpf(0.008, 0.011, sprint) * sway * (1.0 - shoulder))
	_fade_player(1.0 - smoothstep(0.52, 1.12, boom.length))
	sleeves.pose(hero, local.action, local.phase, maxf(requested, boom.length), delta)
	cutaway.apply(eye, focus_point)
