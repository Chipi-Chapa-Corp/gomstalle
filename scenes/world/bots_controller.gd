extends Node
class_name BotsController

const Player := preload("res://scenes/player/script.gd")
const Routes := preload("res://scripts/game/bazaar_bot_routes.gd")
const THINK_INTERVAL := 0.1
const KNIGHT_CHASE_RADIUS := 22.0
const KNIGHT_ATTACK_RADIUS := 2.4
const GNOME_FLEE_RADIUS := 7.0
const BAG_DROP_DISTANCE := 1.1

enum InputFlag {
	SPRINT = 1,
	CROUCH = 2,
	ATTACK = 4,
	GADGET = 8,
	INTERACT = 16,
	POWER = 32,
	SNARE = 64,
}

class Memory:
	var action: StringName
	var goal: Vector3
	var anchor: Vector3
	var blocked_since := 0.0
	var stone := -1
	var preferred_stone := randi_range(0, BazaarLayout.SUNSTONES.size() - 1)
	var reconsider_at := 0.0
	var flee_until := 0.0
	var danger := Vector3.INF
	var last_seen := Vector3.INF
	var search_until := 0.0
	var last_ping: Dictionary
	var patrol_index := 0

var _bot_memory: Dictionary[int, Memory] = {}
var _routes: Routes
var _time := 0.0
var _next_think := 0.0
var _rescuer := -1
var _patrol_start := 0

func reset_memory() -> void:
	_bot_memory.clear()
	_time = 0.0
	_next_think = 0.0
	_rescuer = -1

func step_bots(delta: float, players: Array, world_state: Dictionary) -> void:
	_time += delta
	if _time < _next_think:
		return
	var knights: Array[Player] = []
	var gnomes: Array[Player] = []
	var bots: Array[Player] = []
	var caged := false
	for actor: Player in players:
		if actor.is_queued_for_deletion():
			continue
		if actor.is_bot:
			bots.append(actor)
		if actor.is_hunter:
			knights.append(actor)
		elif actor.actor_state == &"free":
			gnomes.append(actor)
		elif actor.actor_state == &"caged":
			caged = true
	if bots.is_empty():
		return
	if not _routes:
		_routes = Routes.new(get_parent())
	if not _routes.ready():
		return

	_next_think = _time + THINK_INTERVAL
	var progress: PackedFloat32Array = world_state.get("sunstone_progress", GameState.sunstone_progress)
	var open: bool = world_state.get("burrow_open", GameState.burrow_open)
	var can_spare_ally := gnomes.size() > 1 or not GameState.escaped_peer_ids.is_empty()
	var rescue_time := 12.0 if _rescuer != -1 else 21.0
	var can_rescue := not open or (can_spare_ally and GameState.phase_timer > rescue_time)
	_rescuer = _pick_rescuer(gnomes) if caged and can_rescue else -1
	if _bot_memory.is_empty():
		_patrol_start = randi_range(0, BazaarLayout.SUNSTONES.size() - 1)
	for bot in bots:
		if not _bot_memory.has(bot.peer_id):
			var initial := Memory.new()
			initial.anchor = bot.global_position
			if bot.is_hunter:
				initial.patrol_index = _patrol_start + knights.find(bot) * 2
			_bot_memory[bot.peer_id] = initial
		var memory := _bot_memory[bot.peer_id]
		if bot.is_hunter:
			_drive_knight(bot, memory, gnomes, progress, open, world_state)
		else:
			_drive_gnome(bot, memory, knights, gnomes, progress, open, world_state)

func _pick_rescuer(gnomes: Array[Player]) -> int:
	for gnome in gnomes:
		if gnome.peer_id == _rescuer:
			return _rescuer
	var chosen := -1
	var best := INF
	for gnome in gnomes:
		if not gnome.is_bot:
			continue
		var cost := _routes.distance(gnome.global_position, BazaarLayout.PEN_POS)
		if gnome.held_relic or gnome.is_interacting:
			cost += 12.0
		if cost < best:
			chosen = gnome.peer_id
			best = cost
	return chosen

func _drive_gnome(bot: Player, memory: Memory, knights: Array[Player], gnomes: Array[Player], progress: PackedFloat32Array, open: bool, world: Dictionary) -> void:
	var position := bot.global_position
	if bot.actor_state != &"free":
		memory.stone = -1
		memory.flee_until = 0.0
		if bot.actor_state == &"spirit" and not gnomes.is_empty():
			var ally := gnomes[0]
			for candidate in gnomes:
				if position.distance_to(candidate.global_position) < position.distance_to(ally.global_position):
					ally = candidate
			_steer(bot, memory, &"follow", ally.global_position, 0, 3.5)
		else:
			var wriggle := bot.actor_state == &"carried" and _can_wriggle(bot, knights)
			_steer(bot, memory, bot.actor_state, position, InputFlag.POWER if wriggle else 0)
		return

	var threat: Player
	var carrier: Player
	var danger_range := 14.0
	var bag_range := 6.5
	for knight in knights:
		var gap := position.distance_to(knight.global_position)
		if gap >= danger_range or not _clear_sight(bot, knight):
			continue
		if knight.carried_victim_id != -1:
			if gap < bag_range:
				carrier = knight
				bag_range = gap
		elif knight.stun_remaining < 0.5:
			threat = knight
			danger_range = gap

	var rescuing := bot.peer_id == _rescuer
	var can_reach_bag := carrier and (bag_range < 2.45 or carrier.global_position.distance_to(BazaarLayout.PEN_POS) > 6.5)
	if can_reach_bag and not rescuing and not open and danger_range > 5.0:
		memory.flee_until = 0.0
		var flags: int = InputFlag.SPRINT
		if bag_range < 2.45:
			flags |= InputFlag.INTERACT
		if bot.held_gadget == &"net" and bag_range < 4.4:
			flags |= InputFlag.GADGET
		_steer(bot, memory, &"untie", carrier.global_position, flags, 1.15)
		return

	var defenses := 0
	if threat and danger_range < GNOME_FLEE_RADIUS:
		memory.danger = threat.global_position
		if danger_range < 5.8:
			defenses |= InputFlag.SNARE
		if danger_range < 4.5:
			defenses |= InputFlag.POWER
			if bot.held_gadget != &"" and bot.held_gadget != &"catalyst":
				defenses |= InputFlag.GADGET
		if (not open or rescuing) and (_time >= memory.flee_until or position.distance_to(memory.goal) < 1.2):
			memory.flee_until = _time + 1.3
			memory.reconsider_at = 0.0
			memory.goal = _escape_point(position, memory.danger)
	if open and not rescuing:
		_steer(bot, memory, &"escape", BazaarLayout.BURROW_POS, InputFlag.SPRINT | defenses)
		return
	if _time < memory.flee_until:
		_steer(bot, memory, &"evade", memory.goal, InputFlag.SPRINT | defenses)
		return
	if rescuing:
		_work(bot, memory, &"rescue", BazaarLayout.PEN_POS, 3.1)
		return

	if not bot.held_relic and not (memory.action == &"charge" and bot.is_interacting):
		var relics: Array = world.get("relic_positions", [])
		if memory.action == &"retrieve" and relics.has(memory.goal):
			_work(bot, memory, &"retrieve", memory.goal, 2.1)
			return
		if memory.action != &"charge" and danger_range > 10.0:
			var relic := _nearby_relic(position, relics)
			if relic != Vector3.INF:
				_work(bot, memory, &"retrieve", relic, 2.1)
				return
		var mouse: Vector3 = BazaarLayout.SIDE_NPCS["mouse_king"]["pos"]
		if not world.get("mouse_king_freed", false) and position.distance_to(mouse) < 6.0 and absf(position.y - mouse.y) < 1.0:
			if memory.action == &"mouse" or not _assigned(&"mouse", mouse):
				_work(bot, memory, &"mouse", mouse, 2.6)
				return

	if memory.stone == -1 or progress[memory.stone] >= 1.0 or (_time >= memory.reconsider_at and not bot.is_interacting):
		var marked := _nearest_marker(bot, knights, world)
		if marked and memory.danger == Vector3.INF:
			memory.danger = marked.global_position
		memory.stone = _pick_stone(position, memory, progress)
		memory.reconsider_at = _time + 3.0
		memory.danger = Vector3.INF
	if memory.stone == -1:
		_steer(bot, memory, &"wait", position)
		return
	var goal: Vector3 = BazaarLayout.SUNSTONES[memory.stone]["pos"]
	_work(bot, memory, &"charge", goal, 2.65, danger_range < 12.0)

func _can_wriggle(bot: Player, knights: Array[Player]) -> bool:
	for knight in knights:
		if knight.carried_victim_id != bot.peer_id or knight.wriggle_sway_strength < 0.8:
			continue
		var behind := Vector3(sin(knight.body_yaw), 0.0, cos(knight.body_yaw))
		if knight.velocity.dot(behind) >= 0.0:
			return true
		var drop := PhysicsPointQueryParameters3D.new()
		drop.position = knight.global_position + behind * BAG_DROP_DISTANCE + Vector3.UP * Player.GNOME_RADIUS
		drop.collision_mask = 1
		return bot.get_world_3d().direct_space_state.intersect_point(drop, 1).is_empty()
	return true

func _work(bot: Player, memory: Memory, action: StringName, goal: Vector3, reach: float, sneak: bool = false) -> void:
	var position := bot.global_position
	if position.distance_to(goal) <= reach and absf(position.y - goal.y) < 1.0:
		_steer(bot, memory, action, goal, InputFlag.INTERACT, reach)
	else:
		_steer(bot, memory, action, goal, InputFlag.CROUCH if sneak else InputFlag.SPRINT)

func _nearby_relic(origin: Vector3, relics: Array) -> Vector3:
	var closest := Vector3.INF
	var best := 12.0
	for relic: Vector3 in relics:
		if origin.distance_to(relic) >= best or _assigned(&"retrieve", relic):
			continue
		var cost := _routes.distance(origin, relic)
		if cost < best:
			best = cost
			closest = relic
	return closest

func _assigned(action: StringName, goal: Vector3) -> bool:
	for memory in _bot_memory.values():
		if memory.action == action and memory.goal == goal:
			return true
	return false

func _pick_stone(origin: Vector3, memory: Memory, progress: PackedFloat32Array) -> int:
	var chosen := -1
	var best := INF
	for index in BazaarLayout.SUNSTONES.size():
		if progress[index] >= 1.0:
			continue
		var goal: Vector3 = BazaarLayout.SUNSTONES[index]["pos"]
		var cost := _routes.distance(origin, goal) - progress[index] * 14.0
		if index == memory.preferred_stone:
			cost -= 8.0
		if goal.distance_to(memory.danger) < 10.0:
			cost += 32.0
		elif index == memory.stone:
			cost -= 6.0
		var teammates := 0
		for other in _bot_memory.values():
			if other != memory and other.stone == index:
				teammates += 1
		if teammates > 0:
			cost += 8.0 + 18.0 * (teammates - 1)
		if cost < best:
			best = cost
			chosen = index
	return chosen

func _escape_point(origin: Vector3, danger: Vector3) -> Vector3:
	var away := (origin - danger).slide(Vector3.UP).normalized()
	var best := -INF
	var escape := origin
	for turn in [0.0, -0.85, 0.85, -1.6, 1.6]:
		var aim := origin + away.rotated(Vector3.UP, turn) * 9.0
		var route := _routes.path(origin, aim, false)
		if route.size() < 2:
			continue
		var endpoint := _routes.ahead(route, origin, 8.0)
		var heading := (route[1] - origin).normalized()
		var score := endpoint.distance_to(danger) + heading.dot(away) * 4.0
		if score > best:
			best = score
			escape = endpoint
	return escape

func _drive_knight(bot: Player, memory: Memory, gnomes: Array[Player], progress: PackedFloat32Array, open: bool, world: Dictionary) -> void:
	var position := bot.global_position
	if bot.carried_victim_id != -1:
		memory.search_until = 0.0
		var near_pen := position.distance_to(BazaarLayout.PEN_POS) <= 3.05 and absf(position.y - BazaarLayout.PEN_POS.y) < 1.0
		var flags := InputFlag.INTERACT if near_pen else InputFlag.SPRINT
		var carry_forward := Vector3(-sin(bot.body_yaw), 0.0, -cos(bot.body_yaw))
		for gnome in gnomes:
			var offset := gnome.global_position - position
			if offset.length() <= 2.35 and carry_forward.dot(offset.slide(Vector3.UP).normalized()) >= 0.2 and _clear_sight(bot, gnome):
				flags |= InputFlag.ATTACK
				break
		_steer(bot, memory, &"haul", BazaarLayout.PEN_POS, flags, 3.05 if near_pen else 0.0)
		return

	var quarry: Player
	var nearest := KNIGHT_CHASE_RADIUS
	var forward := Vector3(-sin(bot.body_yaw), 0.0, -cos(bot.body_yaw))
	for gnome in gnomes:
		var offset := gnome.global_position - position
		var gap := offset.length()
		if gap > nearest or (gnome.is_crouched and gap > 12.0):
			continue
		if forward.dot(offset.slide(Vector3.UP).normalized()) < 0.3:
			continue
		if _clear_sight(bot, gnome):
			quarry = gnome
			nearest = gap

	if quarry:
		memory.last_seen = quarry.global_position
		memory.search_until = _time + 3.5
		var flags: int = InputFlag.SPRINT
		if nearest <= KNIGHT_ATTACK_RADIUS:
			flags |= InputFlag.ATTACK
		elif nearest > 4.0 and nearest < 11.5:
			flags |= InputFlag.POWER
		_steer(bot, memory, &"hunt", memory.last_seen, flags)
		return

	var marked := _nearest_marker(bot, gnomes, world)
	if marked:
		memory.last_seen = marked.global_position
		memory.search_until = _time + 2.0
	elif not open:
		var pings: Array = world.get("noise_pings", [])
		if not pings.is_empty() and pings[-1]["remaining"] > 0.0 and not is_same(memory.last_ping, pings[-1]):
			memory.last_ping = pings[-1]
			var ping: Vector3 = memory.last_ping["pos"]
			var distance := position.distance_to(ping)
			var closer := _time >= memory.search_until or distance < position.distance_to(memory.last_seen)
			if distance > 2.5 and closer and not _assigned(&"search", ping):
				memory.last_seen = ping
				memory.search_until = _time + clampf(distance / 5.0, 2.0, 6.0)

	if _time < memory.search_until and position.distance_to(memory.last_seen) > 1.1:
		var flags: int = InputFlag.SPRINT
		if bot.knight_archetype == GameState.KnightArchetype.OLD_MOSS and position.distance_to(memory.last_seen) < 9.0:
			flags |= InputFlag.POWER
		_steer(bot, memory, &"search", memory.last_seen, flags)
		return
	memory.search_until = 0.0
	if open:
		var approaches := [BazaarLayout.BURROW_POS, BazaarLayout.BURROW_DRAIN_EXIT, BazaarLayout.BURROW_POS + Vector3.FORWARD * 6.0]
		if position.distance_to(approaches[memory.patrol_index % approaches.size()]) < 2.0:
			memory.patrol_index += 1
		_steer(bot, memory, &"guard", approaches[memory.patrol_index % approaches.size()], InputFlag.SPRINT)
		return

	var kick := false
	for _attempt in BazaarLayout.SUNSTONES.size():
		var index := memory.patrol_index % BazaarLayout.SUNSTONES.size()
		var target: Vector3 = BazaarLayout.SUNSTONES[index]["pos"]
		if progress[index] < 1.0:
			if position.distance_to(target) > 2.8 or absf(position.y - target.y) >= 1.0:
				_steer(bot, memory, &"patrol", target, InputFlag.ATTACK if kick else 0)
				return
			kick = progress[index] > 0.0
		memory.patrol_index += 1

func _nearest_marker(bot: Player, opponents: Array[Player], world: Dictionary) -> Player:
	var viewer := "knight" if bot.is_hunter else "gnome"
	var target: Player
	var nearest := INF
	for marker: Dictionary in world.get("reveals", []):
		if marker["viewer_role"] != viewer or marker["remaining"] <= 0.0:
			continue
		for rival in opponents:
			if marker["target_peer_id"] == rival.peer_id:
				var distance := bot.global_position.distance_squared_to(rival.global_position)
				if distance < nearest:
					nearest = distance
					target = rival
				break
	return target

func _clear_sight(observer: Player, target: Player) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(observer.get_aim_origin(), target.get_aim_origin(), 1)
	return observer.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _steer(bot: Player, memory: Memory, action: StringName, goal: Vector3, flags: int = 0, stop_distance: float = 0.0) -> void:
	var position := bot.global_position
	var direction := Vector3.ZERO
	var focus := goal
	var jump := false
	if position.distance_to(goal) > stop_distance:
		var route := _routes.path(position, goal, bot.is_hunter)
		direction = _routes.direction(route, position, goal)
		if route.size() > 1 and action != &"hunt":
			focus = _routes.ahead(route, position, 2.2)
	if direction.is_zero_approx() or action != memory.action or bot.stun_remaining > 0.0 or (position - memory.anchor).slide(Vector3.UP).length_squared() > 0.25:
		memory.anchor = position
		memory.blocked_since = _time
	elif _time - memory.blocked_since > 0.7:
		jump = bot.is_on_floor()
		if bot.is_hunter and bot.carried_victim_id == -1:
			flags |= InputFlag.INTERACT
		if _time - memory.blocked_since > 1.5:
			direction = direction.rotated(Vector3.UP, PI * 0.45)
			if _time - memory.blocked_since > 2.0:
				memory.blocked_since = _time
				memory.reconsider_at = 0.0
				memory.patrol_index += 1
	memory.action = action
	memory.goal = goal
	var facing := (focus - position).slide(Vector3.UP)
	var yaw := atan2(-facing.x, -facing.z) if not facing.is_zero_approx() else bot.body_yaw
	bot.set_bot_inputs(
		direction, yaw,
		bool(flags & InputFlag.SPRINT),
		bool(flags & InputFlag.CROUCH),
		jump,
		bool(flags & InputFlag.ATTACK),
		bool(flags & InputFlag.GADGET),
		bool(flags & InputFlag.INTERACT),
		bool(flags & InputFlag.POWER),
		bool(flags & InputFlag.SNARE)
	)
