extends Node
class_name HunterPower

enum Kind { WARDEN, LORD, FROST, HARVEST, CROW, WITCH }

const FrostStorm := preload("res://scenes/player/frost_storm.gd")
const CurseEffects := preload("res://scenes/player/curse_effects.gd")
const TITLES := ["Charge", "Requiem", "Icefall", "Briars", "Night flight", "Mirror"]
const HINTS := [
	"Charge straight ahead.",
	"Slow nearby hiders who aren't crouching.",
	"Freeze a lane ahead.",
	"Lay a patch of grasping thorns.",
	"Dive forward. Aim to steer.",
	"Summon a double that drains stamina."
]
const CONDITIONS := ["", "Haunted", "Freezing", "Snared", "", "Drained"]
const CUES: Array[StringName] = [&"Dash", &"Haunt", &"Frost", &"Snare", &"Shadow", &"Shadow"]
const RECHARGE := [8.0, 10.0, 10.0, 9.0, 7.0, 10.0]
const WINDUP := [0.0, 0.55, 0.42, 0.65, 0.0, 0.7]
const DISTANCE := [8.0, 0.0, 8.0, 4.5, 7.0, 5.0]
const LINGER := [0.0, 0.0, 0.0, 3.0, 0.0, 4.0]
const DURATION := [0.0, 1.8, 1.65, 1.3, 0.0, 1.6]

var character: CharacterBody3D
var kind: Kind
var cast_age: float:
	get:
		return (GameState.simulation_msec - _cast_at) * 0.001
var cooldown: float:
	get:
		return maxf(0.0, RECHARGE[kind] - cast_age)
var status: int = -1
var speed_scale: float:
	get:
		if status == -1:
			return 1.0
		var remaining := (_release_at - GameState.simulation_msec) * 0.001
		var penalty: float = [0.0, 0.38, 0.92, 0.78, 0.0, 0.48][status]
		return 1.0 - penalty * smoothstep(0.0, DURATION[status] * 0.8, remaining)
var rush_velocity: Vector3:
	get:
		if not character.is_hunter or character.is_stunned or character.is_dead:
			return Vector3.ZERO
		if kind == Kind.WARDEN and cast_age < 0.65:
			return _direction * (14.0 - 6.0 * smoothstep(0.43, 0.65, cast_age))
		if kind == Kind.CROW and cast_age < 0.45:
			return character.model.global_basis.z.normalized() * (18.0 - 10.0 * smoothstep(0.22, 0.45, cast_age))
		return Vector3.ZERO

var _cast_at := -60000
var _release_at := 0
var _origin: Vector3
var _direction: Vector3
var _length: float
var _affected: Array[int] = []

func _init(actor: CharacterBody3D) -> void:
	character = actor
	set_physics_process(false)

func reset() -> void:
	_cast_at = -60000
	status = -1
	_affected.clear()
	set_physics_process(false)

func request_cast() -> void:
	if cooldown <= 0.0:
		_request.rpc_id(1)

@rpc("any_peer", "call_local", "reliable")
func _request() -> void:
	if not multiplayer.is_server() or multiplayer.get_remote_sender_id() != character.get_multiplayer_authority():
		return
	if not character.is_hunter or character.peer_id != GameState.hunter_peer_id or cooldown > 0.0 or not _can_act():
		return
	var forward: Vector3 = character.model.global_basis.z.slide(Vector3.UP).normalized()
	var selected: int = character.looks.outfit_index
	var origin := character.global_position
	var extent: float = DISTANCE[selected]
	if extent > 0.0:
		var start := origin + Vector3.UP * 0.8
		var hit := _obstacle(start, start + forward * extent)
		if not hit.is_empty():
			extent = maxf(0.0, start.distance_to(hit.position) - 0.12)
	_cast.rpc(selected, origin, forward, extent)

func _can_act() -> bool:
	return GameState.game_state == GameState.State.STARTED and GameState.can_player_act(character.peer_id) \
		and not character.is_dead and not character.is_stunned

func _obstacle(start: Vector3, end: Vector3) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(start, end, 1)
	ray.hit_from_inside = true
	return character.space.intersect_ray(ray)

@rpc("authority", "call_local", "reliable")
func _cast(selected: Kind, origin: Vector3, forward: Vector3, extent: float) -> void:
	kind = selected
	_cast_at = GameState.simulation_msec
	_origin = origin
	_direction = forward
	_length = extent
	_affected.clear()
	set_physics_process(multiplayer.is_server() and WINDUP[kind] > 0.0)
	CastleAudio.play_action(character.attack_audio_player, CUES[kind])
	if DisplayServer.get_name() == "headless":
		return
	if kind == Kind.FROST:
		FrostStorm.cast(character, origin, forward, extent)
	else:
		CurseEffects.cast(character, kind, origin, forward, extent)

func _physics_process(_delta: float) -> void:
	if not _can_act():
		status = -1
		set_physics_process(false)
		return
	if status != -1:
		if GameState.simulation_msec >= _release_at:
			status = -1
			set_physics_process(false)
		return
	if cast_age < WINDUP[kind]:
		return
	var center := _origin
	if kind == Kind.HARVEST or kind == Kind.WITCH:
		center += _direction * _length
	for target: CharacterBody3D in get_tree().get_nodes_in_group("players"):
		if target.is_hunter or target.is_dead or _affected.has(target.peer_id) or not GameState.can_player_act(target.peer_id):
			continue
		if _in_zone(target, center):
			_affected.append(target.peer_id)
			target.hunter_power._afflict.rpc(kind)
	if cast_age >= WINDUP[kind] + LINGER[kind]:
		set_physics_process(false)

func _in_zone(target: CharacterBody3D, center: Vector3) -> bool:
	var offset := target.global_position - center
	if absf(offset.y) > 1.4:
		return false
	offset.y = 0.0
	match kind:
		Kind.LORD:
			if target.is_crouching or offset.length_squared() > 36.0:
				return false
		Kind.FROST:
			var along := offset.dot(_direction)
			if along < 0.0 or along > _length or absf(offset.cross(_direction).y) > 1.6:
				return false
		Kind.HARVEST:
			if target.global_position.y > center.y + 0.45 or offset.length_squared() > 2.2 * 2.2:
				return false
		Kind.WITCH:
			if offset.length_squared() > 1.65 * 1.65:
				return false
	return _obstacle(center + Vector3.UP * 0.75, target.global_position + Vector3.UP * 0.75).is_empty()

@rpc("authority", "call_local", "reliable")
func _afflict(source: Kind) -> void:
	status = source
	_release_at = GameState.simulation_msec + roundi(DURATION[source] * 1000)
	if source == Kind.WITCH:
		character.stamina = maxf(0.0, character.stamina - 24.0)
	if source == Kind.FROST and DisplayServer.get_name() != "headless":
		FrostStorm.chill(character, DURATION[source])
	set_physics_process(true)
