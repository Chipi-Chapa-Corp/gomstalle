extends Node
class_name BotsController

const GNOME_FLEE_RADIUS := 9.0
const GNOME_SNARE_RADIUS := 6.2
const GNOME_RELIC_SEEK_RADIUS := 12.0
const GNOME_MOUSE_SEEK_RADIUS := 11.0
const KNIGHT_CHASE_RADIUS := 22.0
const KNIGHT_ATTACK_RADIUS := 2.4
const STUCK_CHECK_INTERVAL := 0.7
const STUCK_MIN_DISPLACEMENT := 0.25

var _bot_memory: Dictionary = {}

func reset_memory() -> void:
	_bot_memory.clear()

func step_bots(delta: float, players: Array, world_state: Dictionary) -> void:
	var sunstone_progress: PackedFloat32Array = world_state.get("sunstone_progress", GameState.sunstone_progress)
	var burrow_open: bool = bool(world_state.get("burrow_open", GameState.burrow_open))
	var mouse_king_freed: bool = bool(world_state.get("mouse_king_freed", false))
	var relic_positions: Array = world_state.get("relic_positions", [])
	var noise_pings: Array = world_state.get("noise_pings", [])

	var knights: Array = []
	var gnomes: Array = []
	var caged_gnomes: Array = []
	var carrying_knights: Array = []

	for actor in players:
		if not is_instance_valid(actor):
			continue
		if actor.is_hunter:
			knights.append(actor)
			if int(actor.carried_victim_id) != -1:
				carrying_knights.append(actor)
		else:
			gnomes.append(actor)
			if actor.actor_state == &"caged":
				caged_gnomes.append(actor)

	for actor in players:
		if not is_instance_valid(actor) or not actor.is_bot:
			continue
		var memory := _ensure_memory(actor)
		_tick_memory(memory, delta, actor.global_position)
		if actor.is_hunter:
			_drive_knight_bot(actor, memory, gnomes, caged_gnomes, sunstone_progress, burrow_open, noise_pings)
		else:
			_drive_gnome_bot(actor, memory, knights, gnomes, caged_gnomes, carrying_knights, sunstone_progress, burrow_open, mouse_king_freed, relic_positions)

func _ensure_memory(actor: Node3D) -> Dictionary:
	var actor_id: int = int(actor.peer_id)
	if not _bot_memory.has(actor_id):
		_bot_memory[actor_id] = {
			"patrol_index": actor_id % BazaarLayout.SUNSTONES.size(),
			"stuck_timer": 0.0,
			"last_pos": actor.global_position,
			"strafe_sign": 1.0 if actor_id % 2 == 0 else -1.0,
			"strafe_timer": 0.0,
		}
	return _bot_memory[actor_id]

func _tick_memory(memory: Dictionary, delta: float, current_pos: Vector3) -> void:
	memory["strafe_timer"] = maxf(0.0, float(memory["strafe_timer"]) - delta)
	memory["stuck_timer"] = float(memory["stuck_timer"]) + delta

	if float(memory["stuck_timer"]) >= STUCK_CHECK_INTERVAL:
		var previous_pos: Vector3 = memory["last_pos"]
		var flat_moved := Vector2(current_pos.x - previous_pos.x, current_pos.z - previous_pos.z).length()
		if flat_moved < STUCK_MIN_DISPLACEMENT:
			memory["strafe_sign"] = -float(memory["strafe_sign"])
			memory["strafe_timer"] = 0.7
		memory["stuck_timer"] = 0.0
		memory["last_pos"] = current_pos

func _drive_gnome_bot(
	bot: Node3D,
	memory: Dictionary,
	knights: Array,
	gnomes: Array,
	caged_gnomes: Array,
	carrying_knights: Array,
	sunstone_progress: PackedFloat32Array,
	burrow_open: bool,
	mouse_king_freed: bool,
	relic_positions: Array
) -> void:
	var state: StringName = bot.actor_state
	if state == &"escaped" or state == &"caged":
		_send_inputs(bot, Vector3.ZERO, false, false, false, false, false, false, false, false)
		return
	if state == &"carried":
		_send_inputs(bot, Vector3.ZERO, false, false, false, false, false, false, true, false)
		return
	if state == &"spirit":
		var ally := _find_nearest_free_gnome(bot.global_position, gnomes, bot.peer_id)
		if ally != null:
			var offset_dir := _flat_direction(bot.global_position, ally.global_position)
			var dist := _flat_distance(bot.global_position, ally.global_position)
			_send_inputs(bot, offset_dir if dist > 3.5 else Vector3.ZERO, false, false, false, false, false, false, false, false)
		else:
			_send_inputs(bot, Vector3.ZERO, false, false, false, false, false, false, false, false)
		return

	var nearest_knight := _find_nearest_actor(bot.global_position, knights)
	var knight_dist := _flat_distance(bot.global_position, nearest_knight.global_position) if nearest_knight != null else 999.0

	if nearest_knight != null and knight_dist < GNOME_FLEE_RADIUS:
		var flee_dir := _flat_direction(nearest_knight.global_position, bot.global_position)
		if absf(bot.global_position.x) > BazaarLayout.HALF_WIDTH - 6.0 or absf(bot.global_position.z) > BazaarLayout.HALF_DEPTH - 6.0:
			var center_pull := _flat_direction(bot.global_position, Vector3.ZERO)
			flee_dir = (flee_dir + center_pull * 0.85).normalized()
		flee_dir = _apply_stuck_avoidance(flee_dir, memory)
		var want_jump := float(memory["strafe_timer"]) > 0.45
		var want_snare := knight_dist < GNOME_SNARE_RADIUS
		var want_gadget: bool = bot.held_gadget != &"" and knight_dist < 5.5
		var want_dash := knight_dist < 4.5
		_send_inputs(bot, flee_dir, true, false, want_jump, false, want_gadget, false, want_dash, want_snare)
		return

	if burrow_open:
		var burrow_dir := _apply_stuck_avoidance(_flat_direction(bot.global_position, BazaarLayout.BURROW_POS), memory)
		var sneak_past := knight_dist < 13.5
		_send_inputs(bot, burrow_dir, not sneak_past, sneak_past, float(memory["strafe_timer"]) > 0.5, false, false, false, false, false)
		return

	if not carrying_knights.is_empty():
		var carrier := _find_nearest_actor(bot.global_position, carrying_knights)
		if carrier != null and _flat_distance(bot.global_position, carrier.global_position) < 5.2:
			var chase_carrier := _flat_direction(bot.global_position, carrier.global_position)
			var close_to_bag := bot.global_position.distance_to(carrier.global_position) <= 2.35
			_send_inputs(bot, Vector3.ZERO if close_to_bag else chase_carrier, not close_to_bag, false, false, false, false, close_to_bag, false, false)
			return

	if not caged_gnomes.is_empty() and knight_dist > 10.0:
		var pen_dist := bot.global_position.distance_to(BazaarLayout.PEN_POS)
		if pen_dist <= 2.9:
			_send_inputs(bot, Vector3.ZERO, false, false, false, false, false, true, false, false)
			return
		var pen_dir := _apply_stuck_avoidance(_flat_direction(bot.global_position, BazaarLayout.PEN_POS), memory)
		_send_inputs(bot, pen_dir, knight_dist > 15.0, false, float(memory["strafe_timer"]) > 0.5, false, false, false, false, false)
		return

	if bot.held_relic:
		var deposit_pos := _nearest_unlit_sunstone_pos(bot.global_position, sunstone_progress)
		var deposit_dist := bot.global_position.distance_to(deposit_pos)
		if deposit_dist <= 2.8:
			_send_inputs(bot, Vector3.ZERO, false, false, false, false, false, true, false, false)
			return
		var deposit_dir := _apply_stuck_avoidance(_flat_direction(bot.global_position, deposit_pos), memory)
		_send_inputs(bot, deposit_dir, true, false, float(memory["strafe_timer"]) > 0.5, false, false, false, false, false)
		return

	if not relic_positions.is_empty() and knight_dist > 12.0:
		var nearest_relic := _find_nearest_point(bot.global_position, relic_positions)
		var relic_dist := bot.global_position.distance_to(nearest_relic)
		if relic_dist <= GNOME_RELIC_SEEK_RADIUS:
			if relic_dist <= 2.2:
				_send_inputs(bot, Vector3.ZERO, false, false, false, false, false, true, false, false)
				return
			var relic_dir := _apply_stuck_avoidance(_flat_direction(bot.global_position, nearest_relic), memory)
			_send_inputs(bot, relic_dir, true, false, float(memory["strafe_timer"]) > 0.5, false, false, false, false, false)
			return

	if not mouse_king_freed and knight_dist > 13.0:
		var mouse_pos: Vector3 = BazaarLayout.SIDE_NPCS["mouse_king"]["pos"]
		var mouse_dist := bot.global_position.distance_to(mouse_pos)
		if mouse_dist <= GNOME_MOUSE_SEEK_RADIUS:
			if mouse_dist <= 2.6:
				_send_inputs(bot, Vector3.ZERO, false, false, false, false, false, true, false, false)
				return
			var mouse_dir := _apply_stuck_avoidance(_flat_direction(bot.global_position, mouse_pos), memory)
			_send_inputs(bot, mouse_dir, false, false, float(memory["strafe_timer"]) > 0.5, false, false, false, false, false)
			return

	var target_stone_pos := _nearest_unlit_sunstone_pos(bot.global_position, sunstone_progress)
	var stone_dist := bot.global_position.distance_to(target_stone_pos)
	if stone_dist <= 2.75:
		_send_inputs(bot, Vector3.ZERO, false, false, false, false, false, true, false, false)
		return
	var stone_dir := _apply_stuck_avoidance(_flat_direction(bot.global_position, target_stone_pos), memory)
	var stealth_walk := knight_dist < 13.5
	_send_inputs(bot, stone_dir, not stealth_walk and knight_dist > 16.0, stealth_walk, float(memory["strafe_timer"]) > 0.5, false, false, false, false, false)

func _drive_knight_bot(
	bot: Node3D,
	memory: Dictionary,
	gnomes: Array,
	caged_gnomes: Array,
	sunstone_progress: PackedFloat32Array,
	burrow_open: bool,
	noise_pings: Array
) -> void:
	if int(bot.carried_victim_id) != -1:
		var pen_dist := bot.global_position.distance_to(BazaarLayout.PEN_POS)
		if pen_dist <= 2.9:
			_send_inputs(bot, Vector3.ZERO, false, false, false, false, false, true, false, false)
			return
		var haul_dir := _apply_stuck_avoidance(_flat_direction(bot.global_position, BazaarLayout.PEN_POS), memory)
		_send_inputs(bot, haul_dir, true, false, float(memory["strafe_timer"]) > 0.5, false, false, false, false, false)
		return

	var prey := _find_nearest_free_gnome(bot.global_position, gnomes, 0)
	var chase_range := 90.0 if burrow_open else KNIGHT_CHASE_RADIUS
	if prey != null:
		var prey_dist := bot.global_position.distance_to(prey.global_position)
		if prey_dist <= chase_range:
			var chase_dir := _apply_stuck_avoidance(_flat_direction(bot.global_position, prey.global_position), memory)
			var want_attack := prey_dist <= KNIGHT_ATTACK_RADIUS
			var want_power := prey_dist >= 4.0 and prey_dist <= 11.5
			_send_inputs(bot, chase_dir, true, false, float(memory["strafe_timer"]) > 0.5, want_attack, false, false, want_power, false)
			return

	if not noise_pings.is_empty():
		var latest_ping: Dictionary = noise_pings[noise_pings.size() - 1]
		var ping_pos: Vector3 = latest_ping.get("pos", Vector3.ZERO)
		if bot.global_position.distance_to(ping_pos) > 2.5:
			var ping_dir := _apply_stuck_avoidance(_flat_direction(bot.global_position, ping_pos), memory)
			_send_inputs(bot, ping_dir, true, false, float(memory["strafe_timer"]) > 0.5, false, false, false, false, false)
			return

	var patrol_points: Array[Vector3] = []
	for stone_index in range(BazaarLayout.SUNSTONES.size()):
		if stone_index < sunstone_progress.size() and sunstone_progress[stone_index] < 1.0:
			patrol_points.append(BazaarLayout.SUNSTONES[stone_index]["pos"])
	if not caged_gnomes.is_empty():
		patrol_points.append(BazaarLayout.PEN_POS)
	if burrow_open:
		patrol_points.append(BazaarLayout.BURROW_POS)
	if patrol_points.is_empty():
		patrol_points.append(BazaarLayout.PEN_WELL_TOP)

	var patrol_index: int = int(memory["patrol_index"]) % patrol_points.size()
	var waypoint: Vector3 = patrol_points[patrol_index]
	var want_kick := false
	if bot.global_position.distance_to(waypoint) <= 3.0:
		for stone_index in range(BazaarLayout.SUNSTONES.size()):
			var stone_pos: Vector3 = BazaarLayout.SUNSTONES[stone_index]["pos"]
			if bot.global_position.distance_to(stone_pos) <= 3.1 and sunstone_progress[stone_index] > 0.08 and sunstone_progress[stone_index] < 1.0:
				want_kick = true
		memory["patrol_index"] = (patrol_index + 1) % patrol_points.size()
		waypoint = patrol_points[int(memory["patrol_index"])]

	var patrol_dir := _apply_stuck_avoidance(_flat_direction(bot.global_position, waypoint), memory)
	_send_inputs(bot, patrol_dir, false, false, float(memory["strafe_timer"]) > 0.5, want_kick, false, false, false, false)

func _apply_stuck_avoidance(direction: Vector3, memory: Dictionary) -> Vector3:
	if direction.length_squared() < 0.0001:
		return Vector3.ZERO
	if float(memory["strafe_timer"]) <= 0.0:
		return direction
	var side := Vector3(-direction.z, 0.0, direction.x) * float(memory["strafe_sign"])
	return (direction * 0.45 + side * 0.85).normalized()

func _nearest_unlit_sunstone_pos(origin: Vector3, sunstone_progress: PackedFloat32Array) -> Vector3:
	var best_pos: Vector3 = BazaarLayout.SUNSTONES[0]["pos"]
	var best_dist := INF
	for stone_index in range(BazaarLayout.SUNSTONES.size()):
		if stone_index < sunstone_progress.size() and sunstone_progress[stone_index] >= 1.0:
			continue
		var stone_pos: Vector3 = BazaarLayout.SUNSTONES[stone_index]["pos"]
		var candidate_dist := origin.distance_to(stone_pos)
		if candidate_dist < best_dist:
			best_dist = candidate_dist
			best_pos = stone_pos
	return best_pos

func _find_nearest_actor(origin: Vector3, candidates: Array) -> Node3D:
	var best_actor: Node3D = null
	var best_dist := INF
	for actor in candidates:
		var candidate_dist := origin.distance_to(actor.global_position)
		if candidate_dist < best_dist:
			best_dist = candidate_dist
			best_actor = actor
	return best_actor

func _find_nearest_free_gnome(origin: Vector3, gnomes: Array, exclude_peer_id: int) -> Node3D:
	var best_gnome: Node3D = null
	var best_dist := INF
	for gnome in gnomes:
		if int(gnome.peer_id) == exclude_peer_id:
			continue
		if gnome.actor_state != &"free":
			continue
		var candidate_dist := origin.distance_to(gnome.global_position)
		if candidate_dist < best_dist:
			best_dist = candidate_dist
			best_gnome = gnome
	return best_gnome

func _find_nearest_point(origin: Vector3, points: Array) -> Vector3:
	var best_point: Vector3 = points[0]
	var best_dist := INF
	for point in points:
		var candidate_dist := origin.distance_to(point)
		if candidate_dist < best_dist:
			best_dist = candidate_dist
			best_point = point
	return best_point

func _flat_direction(from_pos: Vector3, to_pos: Vector3) -> Vector3:
	var diff := Vector3(to_pos.x - from_pos.x, 0.0, to_pos.z - from_pos.z)
	if diff.length_squared() < 0.0001:
		return Vector3.ZERO
	return diff.normalized()

func _flat_distance(first_pos: Vector3, second_pos: Vector3) -> float:
	return Vector2(first_pos.x - second_pos.x, first_pos.z - second_pos.z).length()

func _send_inputs(
	bot: Node3D,
	move_dir: Vector3,
	want_sprint: bool,
	want_crouch: bool,
	want_jump: bool,
	want_primary: bool,
	want_secondary: bool,
	want_interact: bool,
	want_power: bool,
	want_snare: bool
) -> void:
	var look_yaw: float = atan2(-move_dir.x, -move_dir.z) if move_dir.length_squared() > 0.001 else float(bot.body_yaw)
	bot.set_bot_inputs(
		move_dir,
		look_yaw,
		want_sprint,
		want_crouch,
		want_jump,
		want_primary,
		want_secondary,
		want_interact,
		want_power,
		want_snare
	)
