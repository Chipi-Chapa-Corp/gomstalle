extends CharacterBody3D

const KnightRigScript := preload("res://scenes/actors/knight_rig.gd")
const GnomeRigScript := preload("res://scenes/actors/gnome_rig.gd")
const PerkCatalogScript := preload("res://scripts/game/perk_catalog.gd")
const BazaarLayoutScript := preload("res://scripts/game/map_layout.gd")
const PetrifyScript := preload("res://scenes/map/vfx/glints/petrify.gd")
const FlareScript := preload("res://scenes/map/vfx/glints/flare.gd")

signal action_requested(actor_peer_id: int, action_name: StringName, payload: Dictionary)
signal footprint_stepped(actor_peer_id: int, step_position: Vector3, step_yaw: float, lifetime: float, bright: bool)
signal afk_giggled(actor_peer_id: int, actor_position: Vector3)
signal plunge_shockwave(actor_peer_id: int, impact_position: Vector3)

const NETWORK_SYNC_INTERVAL := 0.05
const POSITION_SYNC_EPSILON_SQ := 0.0001
const YAW_SYNC_EPSILON := 0.005
const SPEED_SYNC_EPSILON := 0.05
const REMOTE_INTERPOLATION_SPEED := 16.0
const REMOTE_SNAP_DISTANCE_SQ := 16.0

const KNIGHT_RADIUS := 0.42
const KNIGHT_HEIGHT := 2.1
const GNOME_RADIUS := 0.24
const GNOME_STAND_HEIGHT := 0.72
const GNOME_CROUCH_HEIGHT := 0.50
const COLLIDER_LERP_SPEED := 18.0

const KNIGHT_WALK_SPEED := 5.2
const KNIGHT_SPRINT_SPEED := 6.5
const GNOME_WALK_SPEED := 3.8
const GNOME_SPRINT_SPEED := 6.1
const GNOME_CROUCH_SPEED := 2.5
const SPIRIT_WALK_SPEED := 5.6
const SPIRIT_SPRINT_SPEED := 8.2

const KNIGHT_JUMP_VELOCITY := 5.2
const GNOME_JUMP_VELOCITY := 5.6
const COYOTE_TIME := 0.12
const GROUND_ACCEL := 26.0
const AIR_ACCEL := 10.0

const FALL_STAGGER_MIN_HEIGHT := 2.6
const GNOME_FALL_STAGGER := 0.65
const KNIGHT_FALL_STAGGER := 1.0
const SOFT_LANDING_BOOST_DURATION := 1.5
const SOFT_LANDING_BOOST_MULT := 1.2
const SOFT_LANDING_COOLDOWN := 25.0

const MAX_STAMINA := 100.0
const GNOME_STAMINA_DRAIN := 22.0
const KNIGHT_STAMINA_DRAIN := 16.0
const STAMINA_REGEN_MOVE := 18.0
const STAMINA_REGEN_IDLE := 28.0
const SPRINT_RECOVERY_THRESHOLD := 15.0

const KNIGHT_ATTACK_COOLDOWN := 0.9
const KNIGHT_LUNGE_SPEED := 7.6
const KNIGHT_LUNGE_DURATION := 0.22
const KNIGHT_SNIFF_COOLDOWN := 10.5
const KNIGHT_ROAR_COOLDOWN := 13.5
const KNIGHT_LEAP_COOLDOWN := 7.5
const KNIGHT_LEAP_SPEED := 11.2
const KNIGHT_LEAP_UP_SPEED := 4.6
const KNIGHT_CHARGE_COOLDOWN := 11.5
const KNIGHT_CHARGE_SPEED := 10.5
const KNIGHT_CHARGE_DURATION := 0.72

const GNOME_DASH_COOLDOWN := 3.5
const GNOME_DASH_SPEED := 11.8
const GNOME_DASH_DURATION := 0.30
const GNOME_SNARE_COOLDOWN := 14.0
const GNOME_WRIGGLE_COOLDOWN := 0.45
const FREEZE_COOLDOWN := 2.5
const INPUT_BUFFER := 0.15
const BREW_DURATION := 6.0
const BREW_SPEED_MULT := 1.32
const GADGET_USE_COOLDOWN := 0.35
const BOT_INTERACT_PULSE_INTERVAL := 0.35

const FOOTPRINT_WALK_STEP := 1.75
const FOOTPRINT_SPRINT_STEP := 1.35
const AFK_GIGGLE_THRESHOLD := 18.0
const AFK_GIGGLE_REPEAT_RESET := 10.0

const MOUSE_SENSITIVITY := 0.0026
const KNIGHT_EYE_HEIGHT := 1.95
const KNIGHT_STOOP_EYE_HEIGHT := 1.45
const KNIGHT_THIRD_PIVOT_Y := 1.75
const KNIGHT_THIRD_DISTANCE := 3.4
const KNIGHT_THIRD_SHOULDER := 0.38
const GNOME_STAND_PIVOT_Y := 0.62
const GNOME_CROUCH_PIVOT_Y := 0.44
const GNOME_CAM_DISTANCE := 2.75
const GNOME_CROUCH_CAM_DISTANCE := 2.3
const CAMERA_WALL_MARGIN := 0.18
const CAMERA_SMOOTH_SPEED := 18.0

@onready var collider: CollisionShape3D = $CollisionShape3D
@onready var camera: Camera3D = $Camera3D
@onready var name_label: Label3D = $Label3D

var peer_id: int = 1
var is_bot: bool = false
var is_hunter: bool = false
var display_name: String = ""
var knight_archetype: int = GameState.KnightArchetype.ROYAL_KNIGHT
var gnome_hat_index: int = 0
var active_perks: Array[StringName] = []
var gnome_mods: Dictionary = PerkCatalogScript.build_gnome_modifiers([])
var knight_mods: Dictionary = PerkCatalogScript.build_knight_modifiers([])

var actor_state: StringName = &"free"
var capture_count: int = 0
var carried_victim_id: int = -1
var held_relic: bool = false
var held_relic_index := -1
var held_gadget: StringName = &""
var mushroom_count: int = 0
var stamina: float = MAX_STAMINA
var stun_remaining: float = 0.0
var landing_end_frame := 0
var stoop_remaining: float = 0.0
var ability_cooldown: float = 0.0
var snare_cooldown: float = 0.0
var attack_cooldown: float = 0.0
var silent_sprint_timer: float = 0.0
var speed_boost_timer: float = 0.0
var afk_still_timer: float = 0.0

var soft_landing_cooldown: float = 0.0
var is_crouched: bool = false
var is_frozen: bool = false
var is_lockpicking: bool = false
var freeze_nerves: float = 1.0
var freeze_cooldown: float = 0.0
var deposited_this_hold := false
var _press_frame := -1
var _press_position := Vector3.ZERO
var interaction_position: Vector3:
	get:
		return _press_position if _press_frame > _last_motion_frame else global_position
var is_interacting: bool = false:
	set(value):
		is_interacting = value
		if not value:
			_press_frame = -1
			deposited_this_hold = false
var consumed_jump := false
var first_person_mode: bool = true
var speed_boost_multiplier: float = SOFT_LANDING_BOOST_MULT
var slow_remaining: float = 0.0
var slow_multiplier: float = 1.0
var wriggle_sway_strength: float = 0.0

var visual_root: Node3D
var knight_rig: Node3D
var gnome_rig: Node3D
var _petrify: MeshInstance3D
var _flare: MultiMeshInstance3D
var body_yaw: float = 0.0
var camera_yaw: float = 0.0
var camera_pitch: float = -0.12

var _gravity: float = 12.0
var _capsule_shape: CapsuleShape3D
var _headroom_shape: CylinderShape3D
var _headroom_query: PhysicsShapeQueryParameters3D
var _sprint_exhausted: bool = false
var _coyote_timer: float = 0.0
var _was_on_floor: bool = true
var _airborne_peak_y: float = 0.0
var _step_distance_accum: float = 0.0
var _anim_phase: float = 0.0
var _action_anim_timer: float = 0.0
var _action_anim_duration: float = 0.4
var _override_action: StringName = &""
var _gadget_cooldown: float = 0.0
var _lunge_timer: float = 0.0
var _lunge_direction: Vector3 = Vector3.FORWARD
var _dash_timer: float = 0.0
var _pending_boots_frame := -1
var _boots_start_frame := -1
var _pending_brew_frame := -1
var _brew_start_frame := -1
var _dash_direction: Vector3 = Vector3.FORWARD
var _charge_timer: float = 0.0
var _charge_direction: Vector3 = Vector3.FORWARD
var _leap_active: bool = false
var _wriggle_phase: float = 0.0
var _buffered_power := Callable()
var _pending_actions: Dictionary = {}
var gadget_revision := 0
var _built_rig_hunter: bool = false
var _built_rig_hat: int = -1
var _has_built_rig: bool = false

var _bot_move_dir: Vector3 = Vector3.ZERO
var _bot_look_yaw: float = 0.0
var _bot_sprint: bool = false
var _bot_crouch: bool = false
var _bot_jump: bool = false
var _bot_primary: bool = false
var _bot_secondary: bool = false
var _bot_interact: bool = false
var _bot_prev_interact: bool = false
var _bot_interact_pulse_timer: float = 0.0
var _bot_power: bool = false
var _bot_snare: bool = false

var _sync_accumulator: float = 0.0
var _last_synced_position: Vector3 = Vector3.ZERO
var _last_synced_yaw: float = 0.0
var _last_synced_speed: float = 0.0
var _last_synced_crouch: bool = false
var _last_synced_action: StringName = &"idle"
var _has_pending_settle: bool = false
var _future_settle := Callable()
var teleport_revision := 0
var teleport_destination := Vector3.ZERO
var _last_motion_frame := -1
var _input_reference_frame := -1
var _input_reference_position := Vector3.ZERO

var _remote_target_position: Vector3 = Vector3.ZERO
var _remote_previous_position: Vector3 = Vector3.ZERO
# Accepted motion frames are strictly increasing. Keep each segment's start
# until the host resolves delivery, even if several packets arrive in one poll.
var _carry_steps: Dictionary[int, Vector3] = {}
var _remote_target_yaw: float = 0.0
var _remote_target_speed: float = 0.0
var _remote_current_speed: float = 0.0
var _remote_target_action: StringName = &"idle"

func _on_before_spawn(data: Dictionary) -> void:
	peer_id = int(data.get("peer_id", 1))
	is_bot = bool(data.get("is_bot", false))
	is_hunter = bool(data.get("is_hunter", GameState.is_peer_hunter(peer_id)))
	display_name = str(data.get("name", ""))
	if data.has("archetype"):
		knight_archetype = int(data["archetype"])
	elif GameState.peer_archetypes.has(peer_id):
		knight_archetype = int(GameState.peer_archetypes[peer_id])
	elif not is_bot and peer_id == _local_peer_id():
		knight_archetype = GameState.local_knight_archetype
	if data.has("hat_index"):
		gnome_hat_index = int(data["hat_index"])
	elif GameState.peer_hats.has(peer_id):
		gnome_hat_index = int(GameState.peer_hats[peer_id])
	elif not is_bot and peer_id == _local_peer_id():
		gnome_hat_index = GameState.local_gnome_hat
	else:
		gnome_hat_index = absi(peer_id) % GnomeRigScript.HAT_STYLES.size()
	set_multiplayer_authority(1 if is_bot else peer_id)
	if data.has("position"):
		position = data["position"]

func _enter_tree() -> void:
	GameState.state_changed.connect(_on_game_state_changed)
	GameState.match_phase_changed.connect(_on_match_phase_changed)

func _ready() -> void:
	_gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
	_capsule_shape = collider.shape.duplicate() as CapsuleShape3D
	collider.shape = _capsule_shape

	_headroom_shape = CylinderShape3D.new()
	_headroom_shape.radius = 0.20
	_headroom_shape.height = 0.24
	_headroom_query = PhysicsShapeQueryParameters3D.new()
	_headroom_query.shape = _headroom_shape
	_headroom_query.collision_mask = 1
	_headroom_query.collide_with_bodies = true
	_headroom_query.collide_with_areas = false

	visual_root = Node3D.new()
	visual_root.name = "VisualRoot"
	add_child(visual_root)

	var initial_perks: Array = GameState.get_peer_perks(peer_id, is_hunter)
	apply_role_and_perks(is_hunter, initial_perks, knight_archetype, gnome_hat_index)
	_refresh_name_label()

	_last_synced_position = position
	_remote_target_position = position
	_remote_previous_position = position
	_airborne_peak_y = global_position.y

	if _is_local_human():
		camera.set_as_top_level(true)
		camera.make_current()
		_petrify = PetrifyScript.new()
		_petrify.name = "PetrifyVignette"
		camera.add_child(_petrify)
		_flare = FlareScript.new()
		_flare.name = "SunriseFlare"
		camera.add_child(_flare)
		name_label.visible = false
		set_process(false)
		set_physics_process(true)
		set_process_unhandled_input(true)
		_snap_camera()
	elif is_multiplayer_authority():
		camera.current = false
		name_label.visible = true
		set_process(false)
		set_physics_process(true)
		set_process_unhandled_input(false)
	else:
		camera.current = false
		name_label.visible = true
		set_process_unhandled_input(false)
		set_process(true)

func _exit_tree() -> void:
	if GameState.state_changed.is_connected(_on_game_state_changed):
		GameState.state_changed.disconnect(_on_game_state_changed)
	if GameState.match_phase_changed.is_connected(_on_match_phase_changed):
		GameState.match_phase_changed.disconnect(_on_match_phase_changed)
	if _is_local_human() and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func apply_role_and_perks(
	hunter_flag: bool,
	perks: Array,
	archetype: int = GameState.KnightArchetype.ROYAL_KNIGHT,
	hat_index: int = 0
) -> void:
	is_hunter = hunter_flag
	knight_archetype = archetype
	gnome_hat_index = hat_index
	active_perks = PerkCatalogScript.sanitize_loadout(is_hunter, perks)
	gnome_mods = PerkCatalogScript.build_gnome_modifiers(active_perks) if not is_hunter else PerkCatalogScript.build_gnome_modifiers([])
	knight_mods = PerkCatalogScript.build_knight_modifiers(active_perks) if is_hunter else PerkCatalogScript.build_knight_modifiers([])

	if is_hunter:
		is_crouched = false
		first_person_mode = true
		held_relic = false
		held_relic_index = -1
		held_gadget = &""
		mushroom_count = 0
	else:
		carried_victim_id = -1
		wriggle_sway_strength = 0.0
		first_person_mode = false

	_apply_collider_shape(true)
	_rebuild_visual_rig()
	_refresh_name_label()
	if _is_local_human():
		_snap_camera()

func set_bot_inputs(
	move_dir: Vector3,
	look_yaw: float,
	want_sprint: bool,
	want_crouch: bool,
	want_jump: bool,
	want_primary: bool,
	want_secondary: bool,
	want_interact: bool,
	want_power: bool,
	want_snare: bool
) -> void:
	var flat_dir := Vector3(move_dir.x, 0.0, move_dir.z)
	_bot_move_dir = flat_dir.normalized() if flat_dir.length_squared() > 1.0 else flat_dir
	_bot_look_yaw = look_yaw
	_bot_sprint = want_sprint
	_bot_crouch = want_crouch
	if want_jump:
		_bot_jump = true
	if want_primary:
		_bot_primary = true
	if want_secondary:
		_bot_secondary = true
	_bot_interact = want_interact
	if want_power:
		_bot_power = true
	if want_snare:
		_bot_snare = true

func set_actor_state(new_state: StringName) -> void:
	actor_state = new_state
	if is_multiplayer_authority():
		_buffered_power = Callable()
	if actor_state != &"free":
		set_frozen_statue(false)
		visual_root.position = Vector3.ZERO
	if actor_state != &"caged":
		is_lockpicking = false
		_dash_timer = 0.0
		if actor_state == &"carried" and _pending_actions.has(&"power"):
			ability_cooldown = 0.0
		is_interacting = false
		is_crouched = false
		afk_still_timer = 0.0
		_remote_target_speed = 0.0
		_remote_current_speed = 0.0
		_remote_target_action = &"idle"
	if actor_state == &"carried":
		collider.disabled = true
		velocity = Vector3.ZERO
	elif actor_state == &"spirit":
		collider.disabled = false
		collision_layer = 0
		stun_remaining = 0.0
		stamina = MAX_STAMINA
	else:
		collider.disabled = false
		collision_layer = 2
	if gnome_rig != null:
		gnome_rig.set_crouched(is_crouched)
		gnome_rig.set_spirit_mode(actor_state == &"spirit")

func take_carry_path(endpoint: Vector3, press_frame: int = -1) -> PackedVector3Array:
	if is_multiplayer_authority():
		return PackedVector3Array([global_position - get_position_delta(), endpoint])
	var path := PackedVector3Array()
	for frame in _carry_steps:
		path.append(_carry_steps[frame])
		# A reliable tap can arrive after newer movement from the same poll.
		if press_frame > 0 and frame >= press_frame:
			break
	if path.is_empty() or press_frame > _last_motion_frame:
		path.append(global_position)
	path.append(endpoint)
	_carry_steps.clear()
	return path

func set_carrying_victim(victim_peer_id: int, wriggle_strength: float = 0.0) -> void:
	if victim_peer_id != carried_victim_id:
		_carry_steps.clear()
	carried_victim_id = victim_peer_id
	wriggle_sway_strength = wriggle_strength if carried_victim_id != -1 else 0.0
	if knight_rig != null:
		knight_rig.set_carrying_gnome(carried_victim_id != -1, wriggle_sway_strength)

func set_held_relic(carrying_relic: bool, relic_index: int = -1) -> void:
	held_relic = carrying_relic
	held_relic_index = relic_index
	_sync_gnome_held_visual()

func set_held_gadget(gadget_kind: StringName, revision: int = -1) -> void:
	if revision >= 0 and revision < gadget_revision:
		return
	gadget_revision = revision if revision >= 0 else gadget_revision + 1
	held_gadget = gadget_kind
	_sync_gnome_held_visual()

func set_mushroom_count(new_count: int) -> void:
	mushroom_count = maxi(new_count, 0)
	_sync_gnome_held_visual()

func set_first_person_mode(enabled: bool) -> void:
	if not is_hunter:
		return
	first_person_mode = enabled
	if knight_rig != null:
		knight_rig.set_first_person(_is_local_human() and first_person_mode)
	if _is_local_human():
		_snap_camera()

func set_frozen_statue(frozen: bool) -> void:
	if is_hunter:
		frozen = false
	if is_frozen == frozen:
		return
	is_frozen = frozen
	if is_frozen:
		is_crouched = false
		is_interacting = false
		velocity = Vector3.ZERO
		freeze_nerves = 1.0
	if gnome_rig != null:
		gnome_rig.set_crouched(is_crouched)
		gnome_rig.set_frozen_statue(is_frozen)
	if name_label != null:
		name_label.visible = not _is_local_human() and not is_frozen

func apply_stun(duration: float, landing: bool = false) -> void:
	if actor_state == &"spirit":
		return
	set_frozen_statue(false)
	if multiplayer.is_server() and not is_multiplayer_authority():
		if landing and _last_motion_frame >= 0:
			landing_end_frame = _last_motion_frame + roundi(duration * Engine.physics_ticks_per_second)
		elif stun_remaining <= 0.0 or landing_end_frame > 0:
			landing_end_frame = 0
			teleport_to(global_position)
	is_interacting = false
	stun_remaining = maxf(stun_remaining, duration)
	_lunge_timer = 0.0
	_dash_timer = 0.0
	_charge_timer = 0.0
	_leap_active = false

func apply_stoop(duration: float) -> void:
	stoop_remaining = maxf(stoop_remaining, duration)

func apply_slow(duration: float, multiplier: float) -> void:
	slow_remaining = maxf(slow_remaining, duration)
	slow_multiplier = minf(slow_multiplier, clampf(multiplier, 0.2, 1.0))

func apply_speed_boost(duration: float, multiplier: float) -> void:
	speed_boost_timer = maxf(speed_boost_timer, duration)
	speed_boost_multiplier = maxf(speed_boost_multiplier, multiplier)

func trigger_aura(color: Color, duration: float) -> void:
	if knight_rig != null:
		knight_rig.set_aura(color, duration)
	if gnome_rig != null:
		gnome_rig.set_aura(color, duration)

func get_aim_origin() -> Vector3:
	if is_hunter:
		var eye_height := KNIGHT_STOOP_EYE_HEIGHT if stoop_remaining > 0.0 else KNIGHT_EYE_HEIGHT
		return global_position + Vector3(0.0, eye_height, 0.0)
	var pivot_height := GNOME_CROUCH_PIVOT_Y if is_crouched else GNOME_STAND_PIVOT_Y
	return global_position + Vector3(0.0, pivot_height, 0.0)

func get_aim_direction() -> Vector3:
	var aim_basis := Basis.from_euler(Vector3(camera_pitch, camera_yaw, 0.0), EULER_ORDER_YXZ)
	return (-aim_basis.z).normalized()

func teleport_to(target_position: Vector3, revision: int = -1) -> void:
	if revision >= 0:
		teleport_revision = revision
	elif multiplayer.is_server():
		teleport_revision += 1
	teleport_destination = target_position
	_carry_steps.clear()
	set_frozen_statue(false)
	is_interacting = false
	global_position = target_position
	visual_root.position = Vector3.ZERO
	velocity = Vector3.ZERO
	_last_motion_frame = -1
	_input_reference_frame = -1
	_step_distance_accum = 0.0
	afk_still_timer = 0.0
	_airborne_peak_y = global_position.y
	_was_on_floor = true
	_last_synced_position = position
	_remote_target_position = position
	_remote_previous_position = position
	_remote_target_action = &"idle"
	_remote_target_speed = 0.0
	_remote_current_speed = 0.0
	_has_pending_settle = true
	if _future_settle.is_valid():
		var settled := _future_settle
		_future_settle = Callable()
		settled.call()
	if _is_local_human():
		_snap_camera()

func _unhandled_input(event: InputEvent) -> void:
	if not _is_local_human() or GameState.is_paused:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_V and is_hunter:
			set_first_person_mode(not first_person_mode)
			return
	if event is InputEventMouseButton and event.pressed and _should_capture_mouse():
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var sensitivity := MOUSE_SENSITIVITY * Settings.look_speed
		camera_yaw -= event.relative.x * sensitivity
		var min_pitch := -1.35 if (is_hunter and first_person_mode) else -1.12
		var max_pitch := 1.35 if (is_hunter and first_person_mode) else 0.92
		camera_pitch = clampf(camera_pitch - event.relative.y * sensitivity, min_pitch, max_pitch)

func _process(delta: float) -> void:
	if is_multiplayer_authority():
		return
	var blend_weight := 1.0 - exp(-REMOTE_INTERPOLATION_SPEED * delta)
	if actor_state == &"free" or actor_state == &"spirit":
		visual_root.position = visual_root.position.lerp(Vector3.ZERO, blend_weight)
		if position.distance_squared_to(_remote_target_position) > REMOTE_SNAP_DISTANCE_SQ:
			position = _remote_target_position
			_remote_previous_position = position
		else:
			position = position.lerp(_remote_target_position, blend_weight)
	body_yaw = lerp_angle(body_yaw, _remote_target_yaw, blend_weight)
	visual_root.rotation.y = body_yaw
	_remote_current_speed = lerpf(_remote_current_speed, _remote_target_speed, blend_weight)
	_apply_collider_shape(false, delta)
	_anim_phase += delta * (1.2 + _remote_current_speed * 0.45)
	var action := _remote_target_action if actor_state == &"free" and stun_remaining <= 0.0 else _resolve_anim_action(_remote_current_speed)
	_animate_active_rig(delta, _remote_current_speed, action)

func _physics_process(delta: float) -> void:
	_tick_timers(delta)
	if not is_multiplayer_authority():
		if multiplayer.is_server() and actor_state == &"free" and GameState.match_phase in [GameState.MatchPhase.RITUAL, GameState.MatchPhase.ENDGAME]:
			var grounded := test_move(global_transform, Vector3.DOWN * 0.08)
			_handle_fall_and_landing(grounded, global_position)
			_update_footprints_and_afk(delta, _remote_previous_position, Vector2(velocity.x, velocity.z).length() > 4.5, grounded)
			_remote_previous_position = position
			_input_reference_frame = _last_motion_frame
			_input_reference_position = global_position
		return
	if _is_local_human():
		if not _should_capture_mouse() and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		if _petrify != null:
			if is_frozen and not is_hunter:
				_petrify.creep(freeze_nerves * 9.0, delta)
			else:
				_petrify.creep(9.0, 0.0)
		if _flare != null:
			var map_node := get_node_or_null("../../BazaarMap") as BazaarMap
			_flare.aim(map_node._dawn_progress if map_node != null else 0.0)

	var can_act := (is_bot or not GameState.is_paused) and GameState.match_phase != GameState.MatchPhase.FINISHED
	var was_interacting := is_interacting
	var was_lockpicking := is_lockpicking
	if actor_state == &"carried":
		velocity = Vector3.ZERO
		is_interacting = false
		is_lockpicking = false
		if can_act:
			_handle_carried_actions()
	elif actor_state == &"caged" or actor_state == &"escaped":
		velocity.x = move_toward(velocity.x, 0.0, GROUND_ACCEL * delta)
		velocity.z = move_toward(velocity.z, 0.0, GROUND_ACCEL * delta)
		if not is_on_floor():
			velocity.y -= _gravity * delta
		move_and_slide()
		is_interacting = false
		if actor_state == &"caged" and not is_hunter and can_act:
			var lockpick_held := _bot_interact if is_bot else Input.is_physical_key_pressed(KEY_E)
			var lockpick_trigger := lockpick_held and not is_lockpicking
			is_lockpicking = lockpick_held
			if lockpick_trigger:
				action_requested.emit(peer_id, &"lockpick", {"position": global_position})
		else:
			is_lockpicking = false
	else:
		is_lockpicking = false
		_process_free_movement_and_actions(delta, can_act)

	consumed_jump = consumed_jump and Input.is_action_pressed("jump")
	if was_interacting and not is_interacting and not multiplayer.is_server():
		_request_action.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, GameState.match_id, teleport_revision, &"release", camera_yaw)
	if was_lockpicking and not is_lockpicking and not multiplayer.is_server():
		_request_action.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, GameState.match_id, teleport_revision, &"lockpick_release", camera_yaw)
	_apply_collider_shape(false, delta)

	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var resolved_action := _resolve_anim_action(horizontal_speed)
	_anim_phase += delta * (1.2 + horizontal_speed * 0.45)
	_animate_active_rig(delta, horizontal_speed, resolved_action)

	if _is_local_human():
		_update_camera(delta)

	_clear_bot_latches()
	_sync_kinematics_if_needed(delta, horizontal_speed, resolved_action)

func _process_free_movement_and_actions(delta: float, can_act: bool) -> void:
	var wish_dir := Vector3.ZERO
	var want_sprint := false
	var want_crouch := false
	var want_jump := false

	if is_bot:
		camera_yaw = _bot_look_yaw
		wish_dir = _bot_move_dir
		want_sprint = _bot_sprint
		want_crouch = _bot_crouch
		want_jump = _bot_jump
	elif can_act:
		var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
		var forward_dir := Vector3(-sin(camera_yaw), 0.0, -cos(camera_yaw))
		var right_dir := Vector3(cos(camera_yaw), 0.0, -sin(camera_yaw))
		wish_dir = right_dir * input_vector.x - forward_dir * input_vector.y
		if wish_dir.length_squared() > 1.0:
			wish_dir = wish_dir.normalized()
		want_sprint = Input.is_action_pressed("run")
		want_crouch = Input.is_action_pressed("crouch")
		want_jump = not consumed_jump and Input.is_action_just_pressed("jump")

	if stun_remaining > 0.0 or not can_act:
		wish_dir = Vector3.ZERO
		want_sprint = false
		want_jump = false

	if not is_hunter and actor_state == &"free" and can_act and not is_bot and Input.is_action_just_pressed("freeze"):
		if is_frozen:
			set_frozen_statue(false)
		elif stun_remaining <= 0.0 and freeze_cooldown <= 0.0 and is_on_floor():
			set_frozen_statue(true)
			action_requested.emit(peer_id, &"freeze", {"position": global_position})

	if is_frozen:
		if wish_dir.length_squared() > 0.01 or want_jump or want_crouch or not is_on_floor():
			set_frozen_statue(false)
		else:
			wish_dir = Vector3.ZERO
			want_sprint = false
			want_jump = false

	var next_crouch := false
	if not is_hunter and actor_state == &"free":
		next_crouch = want_crouch or (is_crouched and _is_ceiling_blocked_above_gnome())
	if next_crouch != is_crouched:
		is_crouched = next_crouch
		if gnome_rig != null:
			gnome_rig.set_crouched(is_crouched)

	var is_moving := wish_dir.length_squared() > 0.01
	var is_sprinting := false
	if is_moving and want_sprint and not is_crouched and not _sprint_exhausted and stun_remaining <= 0.0:
		if actor_state == &"spirit" or silent_sprint_timer > 0.0 or stamina > 0.0:
			is_sprinting = true

	_update_stamina(delta, is_moving, is_sprinting)

	var target_speed := _compute_move_speed(is_sprinting)
	var target_horizontal := wish_dir * target_speed

	if _charge_timer > 0.0:
		target_horizontal = _charge_direction * KNIGHT_CHARGE_SPEED
	elif _dash_timer > 0.0:
		target_horizontal = _dash_direction * GNOME_DASH_SPEED
	elif _lunge_timer > 0.0:
		target_horizontal = _lunge_direction * KNIGHT_LUNGE_SPEED

	if is_hunter and carried_victim_id != -1 and wriggle_sway_strength > 0.0 and stun_remaining <= 0.0:
		_wriggle_phase += delta * 9.5
		var resist := float(knight_mods.get("carry_wriggle_resist", 1.0))
		var calm_mult := 0.25 if Settings.calm_camera else 1.0
		var right_axis := Vector3(cos(body_yaw), 0.0, -sin(body_yaw))
		target_horizontal += right_axis * sin(_wriggle_phase) * wriggle_sway_strength * resist * 2.2 * calm_mult

	var accel := GROUND_ACCEL if is_on_floor() else AIR_ACCEL
	velocity.x = move_toward(velocity.x, target_horizontal.x, accel * delta)
	velocity.z = move_toward(velocity.z, target_horizontal.z, accel * delta)

	if is_on_floor():
		_coyote_timer = COYOTE_TIME
	else:
		_coyote_timer = maxf(_coyote_timer - delta, 0.0)
		velocity.y -= _gravity * delta

	if want_jump and _coyote_timer > 0.0 and stun_remaining <= 0.0:
		velocity.y = KNIGHT_JUMP_VELOCITY if is_hunter else GNOME_JUMP_VELOCITY
		_coyote_timer = 0.0
		_was_on_floor = false
		_airborne_peak_y = global_position.y

	var previous_pos := global_position
	move_and_slide()
	_handle_fall_and_landing(is_on_floor(), global_position)

	if is_hunter and first_person_mode and _is_local_human():
		body_yaw = camera_yaw
	elif is_bot:
		body_yaw = lerp_angle(body_yaw, _bot_look_yaw, 1.0 - exp(-14.0 * delta))
	elif _charge_timer > 0.0:
		body_yaw = lerp_angle(body_yaw, atan2(-_charge_direction.x, -_charge_direction.z), 1.0 - exp(-16.0 * delta))
	elif _lunge_timer > 0.0:
		body_yaw = lerp_angle(body_yaw, atan2(-_lunge_direction.x, -_lunge_direction.z), 1.0 - exp(-18.0 * delta))
	elif wish_dir.length_squared() > 0.01:
		var move_yaw := atan2(-wish_dir.x, -wish_dir.z)
		body_yaw = lerp_angle(body_yaw, move_yaw, 1.0 - exp(-14.0 * delta))
	visual_root.rotation.y = body_yaw

	if can_act:
		_handle_free_actions(delta, wish_dir)
	else:
		is_interacting = false

	if multiplayer.is_server():
		_update_footprints_and_afk(delta, previous_pos, is_sprinting, is_on_floor())

func _handle_carried_actions() -> void:
	if is_hunter:
		return
	var want_wriggle := _bot_power if is_bot else Input.is_action_just_pressed("skill_1")
	if want_wriggle:
		_try_wriggle()

func _try_wriggle() -> void:
	if ability_cooldown <= 0.0:
		ability_cooldown = GNOME_WRIGGLE_COOLDOWN
		_set_action_anim(&"wriggle", 0.35)
		action_requested.emit(peer_id, &"wriggle", {
			"wriggle_mult": float(gnome_mods.get("wriggle_mult", 1.0)),
			"wriggle_aura": bool(gnome_mods.get("wriggle_aura", false)),
			"position": global_position,
		})
	elif _is_local_human() and ability_cooldown <= INPUT_BUFFER:
		_buffered_power = _try_wriggle

func _handle_free_actions(delta: float, wish_dir: Vector3) -> void:
	if actor_state == &"spirit":
		is_interacting = false
		return

	var want_primary := false
	var want_secondary := false
	var want_power := false
	var want_snare := false
	var interact_held := false
	var interact_trigger := false

	if is_bot:
		want_primary = _bot_primary
		want_secondary = _bot_secondary
		want_power = _bot_power
		want_snare = _bot_snare
		interact_held = _bot_interact
		if _bot_interact:
			if not _bot_prev_interact or _bot_interact_pulse_timer <= 0.0:
				interact_trigger = true
				_bot_interact_pulse_timer = BOT_INTERACT_PULSE_INTERVAL
		else:
			_bot_interact_pulse_timer = 0.0
		_bot_prev_interact = _bot_interact
	else:
		want_primary = Input.is_action_just_pressed("attack")
		want_secondary = Input.is_action_just_pressed("aim")
		want_power = Input.is_action_just_pressed("skill_1")
		want_snare = Input.is_action_just_pressed("emote")
		interact_held = Input.is_physical_key_pressed(KEY_E)
		interact_trigger = interact_held and not is_interacting

	if _bot_interact_pulse_timer > 0.0:
		_bot_interact_pulse_timer = maxf(_bot_interact_pulse_timer - delta, 0.0)

	is_interacting = interact_held and stun_remaining <= 0.0

	if stun_remaining > 0.0:
		return

	if is_frozen and (want_primary or want_secondary or want_power or want_snare or interact_trigger):
		set_frozen_statue(false)
	_apply_free_actions(wish_dir, want_primary, want_secondary, want_power, want_snare, interact_trigger)

func submit_action(action_name: StringName) -> void:
	var sequence := Engine.get_physics_frames()
	if action_name != &"interact":
		_pending_actions[_action_slot(action_name)] = {"sequence": sequence, "revision": teleport_revision}
	_request_action.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, GameState.match_id, teleport_revision, action_name, camera_yaw, sequence, gadget_revision, global_position)

func _action_slot(action_name: StringName) -> StringName:
	return &"power" if action_name in [&"dash", &"knight_power", &"wriggle"] else action_name

func _valid_press_position(sequence: int, origin: Vector3) -> bool:
	if not origin.is_finite() or sequence < 0:
		return false
	if sequence == 0:
		return origin == global_position
	if _input_reference_frame < 0:
		return origin.distance_to(global_position) <= KNIGHT_LEAP_SPEED * INPUT_BUFFER + 0.05
	var age := float(_input_reference_frame - sequence) / Engine.physics_ticks_per_second
	return age <= INPUT_BUFFER and origin.distance_to(_input_reference_position) <= KNIGHT_LEAP_SPEED * minf(absf(age), INPUT_BUFFER) + 0.05

@rpc("authority", "call_remote", "reliable")
func _request_action(round_id: int, revision: int, action_name: StringName, facing_yaw: float, sequence: int = 0, expected_gadget: int = 0, input_position: Vector3 = Vector3.INF) -> void:
	if not multiplayer.is_server() or round_id != GameState.match_id or not is_finite(facing_yaw):
		return
	if GameState.match_phase not in [GameState.MatchPhase.RITUAL, GameState.MatchPhase.ENDGAME]:
		return
	if action_name == &"release" and revision == teleport_revision:
		is_interacting = false
		return
	if action_name == &"lockpick_release" and revision == teleport_revision:
		is_lockpicking = false
		return
	var valid := revision == teleport_revision and actor_state == &"free" and stun_remaining <= 0.0
	var origin := global_position if input_position == Vector3.INF else input_position
	var valid_origin := _valid_press_position(sequence, origin)
	if action_name == &"lockpick":
		if revision == teleport_revision and actor_state == &"caged" and not is_hunter:
			is_lockpicking = true
		return
	if action_name == &"interact":
		if valid and not is_interacting:
			camera_yaw = facing_yaw
			is_interacting = true
			if valid_origin:
				if sequence > 0:
					_press_frame = sequence
					_press_position = origin
				action_requested.emit(peer_id, &"interact", {"position": origin, "frame": sequence})
		return
	if action_name == &"freeze":
		if valid and not is_hunter and freeze_cooldown <= 0.0:
			set_frozen_statue(true)
			action_requested.emit(peer_id, &"freeze", {"position": origin})
		return
	var remaining := ability_cooldown
	match action_name:
		&"wriggle":
			valid = revision == teleport_revision and actor_state == &"carried" and not is_hunter
		&"knight_power", &"dash":
			valid = valid and is_hunter == (action_name == &"knight_power") and (not is_hunter or valid_origin)
		&"attack":
			valid = valid and is_hunter and valid_origin
			remaining = attack_cooldown
		&"plant_snare":
			valid = valid and not is_hunter and valid_origin
			remaining = snare_cooldown
		&"use_gadget":
			valid = valid and not is_hunter and valid_origin and held_gadget != &"" and expected_gadget == gadget_revision
			remaining = _gadget_cooldown
		_:
			return
	if valid and _action_slot(action_name) == &"power" and remaining > 0.0 and remaining <= INPUT_BUFFER and _buffered_power.is_null():
		_buffered_power = _request_action.bind(round_id, revision, action_name, facing_yaw, sequence, expected_gadget, input_position)
		return
	var accepted := valid and remaining <= 0.0
	var drank := accepted and action_name == &"use_gadget" and held_gadget == &"brew"
	if accepted:
		camera_yaw = facing_yaw
		if action_name == &"dash" and float(gnome_mods.get("post_vault_silent", 0.0)) > 0.0:
			_pending_boots_frame = sequence
		if drank:
			_pending_brew_frame = sequence
		if action_name == &"wriggle":
			_try_wriggle()
		else:
			_apply_free_actions(Vector3.ZERO, action_name == &"attack", action_name == &"use_gadget", _action_slot(action_name) == &"power", action_name == &"plant_snare", false, origin)
	if sequence > 0:
		if accepted and _action_slot(action_name) == &"power":
			remaining = ability_cooldown
		_action_result.rpc_id(peer_id, round_id, sequence, action_name, accepted, remaining, drank, held_gadget, gadget_revision)

@rpc("any_peer", "call_remote", "reliable")
func _action_result(round_id: int, sequence: int, action_name: StringName, accepted: bool, remaining: float, drank: bool, gadget: StringName, revision: int) -> void:
	if multiplayer.get_remote_sender_id() != MultiplayerPeer.TARGET_PEER_SERVER or not is_multiplayer_authority() or round_id != GameState.match_id:
		return
	var slot := _action_slot(action_name)
	var pending: Dictionary = _pending_actions.get(slot, {})
	if pending.get("sequence") != sequence:
		return
	_pending_actions.erase(slot)
	set_held_gadget(gadget, revision)
	if accepted:
		if slot == &"power":
			var elapsed := float(Engine.get_physics_frames() - sequence) / Engine.physics_ticks_per_second
			ability_cooldown = maxf(0.0, remaining - elapsed)
		if drank:
			_drink_brew()
		if pending.revision == teleport_revision and actor_state == &"free" and stun_remaining <= 0.0:
			match action_name:
				&"attack":
					_lunge_timer = KNIGHT_LUNGE_DURATION
				&"dash":
					_begin_dash()
				&"knight_power":
					_apply_knight_motion()
					_show_power_aura()
		return
	match slot:
		&"power":
			ability_cooldown = remaining
			_dash_timer = 0.0
			_charge_timer = 0.0
		&"attack":
			attack_cooldown = remaining
			_lunge_timer = 0.0
		&"plant_snare":
			snare_cooldown = remaining
		&"use_gadget":
			_gadget_cooldown = remaining

func _apply_free_actions(wish_dir: Vector3, want_primary: bool, want_secondary: bool, want_power: bool, want_snare: bool, interact_trigger: bool, input_position: Vector3 = Vector3.INF) -> void:
	var origin := global_position if input_position == Vector3.INF else input_position
	var aim_origin := get_aim_origin() + (origin - global_position)
	var aim_direction := get_aim_direction()
	var flat_forward := Vector3(-sin(camera_yaw), 0.0, -cos(camera_yaw)).normalized()

	if is_hunter:
		if want_primary and attack_cooldown <= 0.0:
			attack_cooldown = KNIGHT_ATTACK_COOLDOWN if carried_victim_id == -1 else 1.5
			if multiplayer.is_server() and carried_victim_id == -1:
				_lunge_timer = KNIGHT_LUNGE_DURATION
			_lunge_direction = flat_forward
			body_yaw = camera_yaw
			_set_action_anim(&"attack", 0.42)
			action_requested.emit(peer_id, &"attack", {
				"origin": aim_origin,
				"direction": aim_direction,
				"position": origin,
				"break_speed_mult": float(knight_mods.get("break_speed_mult", 1.0)),
				"kick_regress": float(knight_mods.get("kick_regress", 0.05)),
				"kick_spark_sec": float(knight_mods.get("kick_spark_sec", 0.0)),
			})
		if want_power and ability_cooldown <= 0.0:
			_trigger_knight_power(aim_origin, aim_direction, flat_forward, origin)
		if interact_trigger:
			action_requested.emit(peer_id, &"interact", {
				"origin": aim_origin,
				"direction": aim_direction,
				"position": global_position,
				"carried_victim_id": carried_victim_id,
				"free_goblin_bribe": bool(knight_mods.get("free_goblin_bribe", false)),
			})
	else:
		if want_power and ability_cooldown <= 0.0:
			ability_cooldown = GNOME_DASH_COOLDOWN
			_dash_direction = wish_dir.normalized() if wish_dir.length_squared() > 0.01 else flat_forward
			if multiplayer.is_server() and is_multiplayer_authority():
				_begin_dash()
			_set_action_anim(&"dash", 0.30)
			action_requested.emit(peer_id, &"dash", {
				"origin": global_position,
				"direction": _dash_direction,
			})
		if want_snare and snare_cooldown <= 0.0:
			snare_cooldown = GNOME_SNARE_COOLDOWN
			var plant_mult := float(gnome_mods.get("snare_plant_mult", 1.0))
			var snare_position := origin + flat_forward * 0.75
			_set_action_anim(&"plant", 0.45 * plant_mult)
			action_requested.emit(peer_id, &"plant_snare", {
				"position": snare_position,
				"plant_mult": plant_mult,
				"stealth_range": float(gnome_mods.get("snare_stealth_range", 99.0)),
			})
		if want_secondary and held_gadget != &"" and _gadget_cooldown <= 0.0:
			_trigger_gnome_gadget(aim_origin, aim_direction, origin)
		if interact_trigger:
			action_requested.emit(peer_id, &"interact", {
				"origin": aim_origin,
				"direction": aim_direction,
				"position": global_position,
				"held_relic": held_relic,
				"held_gadget": held_gadget,
				"mushroom_count": mushroom_count,
				"npc_cost": int(gnome_mods.get("npc_cost", 2)),
				"rescue_speed_mult": float(gnome_mods.get("rescue_speed_mult", 1.0)),
				"mouse_free_mult": float(gnome_mods.get("mouse_free_mult", 1.0)),
				"fake_crank": bool(gnome_mods.get("fake_crank", false)),
			})

func _begin_dash() -> void:
	_dash_timer = GNOME_DASH_DURATION
	var duration := float(gnome_mods.get("post_vault_silent", 0.0))
	if duration > 0.0:
		_boots_start_frame = Engine.get_physics_frames() + 1
		silent_sprint_timer = maxf(silent_sprint_timer, duration)

func _apply_knight_motion() -> void:
	if knight_archetype == GameState.KnightArchetype.BOG_LEAPER:
		velocity = _charge_direction * KNIGHT_LEAP_SPEED + Vector3.UP * KNIGHT_LEAP_UP_SPEED
		_was_on_floor = false
		_leap_active = true
		_airborne_peak_y = global_position.y
	elif knight_archetype == GameState.KnightArchetype.ROYAL_KNIGHT:
		_charge_timer = KNIGHT_CHARGE_DURATION

func _show_power_aura() -> void:
	match knight_archetype:
		GameState.KnightArchetype.OLD_MOSS:
			trigger_aura(Color("7be082"), 1.2)
		GameState.KnightArchetype.CRAG_HOWLER:
			trigger_aura(Color("f3a756"), 1.0)
		GameState.KnightArchetype.BOG_LEAPER:
			trigger_aura(Color("57dcf2"), 0.9)
		GameState.KnightArchetype.ROYAL_KNIGHT:
			trigger_aura(Color("f4665c"), 0.9)

func _trigger_knight_power(aim_origin: Vector3, aim_direction: Vector3, flat_forward: Vector3, origin: Vector3) -> void:
	_charge_direction = flat_forward
	var cd_mult := float(_knight_outnumbered_scaling()["power_cd_mult"])
	if multiplayer.is_server() and is_multiplayer_authority():
		_apply_knight_motion()
		if not is_bot:
			_show_power_aura()
	if knight_archetype == GameState.KnightArchetype.OLD_MOSS:
		ability_cooldown = KNIGHT_SNIFF_COOLDOWN * cd_mult
		_set_action_anim(&"roar", 0.55)
		action_requested.emit(peer_id, &"knight_power", {
			"archetype": knight_archetype,
			"power": &"sniff",
			"radius": 15.0,
			"origin": aim_origin,
			"direction": aim_direction,
			"position": origin,
		})
	elif knight_archetype == GameState.KnightArchetype.CRAG_HOWLER:
		ability_cooldown = KNIGHT_ROAR_COOLDOWN * cd_mult
		_set_action_anim(&"roar", 0.65)
		action_requested.emit(peer_id, &"knight_power", {
			"archetype": knight_archetype,
			"power": &"roar",
			"radius": 15.0,
			"origin": aim_origin,
			"direction": aim_direction,
			"position": origin,
		})
	elif knight_archetype == GameState.KnightArchetype.BOG_LEAPER:
		ability_cooldown = KNIGHT_LEAP_COOLDOWN * cd_mult
		_set_action_anim(&"leap", 0.65)
		action_requested.emit(peer_id, &"knight_power", {
			"archetype": knight_archetype,
			"power": &"leap",
			"range": 9.0,
			"origin": aim_origin,
			"direction": aim_direction,
			"position": origin,
		})
	else:
		ability_cooldown = KNIGHT_CHARGE_COOLDOWN * cd_mult
		_set_action_anim(&"smash", KNIGHT_CHARGE_DURATION)
		body_yaw = camera_yaw
		action_requested.emit(peer_id, &"knight_power", {
			"archetype": knight_archetype,
			"power": &"shield_charge",
			"duration": KNIGHT_CHARGE_DURATION,
			"origin": aim_origin,
			"direction": aim_direction,
			"position": origin,
		})

func _drink_brew() -> void:
	if is_multiplayer_authority():
		_brew_start_frame = Engine.get_physics_frames() + 1
	silent_sprint_timer = maxf(silent_sprint_timer, BREW_DURATION)
	apply_speed_boost(BREW_DURATION, BREW_SPEED_MULT)
	if _is_local_human():
		trigger_aura(Color("57dcf2"), BREW_DURATION)

func _trigger_gnome_gadget(aim_origin: Vector3, aim_direction: Vector3, origin: Vector3) -> void:
	var gadget_kind := held_gadget
	_gadget_cooldown = GADGET_USE_COOLDOWN
	_set_action_anim(&"use_gadget", 0.35)
	if gadget_kind == &"brew" and multiplayer.is_server():
		_drink_brew()
	action_requested.emit(peer_id, &"use_gadget", {
		"gadget": gadget_kind,
		"origin": aim_origin,
		"direction": aim_direction,
		"position": origin,
	})
	if gadget_kind == &"brew" and multiplayer.is_server():
		set_held_gadget(&"")

func _handle_fall_and_landing(on_floor: bool, feet: Vector3) -> void:
	if not on_floor:
		if _was_on_floor:
			_airborne_peak_y = feet.y
		else:
			_airborne_peak_y = maxf(_airborne_peak_y, feet.y)
		_was_on_floor = false
		return

	if not _was_on_floor and actor_state == &"free":
		var was_leap := _leap_active
		_leap_active = false
		var fall_distance := _airborne_peak_y - feet.y
		if was_leap and is_hunter:
			_set_action_anim(&"smash", 0.35)
			if _is_local_human():
				trigger_aura(Color("57dcf2"), 0.55)
			plunge_shockwave.emit(peer_id, feet)
		elif fall_distance > FALL_STAGGER_MIN_HEIGHT:
			if BazaarLayoutScript.is_in_hay_cushion(feet):
				_set_action_anim(&"crouch" if not is_hunter else &"stoop", 0.28)
				action_requested.emit(peer_id, &"hay_land", {"position": feet})
			elif not is_hunter and bool(gnome_mods.get("soft_landing", false)) and soft_landing_cooldown <= 0.0:
				soft_landing_cooldown = SOFT_LANDING_COOLDOWN
				apply_speed_boost(SOFT_LANDING_BOOST_DURATION, SOFT_LANDING_BOOST_MULT)
				if _is_local_human():
					trigger_aura(Color("4de094"), SOFT_LANDING_BOOST_DURATION)
				action_requested.emit(peer_id, &"soft_landing", {"position": feet})
			elif is_hunter and bool(knight_mods.get("plunge_crush", false)):
				_set_action_anim(&"smash", 0.45)
				if _is_local_human():
					trigger_aura(Color("f4665c"), 0.65)
				plunge_shockwave.emit(peer_id, feet)
			else:
				apply_stun(KNIGHT_FALL_STAGGER if is_hunter else GNOME_FALL_STAGGER, true)
				_sync_accumulator = NETWORK_SYNC_INTERVAL
	_was_on_floor = true
	_airborne_peak_y = feet.y

func _update_stamina(delta: float, is_moving: bool, is_sprinting: bool) -> void:
	if actor_state == &"spirit":
		stamina = MAX_STAMINA
		_sprint_exhausted = false
		return
	if is_sprinting and silent_sprint_timer <= 0.0:
		var drain_rate := KNIGHT_STAMINA_DRAIN if is_hunter else GNOME_STAMINA_DRAIN
		stamina = maxf(stamina - drain_rate * delta, 0.0)
		if stamina <= 0.0:
			_sprint_exhausted = true
	else:
		var regen_rate := STAMINA_REGEN_MOVE if is_moving else STAMINA_REGEN_IDLE
		stamina = minf(stamina + regen_rate * delta, MAX_STAMINA)
		if _sprint_exhausted and stamina >= SPRINT_RECOVERY_THRESHOLD:
			_sprint_exhausted = false

func _knight_outnumbered_scaling() -> Dictionary:
	var container := get_parent()
	if container == null:
		return GameState.outnumbered_knight_scaling(0, 1)
	var gnomes := 0
	var hunters := 0
	for sibling in container.get_children():
		if sibling is CharacterBody3D and "is_hunter" in sibling:
			if sibling.is_hunter:
				hunters += 1
			else:
				gnomes += 1
	return GameState.outnumbered_knight_scaling(gnomes, hunters)

func _compute_move_speed(is_sprinting: bool) -> float:
	if actor_state == &"spirit":
		return SPIRIT_SPRINT_SPEED if is_sprinting else SPIRIT_WALK_SPEED
	var speed := 0.0
	if is_hunter:
		var scaling := _knight_outnumbered_scaling()
		speed = (KNIGHT_SPRINT_SPEED if is_sprinting else KNIGHT_WALK_SPEED) * float(scaling["speed_mult"])
		if GameState.match_phase == GameState.MatchPhase.ENDGAME:
			speed *= float(knight_mods.get("endgame_speed_mult", 1.0))
		if carried_victim_id != -1:
			var carry_resist := float(knight_mods.get("carry_wriggle_resist", 1.0))
			speed *= 1.0 - 0.14 * carry_resist * float(scaling["carry_slow_mult"])
		if stoop_remaining > 0.0:
			speed *= 0.62
	else:
		if is_crouched:
			speed = GNOME_CROUCH_SPEED
		elif is_sprinting:
			speed = GNOME_SPRINT_SPEED
		else:
			speed = GNOME_WALK_SPEED
	if speed_boost_timer > 0.0:
		speed *= speed_boost_multiplier
	if slow_remaining > 0.0:
		speed *= slow_multiplier
	return speed

func _silent_sprint_sample() -> bool:
	if is_multiplayer_authority():
		return silent_sprint_timer > 0.0
	if _brew_start_frame >= 0 and _last_motion_frame >= _brew_start_frame and _last_motion_frame - _brew_start_frame < roundi(BREW_DURATION * Engine.physics_ticks_per_second):
		return true
	var duration := float(gnome_mods.get("post_vault_silent", 0.0))
	return _boots_start_frame >= 0 and _last_motion_frame >= _boots_start_frame and _last_motion_frame - _boots_start_frame < roundi(duration * Engine.physics_ticks_per_second)

func _update_footprints_and_afk(delta: float, previous_pos: Vector3, is_sprinting: bool, grounded: bool) -> void:
	if is_hunter or actor_state != &"free" or is_frozen:
		afk_still_timer = 0.0
		return
	var step_delta := Vector2(global_position.x - previous_pos.x, global_position.z - previous_pos.z).length()
	if grounded and not is_crouched and step_delta > 0.001 and not _silent_sprint_sample():
		_step_distance_accum += step_delta
		var threshold := FOOTPRINT_SPRINT_STEP if is_sprinting else FOOTPRINT_WALK_STEP
		if _step_distance_accum >= threshold:
			_step_distance_accum -= threshold
			var lifetime := float(gnome_mods.get("track_lifetime", 7.0))
			footprint_stepped.emit(peer_id, global_position, body_yaw, lifetime, is_sprinting)

	var in_active_match := GameState.match_phase == GameState.MatchPhase.RITUAL or GameState.match_phase == GameState.MatchPhase.ENDGAME
	if in_active_match and step_delta < 0.008:
		afk_still_timer += delta
		if afk_still_timer >= AFK_GIGGLE_THRESHOLD:
			afk_still_timer = AFK_GIGGLE_REPEAT_RESET
			afk_giggled.emit(peer_id, global_position)
	else:
		afk_still_timer = 0.0

func _tick_timers(delta: float) -> void:
	if stun_remaining > 0.0:
		stun_remaining = maxf(stun_remaining - delta, 0.0)
		if stun_remaining == 0.0:
			landing_end_frame = 0
	if stoop_remaining > 0.0:
		stoop_remaining = maxf(stoop_remaining - delta, 0.0)
	if ability_cooldown > 0.0:
		ability_cooldown = maxf(ability_cooldown - delta, 0.0)
		if is_zero_approx(ability_cooldown):
			ability_cooldown = 0.0
			if _buffered_power.is_valid():
				var pending := _buffered_power
				_buffered_power = Callable()
				pending.call()
	if snare_cooldown > 0.0:
		snare_cooldown = maxf(snare_cooldown - delta, 0.0)
	if attack_cooldown > 0.0:
		attack_cooldown = maxf(attack_cooldown - delta, 0.0)
	if silent_sprint_timer > 0.0:
		silent_sprint_timer = maxf(silent_sprint_timer - delta, 0.0)
	if speed_boost_timer > 0.0:
		speed_boost_timer = maxf(speed_boost_timer - delta, 0.0)
		if speed_boost_timer <= 0.0:
			speed_boost_multiplier = SOFT_LANDING_BOOST_MULT
	if slow_remaining > 0.0:
		slow_remaining = maxf(slow_remaining - delta, 0.0)
		if slow_remaining <= 0.0:
			slow_multiplier = 1.0
	if soft_landing_cooldown > 0.0:
		soft_landing_cooldown = maxf(soft_landing_cooldown - delta, 0.0)
	if freeze_cooldown > 0.0:
		freeze_cooldown = maxf(freeze_cooldown - delta, 0.0)
	if _action_anim_timer > 0.0:
		_action_anim_timer = maxf(_action_anim_timer - delta, 0.0)
	if _gadget_cooldown > 0.0:
		_gadget_cooldown = maxf(_gadget_cooldown - delta, 0.0)
	if _lunge_timer > 0.0:
		_lunge_timer = maxf(_lunge_timer - delta, 0.0)
	if _dash_timer > 0.0:
		_dash_timer = maxf(_dash_timer - delta, 0.0)
	if _charge_timer > 0.0:
		_charge_timer = maxf(_charge_timer - delta, 0.0)

func _apply_collider_shape(immediate: bool, delta: float = 0.016) -> void:
	var target_radius := KNIGHT_RADIUS if is_hunter else GNOME_RADIUS
	var target_height := KNIGHT_HEIGHT if is_hunter else (GNOME_CROUCH_HEIGHT if is_crouched else GNOME_STAND_HEIGHT)
	if immediate:
		_capsule_shape.radius = target_radius
		_capsule_shape.height = target_height
	else:
		var lerp_weight := 1.0 - exp(-COLLIDER_LERP_SPEED * delta)
		_capsule_shape.radius = lerpf(_capsule_shape.radius, target_radius, lerp_weight)
		_capsule_shape.height = lerpf(_capsule_shape.height, target_height, lerp_weight)
	collider.position.y = _capsule_shape.height * 0.5

func _is_ceiling_blocked_above_gnome() -> bool:
	var space_state := get_world_3d().direct_space_state
	_headroom_query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3(0.0, 0.62, 0.0))
	_headroom_query.exclude = [get_rid()]
	return not space_state.intersect_shape(_headroom_query, 1).is_empty()

func _rebuild_visual_rig() -> void:
	if _has_built_rig and _built_rig_hunter == is_hunter:
		if is_hunter and knight_rig != null:
			knight_rig.set_archetype(knight_archetype)
			knight_rig.set_first_person(_is_local_human() and first_person_mode)
			knight_rig.set_piercing_beam(bool(knight_mods.get("pierce_mist", false)))
			knight_rig.set_carrying_gnome(carried_victim_id != -1, wriggle_sway_strength)
		elif not is_hunter and gnome_rig != null:
			gnome_rig.set_hat_color(gnome_hat_index)
			gnome_rig.set_crouched(is_crouched)
			gnome_rig.set_spirit_mode(actor_state == &"spirit")
			_sync_gnome_held_visual()
		_built_rig_hat = gnome_hat_index
		return

	if knight_rig != null:
		knight_rig.queue_free()
		knight_rig = null
	if gnome_rig != null:
		gnome_rig.queue_free()
		gnome_rig = null

	if is_hunter:
		knight_rig = KnightRigScript.new()
		visual_root.add_child(knight_rig)
		knight_rig.setup(knight_archetype)
		knight_rig.set_first_person(_is_local_human() and first_person_mode)
		knight_rig.set_piercing_beam(bool(knight_mods.get("pierce_mist", false)))
		knight_rig.set_carrying_gnome(carried_victim_id != -1, wriggle_sway_strength)
	else:
		gnome_rig = GnomeRigScript.new()
		visual_root.add_child(gnome_rig)
		gnome_rig.setup(gnome_hat_index)
		gnome_rig.set_crouched(is_crouched)
		gnome_rig.set_spirit_mode(actor_state == &"spirit")
		_sync_gnome_held_visual()

	_has_built_rig = true
	_built_rig_hunter = is_hunter
	_built_rig_hat = gnome_hat_index

func _sync_gnome_held_visual() -> void:
	if gnome_rig == null:
		return
	var held_kind: StringName = &""
	if held_relic:
		held_kind = &"relic"
	elif held_gadget != &"":
		held_kind = held_gadget
	elif mushroom_count > 0:
		held_kind = &"mushroom"
	gnome_rig.set_held_visual(held_kind)

func _animate_active_rig(delta: float, move_speed: float, action_name: StringName) -> void:
	var rig_phase := _anim_phase
	if _action_anim_timer > 0.0 and (action_name == &"attack" or action_name == &"smash"):
		rig_phase = clampf(1.0 - (_action_anim_timer / maxf(_action_anim_duration, 0.05)), 0.0, 1.0)
	if is_hunter and knight_rig != null:
		knight_rig.animate(delta, move_speed, action_name, rig_phase)
	elif not is_hunter and gnome_rig != null:
		gnome_rig.animate(delta, move_speed, action_name, rig_phase)

func _resolve_anim_action(horizontal_speed: float) -> StringName:
	if actor_state == &"spirit":
		return &"run" if horizontal_speed > 0.2 else &"idle"
	if actor_state == &"carried":
		return &"wriggle" if (_action_anim_timer > 0.0 and _override_action == &"wriggle") else &"carried"
	if actor_state == &"caged":
		return &"caged"
	if actor_state == &"escaped":
		return &"cheer"
	if is_frozen:
		return &"freeze"
	if stun_remaining > 0.0:
		return &"stun"
	if _action_anim_timer > 0.0:
		return _override_action
	if stoop_remaining > 0.0:
		return &"stoop"
	if not is_hunter and is_interacting and horizontal_speed < 0.35:
		return &"channel"
	if is_crouched:
		return &"crouch"
	if not is_on_floor() and is_hunter and velocity.y > 0.5:
		return &"leap"
	if horizontal_speed > 0.15:
		return &"run"
	return &"idle"

func _set_action_anim(action_name: StringName, duration: float) -> void:
	_override_action = action_name
	_action_anim_duration = maxf(duration, 0.05)
	_action_anim_timer = maxf(_action_anim_timer, duration)

func _update_camera(delta: float, snap: bool = false) -> void:
	var cam_basis := Basis.from_euler(Vector3(camera_pitch, camera_yaw, 0.0), EULER_ORDER_YXZ)
	if is_hunter and first_person_mode:
		visual_root.visible = true
		var eye_height := KNIGHT_STOOP_EYE_HEIGHT if stoop_remaining > 0.0 else KNIGHT_EYE_HEIGHT
		camera.global_position = global_position + Vector3(0.0, eye_height, 0.0)
		camera.global_basis = cam_basis
		camera.fov = lerpf(camera.fov, 82.0 if _charge_timer > 0.0 else 76.0, 1.0 - exp(-10.0 * delta))
		return

	var pivot_y := KNIGHT_THIRD_PIVOT_Y if is_hunter else (GNOME_CROUCH_PIVOT_Y if is_crouched else GNOME_STAND_PIVOT_Y)
	if is_hunter and stoop_remaining > 0.0:
		pivot_y = 1.35
	var pivot := global_position + Vector3(0.0, pivot_y, 0.0)
	var cam_distance := KNIGHT_THIRD_DISTANCE if is_hunter else (GNOME_CROUCH_CAM_DISTANCE if is_crouched else GNOME_CAM_DISTANCE)
	var shoulder_offset := KNIGHT_THIRD_SHOULDER if is_hunter else 0.12
	var desired_position := pivot + cam_basis.z * cam_distance + cam_basis.x * shoulder_offset

	var ray_query := PhysicsRayQueryParameters3D.create(pivot, desired_position, 1, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray_query)
	var clipped := false
	if not hit.is_empty():
		var hit_point: Vector3 = hit["position"]
		var offset_vector := desired_position - pivot
		var offset_len := offset_vector.length()
		if offset_len > 0.001:
			var pullback := offset_vector / offset_len
			var hit_dist := maxf(pivot.distance_to(hit_point) - CAMERA_WALL_MARGIN, 0.0)
			desired_position = pivot + pullback * hit_dist
			clipped = true

	var follow_weight := 1.0 if clipped or snap else (1.0 - exp(-CAMERA_SMOOTH_SPEED * delta))
	camera.global_position = camera.global_position.lerp(desired_position, follow_weight)
	visual_root.visible = camera.global_position.distance_to(pivot) >= (0.75 if is_hunter else 0.45)
	camera.global_basis = cam_basis
	var target_fov := 74.0 if Settings.calm_camera else (82.0 if (_dash_timer > 0.0 or speed_boost_timer > 0.0) else 74.0)
	camera.fov = lerpf(camera.fov, target_fov, 1.0 - exp(-10.0 * delta))

func _snap_camera() -> void:
	if _is_local_human():
		_update_camera(0.0, true)

func _clear_bot_latches() -> void:
	_bot_jump = false
	_bot_primary = false
	_bot_secondary = false
	_bot_power = false
	_bot_snare = false

func _sync_kinematics_if_needed(delta: float, horizontal_speed: float, resolved_action: StringName) -> void:
	if GameState.solo_practice_mode:
		return
	var multiplayer_api := multiplayer
	if multiplayer_api.multiplayer_peer == null or multiplayer_api.multiplayer_peer is OfflineMultiplayerPeer or multiplayer_api.get_peers().is_empty():
		return
	_sync_accumulator += delta
	var entering_burrow := (
		GameState.burrow_open and not is_hunter and actor_state == &"free"
		and position.distance_to(BazaarLayoutScript.BURROW_POS) <= GameState.BURROW_ESCAPE_RADIUS
		and _last_synced_position.distance_to(BazaarLayoutScript.BURROW_POS) > GameState.BURROW_ESCAPE_RADIUS
	)
	if _sync_accumulator < NETWORK_SYNC_INTERVAL and not entering_burrow:
		return
	_sync_accumulator = 0.0
	var position_changed := position.distance_squared_to(_last_synced_position) > POSITION_SYNC_EPSILON_SQ
	var yaw_changed := absf(angle_difference(_last_synced_yaw, body_yaw)) > YAW_SYNC_EPSILON
	var speed_changed := absf(horizontal_speed - _last_synced_speed) > SPEED_SYNC_EPSILON
	var crouch_changed := is_crouched != _last_synced_crouch
	var action_changed := resolved_action != _last_synced_action
	if entering_burrow or position_changed or yaw_changed or speed_changed or crouch_changed or action_changed:
		_last_synced_position = position
		_last_synced_yaw = body_yaw
		_last_synced_speed = horizontal_speed
		_last_synced_crouch = is_crouched
		_last_synced_action = resolved_action
		_has_pending_settle = true
		_receive_kinematics.rpc(GameState.match_id, teleport_revision, Engine.get_physics_frames(), position, body_yaw, horizontal_speed, is_crouched, resolved_action, _boots_start_frame, _brew_start_frame)
	elif _has_pending_settle:
		_has_pending_settle = false
		_receive_kinematics_settled.rpc(GameState.match_id, teleport_revision, Engine.get_physics_frames(), position, body_yaw, horizontal_speed, is_crouched, resolved_action, _boots_start_frame, _brew_start_frame)

func _accept_motion(round_id: int, revision: int, frame: int, target_position: Vector3, target_yaw: float, target_speed: float) -> bool:
	if round_id != GameState.match_id or revision != teleport_revision or frame <= _last_motion_frame:
		return false
	if (actor_state != &"free" and actor_state != &"spirit") or stun_remaining > 0.0:
		return false
	if not target_position.is_finite() or not is_finite(target_yaw) or not is_finite(target_speed):
		return false
	if _last_motion_frame >= 0:
		velocity = (target_position - _remote_target_position) * float(Engine.physics_ticks_per_second) / float(frame - _last_motion_frame)
	_last_motion_frame = frame
	return true

func _approved_start(request: int, start: int, sample: int) -> bool:
	return request >= 0 and start >= request and start <= sample and start - request <= Engine.physics_ticks_per_second

@rpc("authority", "call_remote", "unreliable_ordered")
func _receive_kinematics(round_id: int, revision: int, frame: int, target_position: Vector3, target_yaw: float, target_speed: float, target_crouch: bool, target_action: StringName, boots_frame: int = -1, brew_frame: int = -1) -> void:
	if not _accept_motion(round_id, revision, frame, target_position, target_yaw, target_speed):
		return
	if multiplayer.is_server():
		if _approved_start(_pending_boots_frame, boots_frame, frame):
			_boots_start_frame = boots_frame
			_pending_boots_frame = -1
		if _approved_start(_pending_brew_frame, brew_frame, frame):
			_brew_start_frame = brew_frame
			_pending_brew_frame = -1
		var offset := position - target_position
		if offset.length_squared() > REMOTE_SNAP_DISTANCE_SQ:
			visual_root.position = Vector3.ZERO
			_remote_previous_position = target_position
			_carry_steps.clear()
		else:
			if is_hunter and carried_victim_id != -1:
				_carry_steps[frame] = global_position
			visual_root.position += offset
		position = target_position
		if _input_reference_frame < 0:
			_input_reference_frame = frame
			_input_reference_position = global_position
	_remote_target_position = target_position
	_remote_target_yaw = target_yaw
	_remote_target_speed = target_speed
	if not is_hunter and is_crouched != target_crouch:
		is_crouched = target_crouch
		gnome_rig.set_crouched(is_crouched)
	if not is_hunter:
		set_frozen_statue(target_action == &"freeze")
	_remote_target_action = target_action

@rpc("authority", "call_remote", "reliable")
func _receive_kinematics_settled(round_id: int, revision: int, frame: int, target_position: Vector3, target_yaw: float, target_speed: float, target_crouch: bool, target_action: StringName, boots_frame: int = -1, brew_frame: int = -1) -> void:
	if revision > teleport_revision and round_id == GameState.match_id and not multiplayer.is_server():
		_future_settle = _receive_kinematics_settled.bind(round_id, revision, frame, target_position, target_yaw, target_speed, target_crouch, target_action, boots_frame, brew_frame)
		return
	_receive_kinematics(round_id, revision, frame, target_position, target_yaw, target_speed, target_crouch, target_action, boots_frame, brew_frame)

func _on_match_phase_changed(phase: GameState.MatchPhase) -> void:
	if phase == GameState.MatchPhase.FINISHED and _is_local_human() and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _on_game_state_changed(state: GameState.State) -> void:
	trigger_aura(Color.WHITE, 0.0)
	_future_settle = Callable()
	_buffered_power = Callable()
	_pending_actions.clear()
	gadget_revision = 0
	is_interacting = false
	consumed_jump = false
	is_crouched = false
	is_lockpicking = false
	set_frozen_statue(false)
	freeze_nerves = 1.0
	freeze_cooldown = 0.0
	set_actor_state(&"free")
	capture_count = 0
	set_carrying_victim(-1)
	held_relic = false
	held_relic_index = -1
	held_gadget = &""
	mushroom_count = 0
	stamina = MAX_STAMINA
	stun_remaining = 0.0
	landing_end_frame = 0
	stoop_remaining = 0.0
	ability_cooldown = 0.0
	snare_cooldown = 0.0
	attack_cooldown = 0.0
	silent_sprint_timer = 0.0
	_pending_boots_frame = -1
	_boots_start_frame = -1
	_pending_brew_frame = -1
	_brew_start_frame = -1
	speed_boost_timer = 0.0
	speed_boost_multiplier = SOFT_LANDING_BOOST_MULT
	slow_remaining = 0.0
	slow_multiplier = 1.0
	afk_still_timer = 0.0
	soft_landing_cooldown = 0.0
	_gadget_cooldown = 0.0
	_sprint_exhausted = false
	_step_distance_accum = 0.0
	_lunge_timer = 0.0
	_dash_timer = 0.0
	_charge_timer = 0.0
	_leap_active = false
	_action_anim_timer = 0.0
	_remote_target_action = &"idle"
	_remote_target_speed = 0.0
	_remote_current_speed = 0.0
	velocity = Vector3.ZERO
	if state != GameState.State.STARTED:
		_sync_gnome_held_visual()
		if _is_local_human() and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		return
	var hunter_flag := GameState.is_peer_hunter(peer_id)
	var resolved_perks := GameState.get_peer_perks(peer_id, hunter_flag)
	var resolved_archetype := int(GameState.peer_archetypes.get(peer_id, GameState.local_knight_archetype if _is_local_human() else knight_archetype))
	var resolved_hat := int(GameState.peer_hats.get(peer_id, GameState.local_gnome_hat if _is_local_human() else gnome_hat_index))
	apply_role_and_perks(hunter_flag, resolved_perks, resolved_archetype, resolved_hat)
	var spawn_position: Vector3 = GameState.start_positions.get(peer_id, global_position)
	teleport_to(spawn_position, 0)
	if _is_local_human() and _should_capture_mouse() and DisplayServer.get_name() != "headless":
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _refresh_name_label() -> void:
	var resolved_name := display_name
	if resolved_name.is_empty():
		if is_bot:
			resolved_name = ("Рыцарь #" if is_hunter else "Гном #") + str(peer_id)
		else:
			resolved_name = NetworkManager.get_peer_name(peer_id)
	name_label.text = resolved_name
	name_label.position.y = 2.38 if is_hunter else 1.05
	name_label.modulate = Color("f4665c") if is_hunter else Color("9ef5bd")

func _is_local_human() -> bool:
	return not is_bot and is_multiplayer_authority()

func _should_capture_mouse() -> bool:
	return GameState.game_state == GameState.State.STARTED and GameState.match_phase != GameState.MatchPhase.FINISHED and not GameState.is_paused

func _local_peer_id() -> int:
	if GameState.solo_practice_mode:
		return 1
	var multiplayer_api := multiplayer if is_inside_tree() else GameState.multiplayer
	if multiplayer_api == null or multiplayer_api.multiplayer_peer == null:
		return 1
	return multiplayer_api.get_unique_id()
