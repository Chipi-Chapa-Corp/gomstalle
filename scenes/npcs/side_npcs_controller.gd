extends Node3D
class_name SideNpcsController

const MAP_LAYOUT := preload("res://scripts/game/map_layout.gd")

signal npc_announcement(title: String, color: Color, world_pos: Vector3)
signal reveal_requested(target_role: String, target_peer_id: int, duration: float, color: Color, reason: String)
signal gadget_granted(peer_id: int, gadget_id: StringName)
signal global_buff_applied(side: String, duration: float)

const MOUSE_FREE_DURATION := 4.0
const MOUSE_TUNNEL_COOLDOWN := 4.0
const MOUSE_PEN_SPEED_BONUS := 1.5
const CELLAR_WARNING_COOLDOWN := 10.0
const CELLAR_THRESHOLD_Y := -1.8

const MUSHROOM_RESPAWN_TIME := 30.0
const WITCH_MIST_DURATION := 6.0
const WITCH_GADGETS: Array[StringName] = [&"smoke", &"brew", &"catalyst"]

const OWL_REVEAL_DURATION := 3.5
const OWL_TARGET_COOLDOWN := 8.0
const OWL_DISTRACT_DURATION := 8.0
const OWL_HOOT_PULSE_DURATION := 0.9

const GOBLIN_SNITCH_COOLDOWN := 25.0
const GOBLIN_SNITCH_DURATION := 5.0
const GOBLIN_INTIMIDATE_DURATION := 1.5
const GOBLIN_POINT_DURATION := 4.0
const GOBLIN_GADGETS: Array[StringName] = [&"net", &"whistle"]

const WIZARD_SPAWN_TIME := 55.0
const WIZARD_ACTIVE_DURATION := 15.0
const WIZARD_GNOME_BUFF_DURATION := 12.0
const WIZARD_KNIGHT_BUFF_DURATION := 5.0

var mouse_king_freed: bool = false
var mouse_king_progress: float = 0.0
var pen_unlock_speed_bonus: float = 1.0

var witch_mist_timer: float = 0.0

var owl_distract_timer: float = 0.0
var owl_distract_target: Vector3 = Vector3.ZERO

var goblin_snitch_cd: float = 0.0

var wizard_ghost_active: bool = false
var wizard_ghost_claimed: bool = false
var wizard_ghost_spawned_this_match: bool = false
var wizard_ghost_timer: float = 0.0
var wizard_ghost_claimer_side: String = ""

var match_time: float = 0.0
var match_clock_running: bool = false

var _anim_time: float = 0.0
var _tunnel_cooldowns: Dictionary = {}
var _knights_in_cellar: Dictionary = {}
var _cellar_warning_cooldown: float = 0.0

var _mushroom_nodes: Array[Node3D] = []
var _mushroom_respawn_timers: PackedFloat32Array = PackedFloat32Array()

var _owl_target_cooldowns: Dictionary = {}
var _owl_look_target: Vector3 = Vector3.ZERO
var _owl_has_look_target: bool = false
var _owl_hoot_pulse_timer: float = 0.0

var _goblin_intimidate_progress: Dictionary = {}
var _goblin_point_timer: float = 0.0
var _goblin_point_yaw: float = 0.0

var _mouse_root: Node3D
var _mouse_body_pivot: Node3D
var _mouse_cage_door: Node3D
var _mouse_label: Label3D
var _tunnel_a_glow: MeshInstance3D
var _tunnel_b_glow: MeshInstance3D
var _tunnel_a_label: Label3D
var _tunnel_b_label: Label3D

var _witch_root: Node3D
var _witch_figure_pivot: Node3D
var _witch_ladle_pivot: Node3D
var _witch_bubbles: Array[MeshInstance3D] = []
var _witch_mist_mesh: MeshInstance3D
var _witch_mist_material: StandardMaterial3D
var _witch_label: Label3D

var _owl_root: Node3D
var _owl_body_pivot: Node3D
var _owl_head_pivot: Node3D
var _owl_eye_material: StandardMaterial3D
var _owl_hoot_ring: MeshInstance3D
var _owl_hoot_ring_material: StandardMaterial3D
var _owl_hoot_player: AudioStreamPlayer3D
var _owl_label: Label3D

var _goblin_root: Node3D
var _goblin_body_pivot: Node3D
var _goblin_point_arm: Node3D
var _goblin_lantern_pivot: Node3D
var _goblin_label: Label3D

var _wizard_root: Node3D
var _wizard_body_pivot: Node3D
var _wizard_beam_mesh: MeshInstance3D
var _wizard_rune_ring: MeshInstance3D
var _wizard_smoke_puffs: Array[MeshInstance3D] = []
var _wizard_label: Label3D
var _npc_spring_solvers: Array[SpringChainSolver] = []

func _init() -> void:
	_mushroom_respawn_timers.resize(MAP_LAYOUT.MUSHROOM_SPAWNS.size())
	_mushroom_respawn_timers.fill(0.0)

func _ready() -> void:
	_build_mouse_king()
	_build_witch_and_mushrooms()
	_build_owl()
	_build_goblin()
	_build_wizard_ghost()
	reset_npcs()

func _process(delta: float) -> void:
	_anim_time += delta
	_step_world_timers(delta)
	_animate_mouse_king()
	_animate_witch_and_mushrooms(delta)
	_animate_owl(delta)
	_animate_goblin(delta)
	_animate_wizard_ghost(delta)
	var wind_vec := Vector3(sin(_anim_time * 1.8) * 0.4, 0.0, cos(_anim_time * 1.5) * 0.3)
	for solver in _npc_spring_solvers:
		solver.step(delta, wind_vec)

func reset_npcs() -> void:
	mouse_king_freed = false
	mouse_king_progress = 0.0
	pen_unlock_speed_bonus = 1.0
	_tunnel_cooldowns.clear()
	_knights_in_cellar.clear()
	_cellar_warning_cooldown = 0.0
	_update_mouse_king_visuals()

	witch_mist_timer = 0.0
	_witch_mist_mesh.visible = false
	for mushroom_index in range(_mushroom_nodes.size()):
		_mushroom_respawn_timers[mushroom_index] = 0.0
		_mushroom_nodes[mushroom_index].visible = true

	owl_distract_timer = 0.0
	owl_distract_target = Vector3.ZERO
	_owl_target_cooldowns.clear()
	_owl_has_look_target = false
	_owl_hoot_pulse_timer = 0.0
	_owl_head_pivot.rotation = Vector3.ZERO
	_owl_hoot_ring.visible = false
	_owl_eye_material.albedo_color = Color("ffd24a")
	_owl_eye_material.emission = Color("ffbe2e")
	_owl_eye_material.emission_energy_multiplier = 2.6

	goblin_snitch_cd = 0.0
	_goblin_intimidate_progress.clear()
	_goblin_point_timer = 0.0
	_goblin_body_pivot.rotation.y = 0.0
	_goblin_point_arm.rotation = Vector3.ZERO
	_goblin_label.text = MAP_LAYOUT.SIDE_NPCS["goblin"]["name"]

	wizard_ghost_active = false
	wizard_ghost_claimed = false
	wizard_ghost_spawned_this_match = false
	wizard_ghost_timer = 0.0
	wizard_ghost_claimer_side = ""
	match_time = 0.0
	_wizard_root.visible = false

func start_match_clock() -> void:
	match_time = 0.0
	match_clock_running = true
	wizard_ghost_spawned_this_match = false

func stop_match_clock() -> void:
	match_clock_running = false

func get_public_state() -> Dictionary:
	return {
		"mouse": mouse_king_progress,
		"mushrooms": _mushroom_respawn_timers.duplicate(),
		"mist": witch_mist_timer,
		"distraction": owl_distract_timer,
		"hoot": _owl_hoot_pulse_timer,
		"snitch": goblin_snitch_cd,
		"point": _goblin_point_timer,
		"yaw": _goblin_point_yaw if _goblin_point_timer > 0.0 else 0.0,
		"wizard": wizard_ghost_timer,
		"spawned": wizard_ghost_spawned_this_match,
		"side": wizard_ghost_claimer_side,
	}

func apply_public_state(state: Dictionary) -> void:
	if mouse_king_progress != state["mouse"]:
		mouse_king_progress = state["mouse"]
		mouse_king_freed = mouse_king_progress >= 1.0
		pen_unlock_speed_bonus = MOUSE_PEN_SPEED_BONUS if mouse_king_freed else 1.0
		_update_mouse_king_visuals()
	_mushroom_respawn_timers = state["mushrooms"]
	for mushroom_index in _mushroom_nodes.size():
		_mushroom_nodes[mushroom_index].visible = _mushroom_respawn_timers[mushroom_index] <= 0.0
	witch_mist_timer = state["mist"]
	_witch_mist_mesh.visible = witch_mist_timer > 0.0
	owl_distract_timer = state["distraction"]
	if _owl_hoot_pulse_timer <= 0.0 and state["hoot"] > 0.0:
		_trigger_owl_hoot()
	_owl_hoot_pulse_timer = state["hoot"]
	goblin_snitch_cd = state["snitch"]
	_goblin_point_timer = state["point"]
	_goblin_point_yaw = state["yaw"]
	_goblin_label.text = "ОН ТАМ, ШЕФ!" if _goblin_point_timer > 0.0 else MAP_LAYOUT.SIDE_NPCS["goblin"]["name"]
	wizard_ghost_timer = state["wizard"]
	wizard_ghost_active = wizard_ghost_timer > 0.0
	wizard_ghost_spawned_this_match = state["spawned"]
	wizard_ghost_claimer_side = state["side"]
	wizard_ghost_claimed = not wizard_ghost_claimer_side.is_empty()
	_wizard_root.visible = wizard_ghost_active

func interact_mouse_king(peer_id: int, delta: float, speed_mult: float = 1.0) -> bool:
	if mouse_king_freed or peer_id < 0:
		return false
	var step_progress := (delta * maxf(speed_mult, 0.1)) / MOUSE_FREE_DURATION
	mouse_king_progress = minf(1.0, mouse_king_progress + step_progress)
	if mouse_king_progress >= 1.0:
		mouse_king_freed = true
		pen_unlock_speed_bonus = MOUSE_PEN_SPEED_BONUS
		_update_mouse_king_visuals()
		var mouse_pos: Vector3 = MAP_LAYOUT.SIDE_NPCS["mouse_king"]["pos"]
		npc_announcement.emit("Мышиный Король свободен! Тайный ход открыт!", Color("f3c465"), mouse_pos)
		return true
	_update_mouse_king_visuals()
	return false

func can_use_mouse_tunnel(peer_id: int, is_knight: bool) -> bool:
	if not mouse_king_freed or is_knight:
		return false
	return get_tunnel_cooldown(peer_id) <= 0.0

func get_tunnel_cooldown(peer_id: int) -> float:
	return float(_tunnel_cooldowns.get(peer_id, 0.0))

func try_use_mouse_tunnel(peer_id: int, world_pos: Vector3, is_knight: bool, interact_radius: float = 2.8) -> Dictionary:
	if not mouse_king_freed:
		return {"ok": false, "reason": "closed"}
	if is_knight:
		return {"ok": false, "reason": "knights_blocked"}
	var remaining_cd := get_tunnel_cooldown(peer_id)
	if remaining_cd > 0.0:
		return {"ok": false, "reason": "cooldown", "cooldown": remaining_cd}
	var mouse_data: Dictionary = MAP_LAYOUT.SIDE_NPCS["mouse_king"]
	var tunnel_a: Vector3 = mouse_data["tunnel_a"]
	var tunnel_b: Vector3 = mouse_data["tunnel_b"]
	var dist_a := world_pos.distance_to(tunnel_a)
	var dist_b := world_pos.distance_to(tunnel_b)
	if dist_a <= interact_radius and dist_a <= dist_b:
		_tunnel_cooldowns[peer_id] = MOUSE_TUNNEL_COOLDOWN
		return {"ok": true, "from": tunnel_a, "destination": tunnel_b, "cooldown": MOUSE_TUNNEL_COOLDOWN}
	if dist_b <= interact_radius:
		_tunnel_cooldowns[peer_id] = MOUSE_TUNNEL_COOLDOWN
		return {"ok": true, "from": tunnel_b, "destination": tunnel_a, "cooldown": MOUSE_TUNNEL_COOLDOWN}
	return {"ok": false, "reason": "too_far"}

func check_knights_in_cellar(knight_positions: Dictionary) -> void:
	if not mouse_king_freed:
		return
	var active_ids: Array[int] = []
	for raw_peer_id in knight_positions.keys():
		var knight_id := int(raw_peer_id)
		active_ids.append(knight_id)
		var knight_pos := _extract_position(knight_positions[raw_peer_id])
		var inside_cellar := knight_pos.y <= CELLAR_THRESHOLD_Y
		var was_inside := bool(_knights_in_cellar.get(knight_id, false))
		_knights_in_cellar[knight_id] = inside_cellar
		if inside_cellar and not was_inside and _cellar_warning_cooldown <= 0.0:
			_cellar_warning_cooldown = CELLAR_WARNING_COOLDOWN
			npc_announcement.emit("Мышиный Король пищит: Рыцарь в Погребе!", Color("ff9e57"), knight_pos)
	for tracked_id in _knights_in_cellar.keys():
		if not active_ids.has(int(tracked_id)):
			_knights_in_cellar.erase(tracked_id)

func try_pickup_mushroom(world_pos: Vector3, pickup_radius: float = 1.8) -> bool:
	var best_index := -1
	var best_distance := pickup_radius
	for mushroom_index in range(MAP_LAYOUT.MUSHROOM_SPAWNS.size()):
		if _mushroom_respawn_timers[mushroom_index] > 0.0:
			continue
		var distance := world_pos.distance_to(MAP_LAYOUT.MUSHROOM_SPAWNS[mushroom_index])
		if distance <= best_distance:
			best_distance = distance
			best_index = mushroom_index
	if best_index == -1:
		return false
	_mushroom_respawn_timers[best_index] = MUSHROOM_RESPAWN_TIME
	_mushroom_nodes[best_index].visible = false
	return true

func get_active_mushroom_positions() -> Array[Vector3]:
	var active_positions: Array[Vector3] = []
	for mushroom_index in range(MAP_LAYOUT.MUSHROOM_SPAWNS.size()):
		if _mushroom_respawn_timers[mushroom_index] <= 0.0:
			active_positions.append(MAP_LAYOUT.MUSHROOM_SPAWNS[mushroom_index])
	return active_positions

func is_point_in_witch_mist(world_pos: Vector3) -> bool:
	if witch_mist_timer <= 0.0:
		return false
	var witch_data: Dictionary = MAP_LAYOUT.SIDE_NPCS["witch"]
	var center: Vector3 = witch_data["pos"]
	var mist_radius := float(witch_data["mist_radius"])
	var mist_height := float(witch_data["mist_height"])
	var horizontal_dist := Vector2(world_pos.x - center.x, world_pos.z - center.z).length()
	var height_offset := world_pos.y - center.y
	return horizontal_dist <= mist_radius and height_offset >= -0.35 and height_offset <= mist_height

func interact_witch(peer_id: int, mushroom_count: int, required_cost: int = 2) -> Dictionary:
	var witch_data: Dictionary = MAP_LAYOUT.SIDE_NPCS["witch"]
	var witch_pos: Vector3 = witch_data["pos"]
	var mist_radius := float(witch_data["mist_radius"])
	var mist_height := float(witch_data["mist_height"])
	if mushroom_count < required_cost:
		return {
			"ok": false,
			"consumed": 0,
			"gadget": &"",
			"mist_duration": 0.0,
			"reason": "not_enough_mushrooms",
		}
	var chosen_gadget: StringName = WITCH_GADGETS[randi() % WITCH_GADGETS.size()]
	witch_mist_timer = WITCH_MIST_DURATION
	_witch_mist_mesh.visible = true
	gadget_granted.emit(peer_id, chosen_gadget)
	npc_announcement.emit("Лесная Ведьма сварила зелье и подняла туман!", Color("4de094"), witch_pos)
	return {
		"ok": true,
		"consumed": required_cost,
		"gadget": chosen_gadget,
		"mist_duration": WITCH_MIST_DURATION,
		"mist_center": witch_pos,
		"mist_radius": mist_radius,
		"mist_height": mist_height,
	}

func step_owl(delta: float, gnome_states: Array[Dictionary], owl_radius_mult: float = 1.0) -> void:
	for tracked_peer_id in _owl_target_cooldowns.keys():
		var updated_cd := float(_owl_target_cooldowns[tracked_peer_id]) - delta
		if updated_cd <= 0.0:
			_owl_target_cooldowns.erase(tracked_peer_id)
		else:
			_owl_target_cooldowns[tracked_peer_id] = updated_cd

	if owl_distract_timer > 0.0:
		owl_distract_timer = maxf(0.0, owl_distract_timer - delta)
		_owl_look_target = owl_distract_target
		_owl_has_look_target = true
		return

	var owl_data: Dictionary = MAP_LAYOUT.SIDE_NPCS["owl"]
	var watch_center: Vector3 = owl_data["watch_center"]
	var effective_radius := float(owl_data["watch_radius"]) * maxf(owl_radius_mult, 0.1)

	var nearest_runner_distance := INF
	var found_runner := false
	var nearest_runner_pos := Vector3.ZERO

	for gnome_state in gnome_states:
		var is_unavailable := bool(gnome_state.get("captured", false)) or bool(gnome_state.get("escaped", false))
		if is_unavailable:
			continue
		var is_sprinting := bool(gnome_state.get("sprinting", gnome_state.get("is_sprinting", false)))
		var is_crouching := bool(gnome_state.get("crouching", gnome_state.get("is_crouching", false)))
		var is_owl_immune := bool(gnome_state.get("owl_immune", false))
		if not is_sprinting or is_crouching or is_owl_immune:
			continue
		var gnome_pos: Vector3 = gnome_state.get("pos", Vector3.ZERO)
		if gnome_pos.y <= CELLAR_THRESHOLD_Y:
			continue
		var horizontal_dist := Vector2(gnome_pos.x - watch_center.x, gnome_pos.z - watch_center.z).length()
		if horizontal_dist > effective_radius:
			continue
		if horizontal_dist < nearest_runner_distance:
			nearest_runner_distance = horizontal_dist
			nearest_runner_pos = gnome_pos
			found_runner = true
		var gnome_id := int(gnome_state.get("peer_id", gnome_state.get("id", 0)))
		if float(_owl_target_cooldowns.get(gnome_id, 0.0)) <= 0.0:
			_owl_target_cooldowns[gnome_id] = OWL_TARGET_COOLDOWN
			_trigger_owl_hoot()
			reveal_requested.emit("knight", gnome_id, OWL_REVEAL_DURATION, Color("ff7a70"), "СОВА!")
			npc_announcement.emit("УХУ! Сова-Страж заметила бегущего гнома!", Color("ff7a70"), owl_data.pos)

	_owl_has_look_target = found_runner
	if found_runner:
		_owl_look_target = nearest_runner_pos

func distract_owl(target_pos: Vector3) -> void:
	owl_distract_timer = OWL_DISTRACT_DURATION
	owl_distract_target = target_pos
	_owl_look_target = target_pos
	_owl_has_look_target = true
	_trigger_owl_hoot()
	npc_announcement.emit("УХУ! Свисток отвлёк Сову-Стража!", Color("f3c465"), target_pos)

func interact_goblin(peer_id: int, is_knight: bool, mushroom_count: int, required_cost: int, free_bribe: bool, gnome_positions: Dictionary, hold_delta: float = GOBLIN_INTIMIDATE_DURATION) -> Dictionary:
	var goblin_pos: Vector3 = MAP_LAYOUT.SIDE_NPCS["goblin"]["pos"]
	if not is_knight:
		if mushroom_count < required_cost:
			return {
				"ok": false,
				"consumed": 0,
				"gadget": &"",
				"reason": "not_enough_mushrooms",
			}
		var chosen_gadget: StringName = GOBLIN_GADGETS[randi() % GOBLIN_GADGETS.size()]
		gadget_granted.emit(peer_id, chosen_gadget)
		var item_label := "Розовый Сачок!" if chosen_gadget == &"net" else "Свисток-Приманку!"
		npc_announcement.emit("Гоблин-Барыга выдал %s" % item_label, Color("ff80c8"), goblin_pos)
		return {
			"ok": true,
			"consumed": required_cost,
			"gadget": chosen_gadget,
		}

	if goblin_snitch_cd > 0.0:
		return {
			"ok": false,
			"reason": "cooldown",
			"cooldown": goblin_snitch_cd,
		}

	if not free_bribe:
		var accumulated := float(_goblin_intimidate_progress.get(peer_id, 0.0)) + maxf(hold_delta, 0.0)
		if accumulated < GOBLIN_INTIMIDATE_DURATION:
			_goblin_intimidate_progress[peer_id] = accumulated
			return {
				"ok": false,
				"intimidating": true,
				"progress": accumulated / GOBLIN_INTIMIDATE_DURATION,
				"reason": "intimidating",
			}
		_goblin_intimidate_progress.erase(peer_id)

	var nearest_gnome_id := -1
	var nearest_gnome_pos := Vector3.ZERO
	var nearest_distance := INF
	for raw_gnome_id in gnome_positions.keys():
		var candidate_pos := _extract_position(gnome_positions[raw_gnome_id])
		var distance := goblin_pos.distance_to(candidate_pos)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_gnome_id = int(raw_gnome_id)
			nearest_gnome_pos = candidate_pos

	if nearest_gnome_id == -1:
		return {
			"ok": false,
			"reason": "no_targets",
		}

	goblin_snitch_cd = GOBLIN_SNITCH_COOLDOWN
	_goblin_point_timer = GOBLIN_POINT_DURATION
	var to_target := nearest_gnome_pos - goblin_pos
	_goblin_point_yaw = atan2(to_target.x, to_target.z)
	_goblin_label.text = "ОН ТАМ, ШЕФ!"
	reveal_requested.emit("knight", nearest_gnome_id, GOBLIN_SNITCH_DURATION, Color("ffbe4f"), "ОН ТАМ, ШЕФ!")
	npc_announcement.emit("Гоблин-Барыга: ОН ТАМ, ШЕФ!", Color("ffbe4f"), goblin_pos)
	return {
		"ok": true,
		"target_peer_id": nearest_gnome_id,
		"target_pos": nearest_gnome_pos,
		"duration": GOBLIN_SNITCH_DURATION,
		"cooldown": GOBLIN_SNITCH_COOLDOWN,
		"shout": "ОН ТАМ, ШЕФ!",
	}

func trigger_wizard_event() -> void:
	wizard_ghost_active = true
	wizard_ghost_claimed = false
	wizard_ghost_spawned_this_match = true
	wizard_ghost_timer = WIZARD_ACTIVE_DURATION
	wizard_ghost_claimer_side = ""
	_wizard_root.visible = true
	var wizard_pos: Vector3 = MAP_LAYOUT.SIDE_NPCS["wizard_ghost"]["pos"]
	npc_announcement.emit("Явился Призрак Отравленного Короля Магов!", Color("57dcf2"), wizard_pos)

func claim_wizard_ghost(peer_id: int, is_knight: bool) -> bool:
	if not wizard_ghost_active or wizard_ghost_claimed or peer_id < 0:
		return false
	wizard_ghost_claimed = true
	wizard_ghost_active = false
	wizard_ghost_timer = 0.0
	_wizard_root.visible = false
	var wizard_pos: Vector3 = MAP_LAYOUT.SIDE_NPCS["wizard_ghost"]["pos"]
	if is_knight:
		wizard_ghost_claimer_side = "knights"
		global_buff_applied.emit("knights", WIZARD_KNIGHT_BUFF_DURATION)
		npc_announcement.emit("Рыцарь забрал силу Короля Магов! Все гномы раскрыты на 5с!", Color("f4665c"), wizard_pos)
	else:
		wizard_ghost_claimer_side = "gnomes"
		global_buff_applied.emit("gnomes", WIZARD_GNOME_BUFF_DURATION)
		npc_announcement.emit("Гномы получили благословение Короля Магов! +40% к Камням на 12с!", Color("57dcf2"), wizard_pos)
	return true

func find_nearest_npc_interaction(world_pos: Vector3, is_knight: bool, radius: float = 2.8) -> Dictionary:
	var best_result: Dictionary = {}
	var best_distance := radius

	var mouse_data: Dictionary = MAP_LAYOUT.SIDE_NPCS["mouse_king"]
	if not is_knight:
		if not mouse_king_freed:
			var mouse_pos: Vector3 = mouse_data["pos"]
			var mouse_dist := world_pos.distance_to(mouse_pos)
			if mouse_dist <= best_distance:
				best_distance = mouse_dist
				best_result = {
					"id": "mouse_king",
					"name": mouse_data["name"],
					"pos": mouse_pos,
					"distance": mouse_dist,
					"prompt": "Освободить Мышиного Короля (E)",
					"ready": true,
					"cooldown": 0.0,
					"progress": mouse_king_progress,
				}
		else:
			var tunnel_a: Vector3 = mouse_data["tunnel_a"]
			var tunnel_b: Vector3 = mouse_data["tunnel_b"]
			var dist_a := world_pos.distance_to(tunnel_a)
			if dist_a <= best_distance:
				best_distance = dist_a
				best_result = {
					"id": "mouse_tunnel_a",
					"name": "Мышиный Ход",
					"pos": tunnel_a,
					"destination": tunnel_b,
					"distance": dist_a,
					"prompt": "Шмыгнуть в Мышиный Ход (E)",
					"ready": true,
					"cooldown": 0.0,
				}
			var dist_b := world_pos.distance_to(tunnel_b)
			if dist_b <= best_distance:
				best_distance = dist_b
				best_result = {
					"id": "mouse_tunnel_b",
					"name": "Мышиный Ход",
					"pos": tunnel_b,
					"destination": tunnel_a,
					"distance": dist_b,
					"prompt": "Шмыгнуть в Мышиный Ход (E)",
					"ready": true,
					"cooldown": 0.0,
				}

		var witch_data: Dictionary = MAP_LAYOUT.SIDE_NPCS["witch"]
		var witch_pos: Vector3 = witch_data["pos"]
		var witch_dist := world_pos.distance_to(witch_pos)
		if witch_dist <= best_distance:
			best_distance = witch_dist
			best_result = {
				"id": "witch",
				"name": witch_data["name"],
				"pos": witch_pos,
				"distance": witch_dist,
				"prompt": "Сварить зелье у Ведьмы (E)",
				"ready": true,
				"cooldown": 0.0,
			}

		for mushroom_index in range(MAP_LAYOUT.MUSHROOM_SPAWNS.size()):
			if _mushroom_respawn_timers[mushroom_index] > 0.0:
				continue
			var mushroom_pos: Vector3 = MAP_LAYOUT.MUSHROOM_SPAWNS[mushroom_index]
			var mushroom_dist := world_pos.distance_to(mushroom_pos)
			if mushroom_dist <= best_distance:
				best_distance = mushroom_dist
				best_result = {
					"id": "mushroom",
					"mushroom_index": mushroom_index,
					"name": "Лесной Гриб",
					"pos": mushroom_pos,
					"distance": mushroom_dist,
					"prompt": "Сорвать Лесной Гриб (E)",
					"ready": true,
					"cooldown": 0.0,
				}

	var goblin_data: Dictionary = MAP_LAYOUT.SIDE_NPCS["goblin"]
	var goblin_pos: Vector3 = goblin_data["pos"]
	var goblin_dist := world_pos.distance_to(goblin_pos)
	if goblin_dist <= best_distance:
		best_distance = goblin_dist
		var goblin_ready := true if not is_knight else goblin_snitch_cd <= 0.0
		var goblin_prompt := "Торговать с Гоблином (E)"
		if is_knight:
			goblin_prompt = "Допросить Гоблина (E)" if goblin_ready else "Гоблин молчит (%dс)" % int(ceilf(goblin_snitch_cd))
		best_result = {
			"id": "goblin",
			"name": goblin_data["name"],
			"pos": goblin_pos,
			"distance": goblin_dist,
			"prompt": goblin_prompt,
			"ready": goblin_ready,
			"cooldown": 0.0 if not is_knight else goblin_snitch_cd,
		}

	if wizard_ghost_active and not wizard_ghost_claimed:
		var wizard_data: Dictionary = MAP_LAYOUT.SIDE_NPCS["wizard_ghost"]
		var wizard_pos: Vector3 = wizard_data["pos"]
		var wizard_dist := world_pos.distance_to(wizard_pos)
		if wizard_dist <= best_distance:
			best_distance = wizard_dist
			best_result = {
				"id": "wizard_ghost",
				"name": wizard_data["name"],
				"pos": wizard_pos,
				"distance": wizard_dist,
				"prompt": "Забрать дар Короля Магов (E)",
				"ready": true,
				"cooldown": 0.0,
			}

	return best_result

func get_npc_aura_positions() -> Array[Dictionary]:
	var entries: Array[Dictionary] = [
		{"id": "mouse_king", "name": MAP_LAYOUT.SIDE_NPCS["mouse_king"]["name"], "pos": MAP_LAYOUT.SIDE_NPCS["mouse_king"]["pos"], "color": Color("f3c465")},
		{"id": "witch", "name": MAP_LAYOUT.SIDE_NPCS["witch"]["name"], "pos": MAP_LAYOUT.SIDE_NPCS["witch"]["pos"], "color": Color("be86ff")},
		{"id": "owl", "name": MAP_LAYOUT.SIDE_NPCS["owl"]["name"], "pos": MAP_LAYOUT.SIDE_NPCS["owl"]["pos"], "color": Color("ff7a70")},
		{"id": "goblin", "name": MAP_LAYOUT.SIDE_NPCS["goblin"]["name"], "pos": MAP_LAYOUT.SIDE_NPCS["goblin"]["pos"], "color": Color("65e078")},
	]
	if wizard_ghost_active and not wizard_ghost_claimed:
		entries.append({
			"id": "wizard_ghost",
			"name": MAP_LAYOUT.SIDE_NPCS["wizard_ghost"]["name"],
			"pos": MAP_LAYOUT.SIDE_NPCS["wizard_ghost"]["pos"],
			"color": Color("57dcf2"),
		})
	return entries

func _step_world_timers(delta: float) -> void:
	if _cellar_warning_cooldown > 0.0:
		_cellar_warning_cooldown = maxf(0.0, _cellar_warning_cooldown - delta)

	for peer_key in _tunnel_cooldowns.keys():
		var next_cd := float(_tunnel_cooldowns[peer_key]) - delta
		if next_cd <= 0.0:
			_tunnel_cooldowns.erase(peer_key)
		else:
			_tunnel_cooldowns[peer_key] = next_cd

	for mushroom_index in range(_mushroom_respawn_timers.size()):
		if _mushroom_respawn_timers[mushroom_index] > 0.0:
			var next_respawn := maxf(0.0, _mushroom_respawn_timers[mushroom_index] - delta)
			_mushroom_respawn_timers[mushroom_index] = next_respawn
			if next_respawn <= 0.0:
				_mushroom_nodes[mushroom_index].visible = true

	if witch_mist_timer > 0.0:
		witch_mist_timer = maxf(0.0, witch_mist_timer - delta)
		if witch_mist_timer <= 0.0:
			_witch_mist_mesh.visible = false

	if _owl_hoot_pulse_timer > 0.0:
		_owl_hoot_pulse_timer = maxf(0.0, _owl_hoot_pulse_timer - delta)

	if goblin_snitch_cd > 0.0:
		goblin_snitch_cd = maxf(0.0, goblin_snitch_cd - delta)

	if _goblin_point_timer > 0.0:
		_goblin_point_timer = maxf(0.0, _goblin_point_timer - delta)
		if _goblin_point_timer <= 0.0:
			_goblin_label.text = MAP_LAYOUT.SIDE_NPCS["goblin"]["name"]

	if is_inside_tree() and not is_multiplayer_authority():
		return
	if wizard_ghost_active:
		wizard_ghost_timer = maxf(0.0, wizard_ghost_timer - delta)
		if wizard_ghost_timer <= 0.0:
			wizard_ghost_active = false
			_wizard_root.visible = false
			var wizard_pos: Vector3 = MAP_LAYOUT.SIDE_NPCS["wizard_ghost"]["pos"]
			npc_announcement.emit("Призрак Короля Магов растворился в ночи...", Color("7aa8b8"), wizard_pos)

	if _is_match_clock_active():
		match_time += delta
		if not wizard_ghost_spawned_this_match and match_time >= WIZARD_SPAWN_TIME:
			trigger_wizard_event()

func _is_match_clock_active() -> bool:
	if match_clock_running:
		return true
	if not is_inside_tree():
		return false
	var game_state_node := get_node_or_null("/root/GameState")
	if game_state_node == null:
		return false
	return int(game_state_node.get("game_state")) == 2 and int(game_state_node.get("match_phase")) != 3

func _build_mouse_king() -> void:
	var mouse_data: Dictionary = MAP_LAYOUT.SIDE_NPCS["mouse_king"]
	_mouse_root = Node3D.new()
	_mouse_root.name = "MouseKing"
	_mouse_root.position = mouse_data["pos"]
	add_child(_mouse_root)

	var iron_mat := _make_material(Color("3b4048"), 0.55, 0.75)
	var brass_mat := _make_material(Color("e6b83c"), 0.25, 0.9, Color("d49a1a"), 0.45)
	var fur_mat := _make_material(Color("7d5538"), 0.85, 0.05)
	var pink_mat := _make_material(Color("e897a6"), 0.7, 0.0)
	var eye_mat := _make_material(Color("141418"), 0.15, 0.1)
	var cape_mat := _make_material(Color("b81d2b"), 0.65, 0.05)

	var cage_base := _make_cylinder(0.62, 0.62, 0.08, iron_mat)
	cage_base.position = Vector3(0.0, 0.04, 0.0)
	_mouse_root.add_child(cage_base)

	var cage_top := _make_cylinder(0.62, 0.62, 0.08, iron_mat)
	cage_top.position = Vector3(0.0, 1.12, 0.0)
	_mouse_root.add_child(cage_top)

	var cage_ring := _make_torus(0.09, 0.15, iron_mat)
	cage_ring.position = Vector3(0.0, 1.24, 0.0)
	cage_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_mouse_root.add_child(cage_ring)

	for bar_index in range(8):
		if bar_index == 0:
			continue
		var bar_angle := (TAU / 8.0) * float(bar_index)
		var cage_bar := _make_cylinder(0.028, 0.028, 1.04, iron_mat)
		cage_bar.position = Vector3(sin(bar_angle) * 0.54, 0.58, cos(bar_angle) * 0.54)
		_mouse_root.add_child(cage_bar)

	_mouse_cage_door = Node3D.new()
	_mouse_cage_door.position = Vector3(-0.22, 0.08, 0.52)
	_mouse_root.add_child(_mouse_cage_door)

	var door_bar_left := _make_cylinder(0.028, 0.028, 1.04, iron_mat)
	door_bar_left.position = Vector3(0.08, 0.5, 0.0)
	_mouse_cage_door.add_child(door_bar_left)

	var door_bar_right := _make_cylinder(0.028, 0.028, 1.04, iron_mat)
	door_bar_right.position = Vector3(0.32, 0.5, 0.0)
	_mouse_cage_door.add_child(door_bar_right)

	var door_lock := _make_box(Vector3(0.14, 0.18, 0.08), brass_mat)
	door_lock.position = Vector3(0.22, 0.45, 0.05)
	_mouse_cage_door.add_child(door_lock)

	_mouse_body_pivot = Node3D.new()
	_mouse_body_pivot.position = Vector3(0.0, 0.08, 0.0)
	_mouse_root.add_child(_mouse_body_pivot)
	if not _mount_npc_glb(_mouse_body_pivot, "res://assets/npcs/npc_mouse_king.glb", [["Ear_L"], ["Ear_R"], ["Cape_1", "Cape_2"], ["Tail_1", "Tail_2"]], 180.0):
		var torso := _make_sphere(0.22, fur_mat)
		torso.scale = Vector3(0.95, 1.12, 1.25)
		torso.position = Vector3(0.0, 0.24, -0.02)
		_mouse_body_pivot.add_child(torso)
		var head := _make_sphere(0.16, fur_mat)
		head.scale = Vector3(0.95, 0.9, 1.22)
		head.position = Vector3(0.0, 0.43, 0.14)
		_mouse_body_pivot.add_child(head)
		var nose := _make_sphere(0.032, pink_mat)
		nose.position = Vector3(0.0, 0.41, 0.39)
		_mouse_body_pivot.add_child(nose)
		var crown_band := _make_cylinder(0.095, 0.082, 0.09, brass_mat)
		crown_band.position = Vector3(0.0, 0.58, 0.14)
		_mouse_body_pivot.add_child(crown_band)

	_mouse_label = _make_label(mouse_data["name"], Color("f3c465"), Vector3(0.0, 1.62, 0.0))
	_mouse_root.add_child(_mouse_label)

	var tunnel_a_pair := _build_mouse_tunnel(mouse_data["tunnel_a"], "MouseTunnelA")
	_tunnel_a_glow = tunnel_a_pair["glow"]
	_tunnel_a_label = tunnel_a_pair["label"]

	var tunnel_b_pos: Vector3 = mouse_data["tunnel_b"] + Vector3(-0.75, 0.0, 0.45)
	var tunnel_b_pair := _build_mouse_tunnel(tunnel_b_pos, "MouseTunnelB")
	_tunnel_b_glow = tunnel_b_pair["glow"]
	_tunnel_b_label = tunnel_b_pair["label"]

func _build_mouse_tunnel(tunnel_pos: Vector3, node_name: String) -> Dictionary:
	var tunnel_root := Node3D.new()
	tunnel_root.name = node_name
	tunnel_root.position = tunnel_pos
	add_child(tunnel_root)

	var stone_mat := _make_material(Color("5d554d"), 0.9, 0.05)
	var arch_ring := _make_torus(0.42, 0.58, stone_mat)
	arch_ring.position = Vector3(0.0, 0.48, 0.0)
	arch_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	tunnel_root.add_child(arch_ring)

	var portal_mat := _make_material(Color("4a3d2d"), 0.35, 0.1, Color("f3b848"), 0.25, true, 0.72)
	var portal_glow := _make_cylinder(0.42, 0.42, 0.12, portal_mat)
	portal_glow.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	portal_glow.position = Vector3(0.0, 0.48, 0.0)
	tunnel_root.add_child(portal_glow)

	var tunnel_label := _make_label("Мышиный Ход (Закрыт)", Color("b39a6e"), Vector3(0.0, 1.32, 0.0))
	tunnel_root.add_child(tunnel_label)
	return {"glow": portal_glow, "label": tunnel_label}

func _update_mouse_king_visuals() -> void:
	var mouse_name: String = MAP_LAYOUT.SIDE_NPCS["mouse_king"]["name"]
	if mouse_king_freed:
		_mouse_cage_door.rotation_degrees = Vector3(0.0, -118.0, 0.0)
		_mouse_body_pivot.position = Vector3(0.0, 0.08, 0.72)
		_mouse_label.text = "%s (Свободен)" % mouse_name
		_set_tunnel_glow(_tunnel_a_glow, _tunnel_a_label, true)
		_set_tunnel_glow(_tunnel_b_glow, _tunnel_b_label, true)
	else:
		_mouse_cage_door.rotation_degrees = Vector3.ZERO
		_mouse_body_pivot.position = Vector3(0.0, 0.08, 0.0)
		if mouse_king_progress > 0.01:
			_mouse_label.text = "%s (%d%%)" % [mouse_name, int(roundf(mouse_king_progress * 100.0))]
		else:
			_mouse_label.text = mouse_name
		_set_tunnel_glow(_tunnel_a_glow, _tunnel_a_label, false)
		_set_tunnel_glow(_tunnel_b_glow, _tunnel_b_label, false)

func _set_tunnel_glow(glow_mesh: MeshInstance3D, tunnel_label: Label3D, is_open: bool) -> void:
	var portal_mat := glow_mesh.material_override as StandardMaterial3D
	if is_open:
		portal_mat.albedo_color = Color(0.98, 0.82, 0.35, 0.88)
		portal_mat.emission = Color("ffca4b")
		portal_mat.emission_energy_multiplier = 2.6
		tunnel_label.text = "Мышиный Ход"
		tunnel_label.modulate = Color("f3c465")
	else:
		portal_mat.albedo_color = Color(0.28, 0.24, 0.2, 0.65)
		portal_mat.emission = Color("6b573b")
		portal_mat.emission_energy_multiplier = 0.2
		tunnel_label.text = "Мышиный Ход (Закрыт)"
		tunnel_label.modulate = Color("998a73")

func _build_witch_and_mushrooms() -> void:
	var witch_data: Dictionary = MAP_LAYOUT.SIDE_NPCS["witch"]
	_witch_root = Node3D.new()
	_witch_root.name = "ForestWitch"
	_witch_root.position = witch_data["pos"]
	add_child(_witch_root)

	var cloak_mat := _make_material(Color("4b246e"), 0.82, 0.05)
	var trim_mat := _make_material(Color("7d3cb5"), 0.72, 0.1)
	var shadow_face_mat := _make_material(Color("160d20"), 0.95, 0.0)
	var eye_mat := _make_material(Color("52ff9b"), 0.2, 0.0, Color("3be882"), 3.2)
	var wood_mat := _make_material(Color("5c3b22"), 0.88, 0.0)
	var iron_mat := _make_material(Color("25272d"), 0.5, 0.72)
	var brew_mat := _make_material(Color("32f086"), 0.25, 0.1, Color("29e078"), 2.8)

	_witch_figure_pivot = Node3D.new()
	_witch_root.add_child(_witch_figure_pivot)
	if not _mount_cc0_npc(_witch_figure_pivot, "res://assets/npcs/witch_stylized.glb", 0.94, 0.0, ["Icosphere"], null):
		var robe := _make_cylinder(0.22, 0.56, 1.42, cloak_mat)
		robe.position = Vector3(0.0, 0.71, 0.0)
		_witch_figure_pivot.add_child(robe)
		var face := _make_sphere(0.18, shadow_face_mat)
		face.position = Vector3(0.0, 1.54, 0.06)
		_witch_figure_pivot.add_child(face)
		var hat_brim := _make_cylinder(0.46, 0.46, 0.05, trim_mat)
		hat_brim.position = Vector3(0.0, 1.72, 0.0)
		_witch_figure_pivot.add_child(hat_brim)

	var cauldron_root := Node3D.new()
	cauldron_root.position = Vector3(0.0, 0.0, 1.08)
	_witch_root.add_child(cauldron_root)

	if ResourceLoader.exists("res://assets/quaternius/props/Cauldron.gltf"):
		var cauldron_scene: PackedScene = load("res://assets/quaternius/props/Cauldron.gltf")
		if cauldron_scene != null:
			var cauldron_prop := cauldron_scene.instantiate() as Node3D
			cauldron_prop.scale = Vector3.ONE * 1.15
			cauldron_root.add_child(cauldron_prop)
	else:
		var cauldron_body := _make_sphere(0.52, iron_mat)
		cauldron_body.scale = Vector3(1.0, 0.85, 1.0)
		cauldron_body.position = Vector3(0.0, 0.44, 0.0)
		cauldron_root.add_child(cauldron_body)

	var brew_surface := _make_cylinder(0.40, 0.40, 0.06, brew_mat)
	brew_surface.position = Vector3(0.0, 0.78, 0.0)
	brew_surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cauldron_root.add_child(brew_surface)

	cauldron_root.add_child(_make_omni_light(Color("4de094"), 2.4, 6.5, Vector3(0.0, 1.05, 0.0)))

	_witch_ladle_pivot = Node3D.new()
	_witch_ladle_pivot.position = Vector3(0.0, 0.86, 0.0)
	cauldron_root.add_child(_witch_ladle_pivot)

	var ladle_stick := _make_cylinder(0.032, 0.032, 1.18, wood_mat)
	ladle_stick.position = Vector3(0.14, 0.32, 0.0)
	ladle_stick.rotation_degrees = Vector3(0.0, 0.0, -18.0)
	_witch_ladle_pivot.add_child(ladle_stick)

	_witch_bubbles.clear()
	for bubble_index in range(4):
		var bubble := _make_sphere(0.065 + 0.015 * float(bubble_index % 2), brew_mat)
		var bubble_angle := (TAU / 4.0) * float(bubble_index)
		bubble.position = Vector3(sin(bubble_angle) * 0.2, 0.85, cos(bubble_angle) * 0.2)
		cauldron_root.add_child(bubble)
		_witch_bubbles.append(bubble)

	var mist_radius := float(witch_data["mist_radius"])
	var mist_height := float(witch_data["mist_height"])
	_witch_mist_material = _make_material(Color(0.32, 0.92, 0.65, 0.32), 0.95, 0.0, Color("3be890"), 0.55, true, 0.32)
	_witch_mist_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_witch_mist_mesh = _make_cylinder(mist_radius, mist_radius, mist_height, _witch_mist_material)
	_witch_mist_mesh.position = Vector3(0.0, mist_height * 0.5, 0.0)
	_witch_mist_mesh.visible = false
	_witch_root.add_child(_witch_mist_mesh)

	_witch_label = _make_label(witch_data["name"], Color("be86ff"), Vector3(0.0, 2.52, 0.0))
	_witch_root.add_child(_witch_label)

	_build_mushrooms()

func _build_mushrooms() -> void:
	_mushroom_nodes.clear()
	_mushroom_respawn_timers.resize(MAP_LAYOUT.MUSHROOM_SPAWNS.size())
	var stem_mat := _make_material(Color("e8dfd1"), 0.85, 0.0)
	var cap_mat := _make_material(Color("35d999"), 0.4, 0.05, Color("4de094"), 1.8)
	var spot_mat := _make_material(Color("c9fff0"), 0.2, 0.0, Color("a8ffea"), 2.4)

	var shroom_scene: PackedScene = load("res://assets/quaternius/nature/Mushroom_Common.gltf") if ResourceLoader.exists("res://assets/quaternius/nature/Mushroom_Common.gltf") else null
	for spawn_index in range(MAP_LAYOUT.MUSHROOM_SPAWNS.size()):
		_mushroom_respawn_timers[spawn_index] = 0.0
		var mushroom_root := Node3D.new()
		mushroom_root.name = "ForestMushroom_%d" % spawn_index
		mushroom_root.position = MAP_LAYOUT.MUSHROOM_SPAWNS[spawn_index]
		add_child(mushroom_root)

		if shroom_scene != null:
			var shroom_prop := shroom_scene.instantiate() as Node3D
			shroom_prop.scale = Vector3.ONE * 1.15
			shroom_prop.rotation_degrees = Vector3(0.0, float(spawn_index) * 57.0, 0.0)
			mushroom_root.add_child(shroom_prop)
			var glow_cap := _make_sphere(0.11, spot_mat)
			glow_cap.position = Vector3(0.0, 0.34, 0.0)
			glow_cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mushroom_root.add_child(glow_cap)
		else:
			var stem := _make_cylinder(0.065, 0.095, 0.32, stem_mat)
			stem.position = Vector3(0.0, 0.16, 0.0)
			mushroom_root.add_child(stem)
			var cap := _make_cylinder(0.02, 0.28, 0.22, cap_mat)
			cap.position = Vector3(0.0, 0.39, 0.0)
			mushroom_root.add_child(cap)

		_mushroom_nodes.append(mushroom_root)

func _build_owl() -> void:
	var owl_data: Dictionary = MAP_LAYOUT.SIDE_NPCS["owl"]
	_owl_root = Node3D.new()
	_owl_root.name = "GuardianOwl"
	_owl_root.position = owl_data["pos"]
	add_child(_owl_root)

	var perch_mat := _make_material(Color("4f3624"), 0.88, 0.0)
	var feather_mat := _make_material(Color("69513c"), 0.85, 0.0)
	var belly_mat := _make_material(Color("d9c7aa"), 0.9, 0.0)
	var wing_mat := _make_material(Color("4f3b2a"), 0.82, 0.0)
	var beak_mat := _make_material(Color("e6a92e"), 0.35, 0.2)
	_owl_eye_material = _make_material(Color("ffd24a"), 0.15, 0.0, Color("ffbe2e"), 2.6)

	var perch := _make_cylinder(0.11, 0.11, 1.5, perch_mat)
	perch.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	perch.position = Vector3(0.0, 0.08, 0.0)
	_owl_root.add_child(perch)

	_owl_body_pivot = Node3D.new()
	_owl_body_pivot.position = Vector3(0.0, 0.15, 0.0)
	_owl_root.add_child(_owl_body_pivot)
	_owl_head_pivot = Node3D.new()
	_owl_head_pivot.position = Vector3(0.0, 1.18, 0.02)
	_owl_body_pivot.add_child(_owl_head_pivot)
	if not _mount_npc_glb(_owl_body_pivot, "res://assets/npcs/npc_sentinel_owl.glb", [["Tuft_L"], ["Tuft_R"], ["Wing_L"], ["Wing_R"], ["Tail_1"]], 180.0):
		var torso := _make_sphere(0.46, feather_mat)
		torso.scale = Vector3(0.95, 1.32, 0.9)
		torso.position = Vector3(0.0, 0.56, 0.0)
		_owl_body_pivot.add_child(torso)
		var head := _make_sphere(0.36, feather_mat)
		head.scale = Vector3(1.08, 0.94, 0.96)
		_owl_head_pivot.add_child(head)
		for horn_side in [-1.0, 1.0]:
			var eye := _make_sphere(0.095, _owl_eye_material)
			eye.position = Vector3(horn_side * 0.145, 0.04, 0.3)
			_owl_head_pivot.add_child(eye)

	_owl_hoot_ring_material = _make_material(Color(1.0, 0.55, 0.42, 0.75), 0.2, 0.0, Color("ff7a70"), 2.4, true, 0.75)
	_owl_hoot_ring = _make_torus(0.65, 0.78, _owl_hoot_ring_material)
	_owl_hoot_ring.position = Vector3(0.0, 1.25, 0.0)
	_owl_hoot_ring.visible = false
	_owl_root.add_child(_owl_hoot_ring)

	_owl_hoot_player = AudioStreamPlayer3D.new()
	_owl_hoot_player.stream = _create_owl_hoot_stream()
	_owl_hoot_player.max_distance = 52.0
	_owl_hoot_player.unit_size = 12.0
	_owl_hoot_player.volume_db = -3.0
	_owl_root.add_child(_owl_hoot_player)

	_owl_label = _make_label(owl_data["name"], Color("ff7a70"), Vector3(0.0, 2.05, 0.0))
	_owl_root.add_child(_owl_label)

func _build_goblin() -> void:
	var goblin_data: Dictionary = MAP_LAYOUT.SIDE_NPCS["goblin"]
	_goblin_root = Node3D.new()
	_goblin_root.name = "GoblinDealer"
	_goblin_root.position = goblin_data["pos"]
	add_child(_goblin_root)

	var skin_mat := _make_material(Color("4e9e45"), 0.72, 0.0)
	var vest_mat := _make_material(Color("614027"), 0.88, 0.05)
	var pack_mat := _make_material(Color("7d4e2a"), 0.85, 0.05)
	var eye_mat := _make_material(Color("ffdf4d"), 0.18, 0.0, Color("ffd230"), 2.2)
	var brass_mat := _make_material(Color("d9a938"), 0.3, 0.85)
	var lantern_glow_mat := _make_material(Color("ffcf66"), 0.15, 0.0, Color("ffba38"), 3.4)
	var wood_mat := _make_material(Color("6e4729"), 0.85, 0.0)
	var pink_hoop_mat := _make_material(Color("ff5eb8"), 0.35, 0.1, Color("ff5eb8"), 0.85)
	var pink_net_mat := _make_material(Color(1.0, 0.55, 0.82, 0.52), 0.7, 0.0, Color("ff75c4"), 0.45, true, 0.52)
	pink_net_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	_goblin_body_pivot = Node3D.new()
	_goblin_root.add_child(_goblin_body_pivot)
	_goblin_point_arm = Node3D.new()
	_goblin_point_arm.position = Vector3(0.32, 0.82, 0.05)
	_goblin_body_pivot.add_child(_goblin_point_arm)
	if not _mount_cc0_npc(_goblin_body_pivot, "res://assets/npcs/goblin_stylized.glb", 0.78, 0.0, ["Icosphere"], null):
		var torso := _make_cylinder(0.24, 0.3, 0.72, vest_mat)
		torso.position = Vector3(0.0, 0.52, 0.0)
		_goblin_body_pivot.add_child(torso)
		var head := _make_sphere(0.24, skin_mat)
		head.scale = Vector3(1.05, 0.92, 1.0)
		head.position = Vector3(0.0, 1.05, 0.06)
		_goblin_body_pivot.add_child(head)
		var arm_mesh := _make_cylinder(0.055, 0.06, 0.44, skin_mat)
		arm_mesh.position = Vector3(0.0, -0.18, 0.12)
		arm_mesh.rotation_degrees = Vector3(32.0, 0.0, 0.0)
		_goblin_point_arm.add_child(arm_mesh)

	_goblin_lantern_pivot = Node3D.new()
	_goblin_lantern_pivot.position = Vector3(0.42, 0.72, 0.36)
	_goblin_body_pivot.add_child(_goblin_lantern_pivot)

	var lantern_cap := _make_cylinder(0.02, 0.14, 0.12, brass_mat)
	lantern_cap.position = Vector3(0.0, 0.14, 0.0)
	lantern_cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_goblin_lantern_pivot.add_child(lantern_cap)

	var lantern_glass := _make_cylinder(0.095, 0.095, 0.22, lantern_glow_mat)
	lantern_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_goblin_lantern_pivot.add_child(lantern_glass)

	_goblin_lantern_pivot.add_child(_make_omni_light(Color("ffcb66"), 2.1, 7.0, Vector3.ZERO))

	_goblin_label = _make_label(goblin_data["name"], Color("65e078"), Vector3(0.0, 1.92, 0.0))
	_goblin_root.add_child(_goblin_label)

func _build_wizard_ghost() -> void:
	var wizard_data: Dictionary = MAP_LAYOUT.SIDE_NPCS["wizard_ghost"]
	_wizard_root = Node3D.new()
	_wizard_root.name = "WizardKingGhost"
	_wizard_root.position = wizard_data["pos"]
	_wizard_root.visible = false
	add_child(_wizard_root)

	var ghost_mat := _make_material(Color(0.34, 0.92, 1.0, 0.56), 0.2, 0.05, Color("4be6ff"), 2.1, true, 0.56)
	ghost_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var hat_mat := _make_material(Color(0.24, 0.78, 0.96, 0.68), 0.25, 0.05, Color("38cfff"), 1.9, true, 0.68)
	var crown_mat := _make_material(Color(1.0, 0.84, 0.36, 0.9), 0.2, 0.85, Color("ffd454"), 2.4, true, 0.9)
	var poison_mat := _make_material(Color(0.32, 1.0, 0.42, 0.82), 0.2, 0.0, Color("38ff59"), 3.1, true, 0.82)
	var beam_mat := _make_material(Color(0.32, 0.9, 1.0, 0.22), 0.1, 0.0, Color("57dcf2"), 2.8, true, 0.22)
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	_wizard_beam_mesh = _make_cylinder(1.15, 1.45, 36.0, beam_mat)
	_wizard_beam_mesh.position = Vector3(0.0, 18.0, 0.0)
	_wizard_root.add_child(_wizard_beam_mesh)

	_wizard_rune_ring = _make_torus(1.35, 1.62, crown_mat)
	_wizard_rune_ring.position = Vector3(0.0, 0.08, 0.0)
	_wizard_root.add_child(_wizard_rune_ring)

	_wizard_root.add_child(_make_omni_light(Color("57dcf2"), 4.2, 14.0, Vector3(0.0, 1.8, 0.0)))

	_wizard_body_pivot = Node3D.new()
	_wizard_body_pivot.position = Vector3(0.0, 0.55, 0.0)
	_wizard_root.add_child(_wizard_body_pivot)
	if not _mount_cc0_npc(_wizard_body_pivot, "res://assets/npcs/wizard_ghost_stylized.glb", 1.02, 0.0, ["Icosphere"], ghost_mat):
		var robe := _make_cylinder(0.24, 0.62, 1.62, ghost_mat)
		robe.position = Vector3(0.0, 0.82, 0.0)
		_wizard_body_pivot.add_child(robe)
		var head := _make_sphere(0.24, ghost_mat)
		head.position = Vector3(0.0, 1.82, 0.0)
		_wizard_body_pivot.add_child(head)
		var crown_ring := _make_torus(0.28, 0.36, crown_mat)
		crown_ring.position = Vector3(0.0, 2.09, 0.0)
		_wizard_body_pivot.add_child(crown_ring)

	var goblet_root := Node3D.new()
	goblet_root.position = Vector3(0.48, 1.32, 0.36)
	_wizard_body_pivot.add_child(goblet_root)

	var goblet_stem := _make_cylinder(0.032, 0.09, 0.22, crown_mat)
	goblet_root.add_child(goblet_stem)

	var goblet_cup := _make_cylinder(0.14, 0.07, 0.2, crown_mat)
	goblet_cup.position = Vector3(0.0, 0.19, 0.0)
	goblet_root.add_child(goblet_cup)

	var goblet_poison := _make_cylinder(0.12, 0.12, 0.05, poison_mat)
	goblet_poison.position = Vector3(0.0, 0.29, 0.0)
	goblet_root.add_child(goblet_poison)

	_wizard_smoke_puffs.clear()
	for puff_index in range(4):
		var smoke_puff := _make_sphere(0.075, poison_mat)
		smoke_puff.position = Vector3(0.0, 0.42 + float(puff_index) * 0.18, 0.0)
		goblet_root.add_child(smoke_puff)
		_wizard_smoke_puffs.append(smoke_puff)

	_wizard_label = _make_label(wizard_data["name"], Color("57dcf2"), Vector3(0.0, 3.85, 0.0))
	_wizard_root.add_child(_wizard_label)

func _animate_mouse_king() -> void:
	var hop_speed := 6.2 if mouse_king_freed else 2.8
	var hop_amp := 0.12 if mouse_king_freed else 0.03
	var base_z := 0.72 if mouse_king_freed else 0.0
	_mouse_body_pivot.position.y = 0.08 + absf(sin(_anim_time * hop_speed)) * hop_amp
	_mouse_body_pivot.position.z = base_z
	_mouse_body_pivot.rotation.y = sin(_anim_time * 1.9) * 0.35

func _animate_witch_and_mushrooms(delta: float) -> void:
	_witch_figure_pivot.position.y = sin(_anim_time * 2.1) * 0.04
	_witch_ladle_pivot.rotation.y += delta * 2.6
	for bubble_index in range(_witch_bubbles.size()):
		var bubble := _witch_bubbles[bubble_index]
		var cycle := fmod(_anim_time * 1.45 + float(bubble_index) * 0.27, 1.0)
		bubble.position.y = 0.78 + cycle * 0.42
		var bubble_scale := 1.0 - absf(cycle - 0.5) * 1.2
		bubble.scale = Vector3.ONE * maxf(bubble_scale, 0.25)

	if witch_mist_timer > 0.0:
		var fade_factor := clampf(witch_mist_timer / 1.2, 0.0, 1.0)
		_witch_mist_material.albedo_color.a = 0.32 * fade_factor
		_witch_mist_mesh.rotation.y += delta * 0.28

	for mushroom_index in range(_mushroom_nodes.size()):
		var mushroom_node := _mushroom_nodes[mushroom_index]
		if not mushroom_node.visible:
			continue
		var base_pos: Vector3 = MAP_LAYOUT.MUSHROOM_SPAWNS[mushroom_index]
		mushroom_node.position.y = base_pos.y + sin(_anim_time * 2.6 + float(mushroom_index)) * 0.045
		mushroom_node.rotation.y = _anim_time * 0.9 + float(mushroom_index)

func _animate_owl(delta: float) -> void:
	_owl_body_pivot.position.y = 0.15 + sin(_anim_time * 2.0) * 0.025
	var desired_yaw := sin(_anim_time * 0.65) * 0.85
	var desired_pitch := -0.14
	if _owl_has_look_target:
		var owl_head_pos := _owl_root.position + Vector3(0.0, 1.33, 0.0)
		var direction := _owl_look_target - owl_head_pos
		var flat_dist := maxf(Vector2(direction.x, direction.z).length(), 0.001)
		desired_yaw = atan2(direction.x, direction.z)
		desired_pitch = clampf(-atan2(direction.y, flat_dist), -0.75, 0.65)
	_owl_head_pivot.rotation.y = lerp_angle(_owl_head_pivot.rotation.y, desired_yaw, clampf(delta * 5.5, 0.0, 1.0))
	_owl_head_pivot.rotation.x = lerpf(_owl_head_pivot.rotation.x, desired_pitch, clampf(delta * 5.5, 0.0, 1.0))

	if _owl_hoot_pulse_timer > 0.0:
		var ratio := 1.0 - (_owl_hoot_pulse_timer / OWL_HOOT_PULSE_DURATION)
		_owl_hoot_ring.visible = true
		_owl_hoot_ring.scale = Vector3.ONE * (1.0 + ratio * 4.5)
		_owl_hoot_ring_material.albedo_color.a = (1.0 - ratio) * 0.78
		_owl_eye_material.albedo_color = Color("ff5c47")
		_owl_eye_material.emission = Color("ff4c3b")
		_owl_eye_material.emission_energy_multiplier = 4.2
	else:
		_owl_hoot_ring.visible = false
		_owl_eye_material.albedo_color = Color("ffd24a")
		_owl_eye_material.emission = Color("ffbe2e")
		_owl_eye_material.emission_energy_multiplier = 2.6

func _animate_goblin(delta: float) -> void:
	_goblin_body_pivot.position.y = sin(_anim_time * 3.1) * 0.03
	_goblin_lantern_pivot.rotation.z = sin(_anim_time * 2.4) * 0.14
	if _goblin_point_timer > 0.0:
		_goblin_body_pivot.rotation.y = lerp_angle(_goblin_body_pivot.rotation.y, _goblin_point_yaw, clampf(delta * 8.0, 0.0, 1.0))
		_goblin_point_arm.rotation.x = lerpf(_goblin_point_arm.rotation.x, -1.25, clampf(delta * 9.0, 0.0, 1.0))
	else:
		_goblin_body_pivot.rotation.y = lerp_angle(_goblin_body_pivot.rotation.y, sin(_anim_time * 0.9) * 0.25, clampf(delta * 3.0, 0.0, 1.0))
		_goblin_point_arm.rotation.x = lerpf(_goblin_point_arm.rotation.x, 0.0, clampf(delta * 6.0, 0.0, 1.0))

func _animate_wizard_ghost(delta: float) -> void:
	if not wizard_ghost_active:
		return
	_wizard_body_pivot.position.y = 0.65 + sin(_anim_time * 2.4) * 0.22
	_wizard_body_pivot.rotation.y += delta * 0.55
	_wizard_rune_ring.rotation.y -= delta * 1.2
	_wizard_beam_mesh.rotation.y += delta * 0.4
	for puff_index in range(_wizard_smoke_puffs.size()):
		var puff := _wizard_smoke_puffs[puff_index]
		var cycle := fmod(_anim_time * 1.1 + float(puff_index) * 0.25, 1.0)
		puff.position = Vector3(sin(_anim_time * 2.5 + float(puff_index)) * 0.08, 0.36 + cycle * 0.72, cos(_anim_time * 2.1 + float(puff_index)) * 0.08)
		puff.scale = Vector3.ONE * (0.65 + cycle * 0.8)
	_wizard_label.text = "%s (%dс)" % [MAP_LAYOUT.SIDE_NPCS["wizard_ghost"]["name"], int(ceilf(wizard_ghost_timer))]

func _mount_cc0_npc(parent: Node3D, glb_path: String, uniform_scale: float, rot_y_deg: float, hidden_parts: Array[String], override_mat: Material) -> bool:
	if not ResourceLoader.exists(glb_path):
		return false
	var packed_scene: PackedScene = load(glb_path)
	if packed_scene == null:
		return false
	var model := packed_scene.instantiate() as Node3D
	if model == null:
		return false
	model.scale = Vector3.ONE * uniform_scale
	model.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	parent.add_child(model)
	var pending: Array[Node] = [model]
	while not pending.is_empty():
		var current_node: Node = pending.pop_back()
		if current_node is MeshInstance3D:
			var mesh_inst := current_node as MeshInstance3D
			if hidden_parts.has(mesh_inst.name):
				mesh_inst.visible = false
			elif override_mat != null:
				mesh_inst.material_override = override_mat
				mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for child_node in current_node.get_children():
			pending.append(child_node)
	var anim_player := _find_descendant_of_type(model, AnimationPlayer) as AnimationPlayer
	if anim_player != null:
		var anim_list: PackedStringArray = anim_player.get_animation_list()
		for anim_name in anim_list:
			var anim_res: Animation = anim_player.get_animation(anim_name)
			if anim_res != null:
				anim_res.loop_mode = Animation.LOOP_LINEAR
		if anim_player.has_animation("Idle"):
			anim_player.play("Idle")
		elif anim_list.size() > 0:
			anim_player.play(anim_list[0])
	return true

func _mount_npc_glb(parent: Node3D, glb_path: String, spring_chains: Array, rot_y_deg: float) -> bool:
	if not ResourceLoader.exists(glb_path):
		return false
	var packed_scene: PackedScene = load(glb_path)
	if packed_scene == null:
		return false
	var model := packed_scene.instantiate() as Node3D
	if model == null:
		return false
	model.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	parent.add_child(model)
	var anim_player := _find_descendant_of_type(model, AnimationPlayer) as AnimationPlayer
	if anim_player != null:
		var anim_list: PackedStringArray = anim_player.get_animation_list()
		for anim_name in anim_list:
			var anim_res: Animation = anim_player.get_animation(anim_name)
			if anim_res != null:
				anim_res.loop_mode = Animation.LOOP_LINEAR
		if anim_player.has_animation("Idle"):
			anim_player.play("Idle")
		elif anim_list.size() > 0:
			anim_player.play(anim_list[0])
	var skel := _find_descendant_of_type(model, Skeleton3D) as Skeleton3D
	if skel != null and not spring_chains.is_empty():
		var solver := SpringChainSolver.new(skel)
		for chain_bones in spring_chains:
			var typed_bones: Array[String] = []
			for bone_name in chain_bones:
				typed_bones.append(String(bone_name))
			solver.add_chain(typed_bones, 24.0, 5.2, 0.35, 0.65)
		_npc_spring_solvers.append(solver)
	return true

func _find_descendant_of_type(root_node: Node, target_type: Variant) -> Node:
	if is_instance_of(root_node, target_type):
		return root_node
	for child_node in root_node.get_children():
		var found := _find_descendant_of_type(child_node, target_type)
		if found != null:
			return found
	return null

func _trigger_owl_hoot() -> void:
	_owl_hoot_pulse_timer = OWL_HOOT_PULSE_DURATION
	if _owl_hoot_player.is_inside_tree():
		_owl_hoot_player.play()

func _create_owl_hoot_stream() -> AudioStreamWAV:
	var sample_rate := 22050
	var duration_sec := 0.72
	var sample_count := int(float(sample_rate) * duration_sec)
	var pcm_data := PackedByteArray()
	pcm_data.resize(sample_count * 2)
	for sample_index in range(sample_count):
		var seconds := float(sample_index) / float(sample_rate)
		var amplitude := 0.0
		var freq := 420.0
		if seconds < 0.2:
			var local_ratio := seconds / 0.2
			amplitude = sin(local_ratio * PI) * 0.55
			freq = lerpf(430.0, 480.0, local_ratio)
		elif seconds >= 0.28 and seconds <= 0.7:
			var local_ratio := (seconds - 0.28) / 0.42
			amplitude = sin(local_ratio * PI) * 0.82
			freq = lerpf(490.0, 345.0, local_ratio)
		var wave := sin(TAU * freq * seconds) + 0.22 * sin(TAU * freq * 2.0 * seconds)
		var sample_int := clampi(int(wave * amplitude * 22000.0), -32767, 32767)
		pcm_data.encode_s16(sample_index * 2, sample_int)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = pcm_data
	return stream

func _extract_position(raw_value: Variant) -> Vector3:
	if raw_value is Vector3:
		return raw_value
	if raw_value is Dictionary:
		return raw_value.get("pos", Vector3.ZERO)
	return Vector3.ZERO

func _make_material(albedo: Color, roughness: float, metallic: float, emission_color: Color = Color.BLACK, emission_energy: float = 0.0, transparent: bool = false, alpha_value: float = 1.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(albedo.r, albedo.g, albedo.b, alpha_value if transparent else albedo.a)
	material.roughness = roughness
	material.metallic = metallic
	if emission_energy > 0.0:
		material.emission_enabled = true
		material.emission = emission_color
		material.emission_energy_multiplier = emission_energy
	if transparent:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material

func _make_cylinder(top_radius: float, bottom_radius: float, height: float, material: Material) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = top_radius
	cylinder.bottom_radius = bottom_radius
	cylinder.height = height
	cylinder.radial_segments = 16
	mesh_instance.mesh = cylinder
	mesh_instance.material_override = material
	return mesh_instance

func _make_sphere(radius: float, material: Material) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = 16
	sphere.rings = 10
	mesh_instance.mesh = sphere
	mesh_instance.material_override = material
	return mesh_instance

func _make_box(size: Vector3, material: Material) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.material_override = material
	return mesh_instance

func _make_torus(inner_radius: float, outer_radius: float, material: Material) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = inner_radius
	torus.outer_radius = outer_radius
	mesh_instance.mesh = torus
	mesh_instance.material_override = material
	return mesh_instance

func _make_omni_light(light_color: Color, energy: float, light_range: float, offset: Vector3) -> OmniLight3D:
	var omni_light := OmniLight3D.new()
	omni_light.light_color = light_color
	omni_light.light_energy = energy
	omni_light.omni_range = light_range
	omni_light.position = offset
	return omni_light

func _make_label(label_text: String, text_color: Color, offset: Vector3) -> Label3D:
	var label := Label3D.new()
	label.text = label_text
	label.modulate = text_color
	label.position = offset
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 40
	label.outline_size = 8
	label.pixel_size = 0.008
	return label
