extends Node3D

const Night := preload("../night.gd")
const Abilities := preload("abilities.gd")
const Troll := preload("troll.gd")
const Gnome := preload("../gnomes/gnome.gd")
const Audio := preload("../sound/sound.gd")
const HEARING := 24.0
const CRYSTALS := Vector3(0, 2.95, -0.3)
const WISPS := 3
const WISP_COLOR := Color("d8ffa0")

class Swarm:
	var view := MultiMeshInstance3D.new()
	var positions := PackedVector3Array()
	var velocities := PackedVector3Array()
	var spins := PackedVector3Array()
	var ages := PackedFloat32Array()
	var lives := PackedFloat32Array()
	var tints := PackedColorArray()
	var sizes := PackedFloat32Array()
	var drag: float
	var fall: float
	var _next := 0

	func _init(capacity: int, shape: Mesh, surface: Material, resistance: float, gravity: float) -> void:
		drag = resistance
		fall = gravity
		view.multimesh = MultiMesh.new()
		view.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		view.multimesh.use_colors = true
		view.multimesh.mesh = shape
		view.multimesh.instance_count = capacity
		view.material_override = surface
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		positions.resize(capacity)
		velocities.resize(capacity)
		spins.resize(capacity)
		ages.resize(capacity)
		lives.resize(capacity)
		sizes.resize(capacity)
		tints.resize(capacity)
		lives.fill(1.0)
		ages.fill(1.0)

	func spawn(at: Vector3, velocity: Vector3, life: float, tint: Color, size: float) -> void:
		positions[_next] = at
		velocities[_next] = velocity
		spins[_next] = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 9.0
		ages[_next] = 0.0
		lives[_next] = life
		tints[_next] = tint
		sizes[_next] = size
		_next = (_next + 1) % lives.size()

	func advance(delta: float) -> void:
		var calm := exp(-drag * delta)
		for index in lives.size():
			var age := ages[index] / lives[index]
			if age >= 1.0:
				if ages[index] < INF:
					view.multimesh.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
					ages[index] = INF
				continue
			ages[index] += delta
			velocities[index] = velocities[index] * calm + Vector3.DOWN * fall * delta
			positions[index] += velocities[index] * delta
			if positions[index].y < 0.02:
				positions[index].y = 0.02
				velocities[index] *= 0.3
				spins[index] *= 0.6
			var turn := spins[index] * ages[index]
			var scale := sizes[index] * (1.0 - smoothstep(0.75, 1.0, age)) * smoothstep(0.0, 0.06, age)
			view.multimesh.set_instance_transform(index, Transform3D(Basis.from_euler(turn).scaled(Vector3.ONE * scale), positions[index]))
			var tint := tints[index]
			tint.a *= 1.0 - smoothstep(0.55, 1.0, age)
			view.multimesh.set_instance_color(index, tint)

var _night: Night
var _shake := 0.0
var _lens: Camera3D
var _troll: Troll
var _villagers: Array[Gnome]
var _wave := MeshInstance3D.new()
var _mark := MeshInstance3D.new()
var _mark_surface := ShaderMaterial.new()
var _wave_surface := ShaderMaterial.new()
var _leaves: Swarm
var _motes: Swarm
var _dust: Swarm
var _glow := OmniLight3D.new()
var _wisps: Array[MeshInstance3D] = []
var _drift: Array[Vector3] = []
var _wisp_light := OmniLight3D.new()
var _action: StringName = &"idle"
var _phase := 0.0
var _origin := Vector3.ZERO
var _reach := 0.0
var _ring := 0.0
var _dazed := PackedFloat32Array()
var _shaken := PackedFloat32Array()
var _settled := false

func setup(troll: Troll, villagers: Array[Gnome], lens: Camera3D) -> void:
	_troll = troll
	_lens = lens
	_villagers = villagers
	_dazed.resize(Night.TROLL)
	_shaken.resize(Night.TROLL)
	var band := CylinderMesh.new()
	band.cap_top = false
	band.cap_bottom = false
	band.top_radius = 1.0
	band.bottom_radius = 1.0
	band.height = 2.6
	band.radial_segments = 96
	band.rings = 4
	_wave.mesh = band
	_wave_surface.shader = preload("wave.gdshader")
	_wave.material_override = _wave_surface
	_wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_wave)
	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE * Abilities.QUAKE_RANGE * 2.0
	_mark.mesh = disc
	_mark_surface.shader = preload("ring.gdshader")
	_mark_surface.set_shader_parameter(&"tint", Color("ffcf7a"))
	_mark.material_override = _mark_surface
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mark)
	var leaf := QuadMesh.new()
	leaf.size = Vector2(0.09, 0.14)
	var foliage := ShaderMaterial.new()
	foliage.shader = preload("leaf.gdshader")
	_leaves = Swarm.new(520, leaf, foliage, 1.9, 2.4)
	add_child(_leaves.view)
	var spark := QuadMesh.new()
	var light := ShaderMaterial.new()
	light.shader = preload("mote.gdshader")
	_motes = Swarm.new(300, spark, light, 1.4, 0.0)
	add_child(_motes.view)
	var haze := ShaderMaterial.new()
	haze.shader = preload("dust.gdshader")
	_dust = Swarm.new(600, spark, haze, 1.7, -0.25)
	add_child(_dust.view)
	_glow.light_specular = 0.0
	_glow.shadow_enabled = false
	add_child(_glow)
	var orb := SphereMesh.new()
	orb.radius = 0.055
	orb.height = 0.11
	var ember := StandardMaterial3D.new()
	ember.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ember.albedo_color = WISP_COLOR
	ember.emission_enabled = true
	ember.emission = WISP_COLOR
	ember.emission_energy_multiplier = 3.0
	for index in WISPS:
		var wisp := MeshInstance3D.new()
		wisp.mesh = orb
		wisp.material_override = ember
		wisp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(wisp)
		_wisps.append(wisp)
		_drift.append(Vector3.ZERO)
	_wisp_light.light_color = WISP_COLOR
	_wisp_light.light_specular = 0.0
	_wisp_light.omni_range = 4.5
	_wisp_light.omni_attenuation = 1.4
	add_child(_wisp_light)

func play(night: Night, delta: float, audio: Audio) -> void:
	if night != _night:
		_night = night
		_dazed.fill(0.0)
		_shaken.fill(0.0)
		_reach = 0.0
		_action = &"idle"
	var troll := night.actors[Night.TROLL]
	var kind := _troll.kind
	var before := _phase if _action == troll.action else 0.0
	_action = troll.action
	_phase = troll.phase
	var feet := Vector3(_troll.global_position.x, 0.0, _troll.global_position.z)
	_shake = maxf(0.0, _shake - delta * 1.6)
	if _action == &"roar":
		if before == 0.0 and _phase > 0.0 and _lens.global_position.distance_to(feet) < HEARING:
			audio.play(&"roar")
		if before < Abilities.ROAR_BLAST and _phase >= Abilities.ROAR_BLAST:
			_origin = feet
			_reach = Abilities.ROAR_RANGE
			_ring = 0.0
			_shake = 1.0
			for index in Night.TROLL:
				var gnome := night.actors[index]
				if gnome.exposed > 0.0 and not gnome.captive and gnome.pos.distance_to(troll.pos) <= Abilities.ROAR_RANGE:
					_shaken[index] = Abilities.ROAR_EXPOSURE
					_shed(_villagers[index].global_position + Vector3.UP * 0.4, 14, 1.4)
		if _phase > Abilities.ROAR_BLAST - 0.05 and _phase < 0.8:
			var mouth := _troll._head.global_position + _troll.global_basis.z * 0.9 - Vector3.UP * 0.25
			for count in 2:
				var spray := (_troll.global_basis.z + Vector3(randf_range(-0.35, 0.35), randf_range(-0.1, 0.2), randf_range(-0.35, 0.35))) * randf_range(3.0, 6.0)
				_dust.spawn(mouth, spray, randf_range(0.5, 0.9), Color(0.6, 0.68, 0.76, 0.09), randf_range(0.25, 0.55))
			if kind == Abilities.CRAG:
				var shard := _troll._body.to_global(CRYSTALS + Vector3(randf_range(-0.6, 0.6), randf_range(-0.3, 0.2), randf_range(-0.3, 0.3)))
				_motes.spawn(shard, Vector3(randf_range(-0.4, 0.4), randf_range(0.6, 1.8), randf_range(-0.4, 0.4)), randf_range(0.6, 1.2), Color(0.55, 0.9, 1.0, 0.9), randf_range(0.05, 0.1))
	if _action == &"leap":
		if before < Abilities.LEAP_TAKEOFF and _phase >= Abilities.LEAP_TAKEOFF:
			_kick(feet, 1.2, 40, 2.2)
			if _lens.global_position.distance_to(feet) < HEARING:
				audio.play(&"stomp")
		if before < Abilities.LEAP_LANDING and _phase >= Abilities.LEAP_LANDING:
			_origin = feet
			if _lens.global_position.distance_to(feet) < HEARING:
				audio.play(&"quake")
			_reach = Abilities.QUAKE_RANGE * 1.35
			_ring = 0.0
			_shake = 1.0
			_kick(feet, 1.6, 90, 4.6)
			for count in 70:
				var heading := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
				_leaves.spawn(feet + heading * randf_range(0.6, 1.8) + Vector3.UP * 0.05, heading * randf_range(2.0, 5.5) + Vector3.UP * randf_range(2.5, 6.0), randf_range(1.4, 2.6), Color(0.24, 0.2, 0.12).lerp(Color(0.31, 0.35, 0.17), randf()), randf_range(0.7, 1.3))
			for index in Night.TROLL:
				var gnome := night.actors[index]
				if gnome.action == &"stun" and gnome.phase < 0.1:
					_dazed[index] = Night.DAZE
	if _reach > 0.0:
		var previous := _ring
		_ring = minf(_reach, _ring + delta * Abilities.ROAR_SPEED)
		for index in Night.Map.THICKETS.size():
			var center: Vector2 = Night.Map.THICKETS[index]
			var distance := Vector2(_origin.x, _origin.z).distance_to(center)
			if distance > previous and distance <= _ring and night.thicket_intact(index):
				_shed(Night.Map.point(center, 0.3), 26, Night.Map.thicket_radius(index))
		for count in 8:
			var heading := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
			_dust.spawn(_origin + heading * _ring + Vector3.UP * 0.12, heading * 2.6 + Vector3.UP * randf_range(0.2, 0.8), randf_range(0.6, 1.1), Color(0.3, 0.3, 0.29, 0.22), randf_range(0.35, 0.7))
		_wave.position = _origin + Vector3.UP * 0.9
		_wave.scale = Vector3(_ring, 1.0, _ring)
		_wave_surface.set_shader_parameter(&"strength", (1.0 - smoothstep(0.55, 1.0, _ring / _reach)) * smoothstep(0.0, 0.6, _ring))
		_wave_surface.set_shader_parameter(&"tint", Color("9fe4ff") if kind == Abilities.CRAG else Color("b8a26a"))
		if is_equal_approx(_ring, _reach):
			_reach = 0.0
	_wave.visible = _reach > 0.0
	var leaping := _action == &"leap" and _phase < Abilities.LEAP_LANDING
	_mark.visible = leaping
	if leaping:
		var landing := troll.pos + troll.face * Abilities.LEAP_DISTANCE * (1.0 - Abilities.flight(_phase))
		_mark.position = Night.Map.point(landing, 0.06)
		_mark_surface.set_shader_parameter(&"strength", smoothstep(0.0, Abilities.LEAP_TAKEOFF, _phase))
	for index in Night.TROLL:
		_shaken[index] = maxf(0.0, _shaken[index] - delta)
		_dazed[index] = maxf(0.0, _dazed[index] - delta)
		if _dazed[index] > 0.0 and fmod(_dazed[index], 0.12) < delta:
			var crown := _villagers[index].global_position + Vector3.UP * 0.95
			var orbit := Vector3.FORWARD.rotated(Vector3.UP, _dazed[index] * 9.0)
			_motes.spawn(crown + orbit * 0.24, orbit.cross(Vector3.UP) * 1.3, 0.45, Color(1.0, 0.9, 0.55, 0.8), 0.13)
	var tremble := _shake * _shake * 0.09 * (1.0 - smoothstep(4.0, 14.0, _lens.global_position.distance_to(_origin)))
	_lens.h_offset = tremble * sin(Time.get_ticks_msec() * 0.061)
	_lens.v_offset = tremble * sin(Time.get_ticks_msec() * 0.047 + 1.3)
	idle(delta)

func idle(delta: float) -> void:
	var kind := _troll.kind
	_leaves.advance(delta)
	_motes.advance(delta)
	_dust.advance(delta)
	var roar := _phase if _action == &"roar" else 0.0
	var flare := smoothstep(Abilities.ROAR_BLAST - 0.1, Abilities.ROAR_BLAST, roar) * (1.0 - smoothstep(0.6, 1.0, roar))
	_glow.visible = kind == Abilities.CRAG
	_glow.global_position = _troll._body.to_global(CRYSTALS)
	_glow.light_color = Color("8fe3ff")
	_glow.omni_range = 3.0 + 7.0 * flare
	_glow.light_energy = 0.45 + 0.12 * sin(Time.get_ticks_msec() * 0.0023) + 4.5 * flare
	_float(kind == Abilities.BOG and _troll.visible, delta)

func dazed(slot: int) -> bool:
	return _dazed[slot] > 0.0

func shaken(slot: int) -> bool:
	return _shaken[slot] > 0.0

func _shed(at: Vector3, count: int, spread: float) -> void:
	for index in count:
		var heading := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		var color := Color(0.17, 0.25, 0.1).lerp(Color(0.38, 0.42, 0.16), randf())
		_leaves.spawn(at + heading * randf() * spread * 0.6 + Vector3.UP * randf_range(0.0, 0.5), (heading + (at - _origin).normalized()) * randf_range(1.0, 3.6) + Vector3.UP * randf_range(1.6, 4.2), randf_range(1.6, 3.0), color, randf_range(0.8, 1.4))

func _kick(at: Vector3, radius: float, count: int, speed: float) -> void:
	for index in count:
		var heading := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		_dust.spawn(at + heading * radius * randf_range(0.5, 1.0) + Vector3.UP * 0.15, heading * speed * randf_range(0.4, 1.0) + Vector3.UP * randf_range(0.3, 1.4), randf_range(0.8, 1.6), Color(0.29, 0.27, 0.24, 0.3), randf_range(0.4, 0.9))

func _float(shown: bool, delta: float) -> void:
	_wisp_light.visible = shown
	var crown := _troll._head.global_position + Vector3.UP * 0.75
	var center := Vector3.ZERO
	for index in WISPS:
		var wisp := _wisps[index]
		wisp.visible = shown
		var angle := Time.get_ticks_msec() * 0.0011 * (1.0 + 0.23 * index) + index * TAU / WISPS
		var home := crown + Vector3(cos(angle) * 1.05, 0.22 * sin(angle * 1.7 + index), sin(angle) * 1.05)
		_drift[index] = _drift[index].lerp((home - wisp.global_position) * 3.2, minf(1.0, delta * 4.0))
		wisp.global_position = wisp.global_position + _drift[index] * delta if _settled else home
		center += wisp.global_position / WISPS
		if shown and randf() < delta * 14.0:
			_motes.spawn(wisp.global_position, Vector3(randf_range(-0.1, 0.1), randf_range(-0.2, 0.05), randf_range(-0.1, 0.1)), randf_range(0.5, 0.9), Color(WISP_COLOR, 0.6), 0.09)
	_settled = shown
	_wisp_light.global_position = center
	_wisp_light.light_energy = 0.9 + 0.2 * sin(Time.get_ticks_msec() * 0.004)
