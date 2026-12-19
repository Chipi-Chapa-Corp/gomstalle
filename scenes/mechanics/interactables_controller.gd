class_name InteractablesController
extends Node3D

signal noise_event(world_pos: Vector3, color: Color, tag: String, is_loud: bool)
signal snare_triggered(snare_owner_id: int, victim_peer_id: int, world_pos: Vector3, duration: float)
signal prop_state_changed()

const BazaarLayoutScript := preload("res://scripts/game/map_layout.gd")

const AWNING_RESPAWN_DURATION := 35.0
const DUMBWAITER_FLOOR_TRAVEL_TIME := 2.2
const DUMBWAITER_DECOY_DISTANCE := 6.0
const CURTAIN_SWAY_DURATION := 1.5
const CURTAIN_SWAY_ANGLE_RAD := 0.58
const CASK_BREAK_TIME := 1.8
const CASK_RAISED_OFFSET_Y := 1.9
const CASK_DROP_ANIM_SPEED := 5.8
const MAX_ACTIVE_SNARES := 3
const SNARE_LIFETIME := 25.0
const SNARE_TRIGGER_RADIUS := 1.15
const SNARE_VERTICAL_TOLERANCE := 1.35
const SNARE_BASE_DURATION := 3.0
const SNARE_HALF_SPAN := 0.9
const DEFAULT_INTERACTION_RADIUS := 2.6

const NOISE_COLOR_AWNING := Color(0.95, 0.58, 0.22)
const NOISE_COLOR_BREAKABLE := Color(0.96, 0.34, 0.28)
const NOISE_COLOR_DUMBWAITER := Color(0.38, 0.84, 0.96)
const NOISE_COLOR_DECOY := Color(0.58, 0.82, 0.98)
const NOISE_COLOR_CASK := Color(0.88, 0.45, 0.25)
const NOISE_COLOR_SNARE := Color(0.32, 0.92, 0.48)

const DECOY_DIRECTIONS: Array[Vector3] = [
	Vector3(1.0, 0.0, 0.0),
	Vector3(0.0, 0.0, 1.0),
	Vector3(-1.0, 0.0, 0.0),
	Vector3(0.0, 0.0, -1.0),
]

const CURTAIN_COLORS: Array[Color] = [
	Color(0.76, 0.24, 0.20),
	Color(0.86, 0.62, 0.18),
	Color(0.22, 0.46, 0.54),
	Color(0.54, 0.26, 0.52),
]

var _initialized := false
var _materials: Dictionary = {}

var _awnings_root: Node3D
var _breakables_root: Node3D
var _dumbwaiter_root: Node3D
var _curtains_root: Node3D
var _casks_root: Node3D
var _snares_root: Node3D

var _awnings: Dictionary = {}
var _breakables: Dictionary = {}
var _curtains: Dictionary = {}
var _casks: Dictionary = {}
var _snares: Array[Dictionary] = []
var _next_snare_id := 1

var _dumbwaiter_cab: AnimatableBody3D
var _dumbwaiter_rope: MeshInstance3D
var _dumbwaiter_top_y := BazaarLayoutScript.GALLERY_Y + 2.5
var _dumbwaiter_current_floor := 1
var _dumbwaiter_target_floor := 1
var _dumbwaiter_current_y := BazaarLayoutScript.GROUND_Y
var _dumbwaiter_start_y := BazaarLayoutScript.GROUND_Y
var _dumbwaiter_target_y := BazaarLayoutScript.GROUND_Y
var _dumbwaiter_travel_elapsed := 0.0
var _dumbwaiter_travel_duration := DUMBWAITER_FLOOR_TRAVEL_TIME
var _dumbwaiter_moving := false
var _dumbwaiter_decoy_toggle := 0

func _ready() -> void:
	_ensure_initialized()

func _physics_process(delta: float) -> void:
	if not _initialized:
		return
	_step_awnings(delta)
	_step_dumbwaiter(delta)
	_step_curtains(delta)
	_step_casks(delta)
	_step_snares(delta)

func slash_awning_rope(awning_id: String, actor_peer_id: int) -> void:
	_ensure_initialized()
	if not _awnings.has(awning_id):
		return
	var entry: Dictionary = _awnings[awning_id]
	if entry["collapsed"]:
		return
	if not _is_authoritative():
		_rpc_request_slash_awning.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, awning_id, actor_peer_id)
		return
	_apply_awning_state(awning_id, true, AWNING_RESPAWN_DURATION, true)
	if _is_online_multiplayer():
		_rpc_apply_awning_state.rpc(awning_id, true, AWNING_RESPAWN_DURATION, true)

func damage_breakable(breakable_id: String, delta: float, break_speed_mult: float, actor_peer_id: int) -> bool:
	_ensure_initialized()
	if delta <= 0.0:
		return false
	var effective_mult := maxf(break_speed_mult, 0.05)
	if _breakables.has(breakable_id):
		var entry: Dictionary = _breakables[breakable_id]
		if entry["broken"]:
			return false
		if not _is_authoritative():
			_rpc_request_damage_breakable.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, breakable_id, delta, effective_mult, actor_peer_id)
			return false
		var prev_bucket := int(floorf(float(entry["progress"]) * 10.0))
		var base_time: float = entry["time"]
		var next_progress := clampf(float(entry["progress"]) + (delta * effective_mult) / base_time, 0.0, 1.0)
		var did_break := next_progress >= 1.0
		_apply_breakable_state(breakable_id, next_progress, did_break, did_break)
		if _is_online_multiplayer():
			var next_bucket := int(floorf(next_progress * 10.0))
			if did_break or next_bucket != prev_bucket:
				_rpc_apply_breakable_state.rpc(breakable_id, next_progress, did_break, did_break)
		return did_break
	if _casks.has(breakable_id):
		var cask_entry: Dictionary = _casks[breakable_id]
		if cask_entry["state"] != "dropped":
			return false
		if not _is_authoritative():
			_rpc_request_damage_breakable.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, breakable_id, delta, effective_mult, actor_peer_id)
			return false
		var prev_cask_bucket := int(floorf(float(cask_entry["progress"]) * 10.0))
		var next_cask_progress := clampf(float(cask_entry["progress"]) + (delta * effective_mult) / CASK_BREAK_TIME, 0.0, 1.0)
		var cask_broken := next_cask_progress >= 1.0
		var next_cask_state := "broken" if cask_broken else "dropped"
		_apply_cask_state(breakable_id, next_cask_state, next_cask_progress, cask_broken)
		if _is_online_multiplayer():
			var next_cask_bucket := int(floorf(next_cask_progress * 10.0))
			if cask_broken or next_cask_bucket != prev_cask_bucket:
				_rpc_apply_cask_state.rpc(breakable_id, next_cask_state, next_cask_progress, cask_broken)
		return cask_broken
	return false

func crank_dumbwaiter(target_floor: int, actor_peer_id: int, fake_crank_perk: bool) -> void:
	_ensure_initialized()
	var clamped_floor := clampi(target_floor, 0, BazaarLayoutScript.DUMBWAITER_FLOORS.size() - 1)
	var destination_y := BazaarLayoutScript.DUMBWAITER_FLOORS[clamped_floor]
	if not _dumbwaiter_moving and absf(destination_y - _dumbwaiter_current_y) < 0.05:
		return
	if not _is_authoritative():
		_rpc_request_crank_dumbwaiter.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, clamped_floor, actor_peer_id, fake_crank_perk)
		return
	var decoy_offset := DECOY_DIRECTIONS[_dumbwaiter_decoy_toggle % DECOY_DIRECTIONS.size()] * DUMBWAITER_DECOY_DISTANCE
	if fake_crank_perk:
		_dumbwaiter_decoy_toggle += 1
	var duration := _compute_dumbwaiter_duration(_dumbwaiter_current_y, clamped_floor)
	_apply_dumbwaiter_crank(_dumbwaiter_current_y, clamped_floor, duration, fake_crank_perk, decoy_offset)
	if _is_online_multiplayer():
		_rpc_apply_dumbwaiter_crank.rpc(_dumbwaiter_current_y, clamped_floor, duration, fake_crank_perk, decoy_offset)

func brush_curtain(stall_id: String, is_back_side: bool, ghost_hem_crouching: bool) -> void:
	_ensure_initialized()
	if ghost_hem_crouching:
		return
	if not _curtains.has(stall_id):
		return
	if not _is_authoritative():
		_rpc_request_brush_curtain.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, stall_id, is_back_side)
		return
	_apply_curtain_brush(stall_id, is_back_side)
	if _is_online_multiplayer():
		_rpc_apply_curtain_brush.rpc(stall_id, is_back_side)

func drop_cask_barricade(cask_id: String, actor_peer_id: int) -> void:
	_ensure_initialized()
	if not _casks.has(cask_id):
		return
	var entry: Dictionary = _casks[cask_id]
	if entry["state"] != "raised":
		return
	if not _is_authoritative():
		_rpc_request_drop_cask.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, cask_id, actor_peer_id)
		return
	_apply_cask_state(cask_id, "dropped", 0.0, true)
	if _is_online_multiplayer():
		_rpc_apply_cask_state.rpc(cask_id, "dropped", 0.0, true)

func plant_vine_snare(owner_peer_id: int, world_pos: Vector3, facing: Vector3, stealth_range: float = 99.0) -> void:
	_ensure_initialized()
	var clean_facing := _sanitize_facing(facing)
	if not _is_authoritative():
		_rpc_request_plant_snare.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, owner_peer_id, world_pos, clean_facing, stealth_range)
		return
	var snare_id := "snare_%d" % _next_snare_id
	_next_snare_id += 1
	_apply_plant_snare(snare_id, owner_peer_id, world_pos, clean_facing, stealth_range, SNARE_LIFETIME)
	if _is_online_multiplayer():
		_rpc_apply_plant_snare.rpc(snare_id, owner_peer_id, world_pos, clean_facing, stealth_range, SNARE_LIFETIME)

func check_knight_snare_trip(knight_peer_id: int, knight_pos: Vector3, snare_duration_mult: float = 1.0) -> Dictionary:
	_ensure_initialized()
	for snare_index in range(_snares.size()):
		var snare_entry: Dictionary = _snares[snare_index]
		var snare_pos: Vector3 = snare_entry["pos"]
		if absf(knight_pos.y - snare_pos.y) > SNARE_VERTICAL_TOLERANCE:
			continue
		var horizontal_dist := Vector2(knight_pos.x - snare_pos.x, knight_pos.z - snare_pos.z).length()
		if horizontal_dist > SNARE_TRIGGER_RADIUS:
			continue
		var snare_id: String = snare_entry["id"]
		var owner_id: int = snare_entry["owner_peer_id"]
		var duration := SNARE_BASE_DURATION * maxf(snare_duration_mult, 0.1)
		if not _is_authoritative():
			_rpc_request_trigger_snare.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, snare_id, knight_peer_id, snare_duration_mult)
			return {"tripped": true, "duration": duration, "owner_id": owner_id, "snare_id": snare_id, "pos": snare_pos}
		_apply_snare_triggered(snare_id, owner_id, knight_peer_id, snare_pos, duration)
		if _is_online_multiplayer():
			_rpc_apply_snare_triggered.rpc(snare_id, owner_id, knight_peer_id, snare_pos, duration)
		return {"tripped": true, "duration": duration, "owner_id": owner_id, "snare_id": snare_id, "pos": snare_pos}
	return {"tripped": false, "duration": 0.0, "owner_id": 0}

func find_nearest_interaction(world_pos: Vector3, is_knight: bool, radius: float = DEFAULT_INTERACTION_RADIUS) -> Dictionary:
	_ensure_initialized()
	var best_result: Dictionary = {}
	var best_dist := radius + 0.001

	for awning_id in _awnings:
		var awning_entry: Dictionary = _awnings[awning_id]
		if awning_entry["collapsed"]:
			continue
		var rope_pos: Vector3 = awning_entry["rope_pos"]
		var rope_dist := world_pos.distance_to(rope_pos)
		if rope_dist <= radius and rope_dist < best_dist:
			best_dist = rope_dist
			best_result = {
				"kind": "awning_rope",
				"id": awning_id,
				"prompt": "Перерезать канат тента [E]",
				"pos": rope_pos,
				"distance": rope_dist,
			}

	if is_knight:
		for breakable_id in _breakables:
			var breakable_entry: Dictionary = _breakables[breakable_id]
			if breakable_entry["broken"]:
				continue
			var breakable_pos: Vector3 = breakable_entry["pos"]
			var breakable_size: Vector3 = breakable_entry["size"]
			var nearest_point := _closest_point_on_box(world_pos, breakable_pos, breakable_size)
			var breakable_dist := world_pos.distance_to(nearest_point)
			if breakable_dist <= radius and breakable_dist < best_dist:
				best_dist = breakable_dist
				best_result = {
					"kind": "breakable",
					"id": breakable_id,
					"prompt": "Сломать баррикаду [E]",
					"pos": breakable_pos,
					"distance": breakable_dist,
				}

	for cask_id in _casks:
		var cask_entry: Dictionary = _casks[cask_id]
		var cask_state: String = cask_entry["state"]
		var cask_pos: Vector3 = cask_entry["pos"]
		var cask_size: Vector3 = cask_entry["size"]
		var nearest_cask_point := _closest_point_on_box(world_pos, cask_pos, cask_size)
		var cask_dist := world_pos.distance_to(nearest_cask_point)
		if cask_dist > radius or cask_dist >= best_dist:
			continue
		if not is_knight and cask_state == "raised":
			best_dist = cask_dist
			best_result = {
				"kind": "cask_drop",
				"id": cask_id,
				"prompt": "Сбросить бочки [E]",
				"pos": cask_pos,
				"distance": cask_dist,
			}
		elif is_knight and cask_state == "dropped":
			best_dist = cask_dist
			best_result = {
				"kind": "breakable",
				"id": cask_id,
				"prompt": "Сломать бочки [E]",
				"pos": cask_pos,
				"distance": cask_dist,
			}

	var actor_floor := get_nearest_dumbwaiter_floor(world_pos)
	var floor_station_pos := Vector3(BazaarLayoutScript.DUMBWAITER_POS.x, BazaarLayoutScript.DUMBWAITER_FLOORS[actor_floor], BazaarLayoutScript.DUMBWAITER_POS.z)
	var cab_pos := get_dumbwaiter_position()
	var station_dist := world_pos.distance_to(floor_station_pos)
	var cab_dist := world_pos.distance_to(cab_pos)
	var dumbwaiter_dist := minf(station_dist, cab_dist)
	if dumbwaiter_dist <= radius and dumbwaiter_dist < best_dist:
		var suggested_floor := get_next_dumbwaiter_floor(world_pos, is_knight)
		var lift_prompt := _dumbwaiter_prompt(actor_floor, suggested_floor, is_knight)
		best_dist = dumbwaiter_dist
		best_result = {
			"kind": "dumbwaiter",
			"id": "dumbwaiter",
			"prompt": lift_prompt,
			"pos": cab_pos if cab_dist < station_dist else floor_station_pos,
			"distance": dumbwaiter_dist,
			"target_floor": suggested_floor,
		}

	if not is_knight:
		for stall_id in _curtains:
			var stall_entry: Dictionary = _curtains[stall_id]
			var stall_pos: Vector3 = stall_entry["pos"]
			var stall_size: Vector3 = stall_entry["size"]
			var half_width := stall_size.x * 0.45
			var clamped_x := clampf(world_pos.x, stall_pos.x - half_width, stall_pos.x + half_width)
			var panel_y := stall_pos.y + 0.65
			var front_point := Vector3(clamped_x, panel_y, stall_pos.z - stall_size.z * 0.5)
			var back_point := Vector3(clamped_x, panel_y, stall_pos.z + stall_size.z * 0.5)
			var front_dist := world_pos.distance_to(front_point)
			var back_dist := world_pos.distance_to(back_point)
			var is_back := back_dist < front_dist
			var chosen_dist := back_dist if is_back else front_dist
			if chosen_dist <= radius and chosen_dist < best_dist:
				best_dist = chosen_dist
				best_result = {
					"kind": "curtain",
					"id": stall_id,
					"prompt": "Шевельнуть штору [E]",
					"pos": back_point if is_back else front_point,
					"distance": chosen_dist,
					"is_back_side": is_back,
				}

	return best_result

func get_sync_snapshot() -> Dictionary:
	_ensure_initialized()
	var awnings_data: Dictionary = {}
	for awning_id in _awnings:
		var awning_entry: Dictionary = _awnings[awning_id]
		awnings_data[awning_id] = {
			"collapsed": awning_entry["collapsed"],
			"respawn_timer": awning_entry["respawn_timer"],
		}

	var breakables_data: Dictionary = {}
	for breakable_id in _breakables:
		var breakable_entry: Dictionary = _breakables[breakable_id]
		breakables_data[breakable_id] = {
			"progress": breakable_entry["progress"],
			"broken": breakable_entry["broken"],
		}

	var curtains_data: Dictionary = {}
	for stall_id in _curtains:
		var stall_entry: Dictionary = _curtains[stall_id]
		curtains_data[stall_id] = {
			"front_timer": stall_entry["front_timer"],
			"back_timer": stall_entry["back_timer"],
		}

	var casks_data: Dictionary = {}
	for cask_id in _casks:
		var cask_entry: Dictionary = _casks[cask_id]
		casks_data[cask_id] = {
			"state": cask_entry["state"],
			"progress": cask_entry["progress"],
			"drop_anim": cask_entry["drop_anim"],
		}

	var snares_data: Array[Dictionary] = []
	for snare_entry in _snares:
		snares_data.append({
			"id": snare_entry["id"],
			"owner_peer_id": snare_entry["owner_peer_id"],
			"pos": snare_entry["pos"],
			"facing": snare_entry["facing"],
			"stealth_range": snare_entry["stealth_range"],
			"remaining": snare_entry["remaining"],
		})

	return {
		"awnings": awnings_data,
		"breakables": breakables_data,
		"dumbwaiter": {
			"current_floor": _dumbwaiter_current_floor,
			"target_floor": _dumbwaiter_target_floor,
			"current_y": _dumbwaiter_current_y,
			"start_y": _dumbwaiter_start_y,
			"target_y": _dumbwaiter_target_y,
			"travel_elapsed": _dumbwaiter_travel_elapsed,
			"travel_duration": _dumbwaiter_travel_duration,
			"moving": _dumbwaiter_moving,
			"decoy_toggle": _dumbwaiter_decoy_toggle,
		},
		"curtains": curtains_data,
		"casks": casks_data,
		"snares": snares_data,
		"next_snare_id": _next_snare_id,
	}

func apply_sync_snapshot(data: Dictionary) -> void:
	_ensure_initialized()
	if data.has("awnings"):
		var awnings_data: Dictionary = data["awnings"]
		for awning_id in awnings_data:
			if _awnings.has(awning_id):
				var state: Dictionary = awnings_data[awning_id]
				_apply_awning_state(awning_id, bool(state["collapsed"]), float(state["respawn_timer"]), false)

	if data.has("breakables"):
		var breakables_data: Dictionary = data["breakables"]
		for breakable_id in breakables_data:
			if _breakables.has(breakable_id):
				var state: Dictionary = breakables_data[breakable_id]
				_apply_breakable_state(breakable_id, float(state["progress"]), bool(state["broken"]), false)

	if data.has("dumbwaiter"):
		var lift_data: Dictionary = data["dumbwaiter"]
		_dumbwaiter_current_floor = int(lift_data["current_floor"])
		_dumbwaiter_target_floor = int(lift_data["target_floor"])
		_dumbwaiter_current_y = float(lift_data["current_y"])
		_dumbwaiter_start_y = float(lift_data["start_y"])
		_dumbwaiter_target_y = float(lift_data["target_y"])
		_dumbwaiter_travel_elapsed = float(lift_data["travel_elapsed"])
		_dumbwaiter_travel_duration = maxf(float(lift_data["travel_duration"]), 0.1)
		_dumbwaiter_moving = bool(lift_data["moving"])
		_dumbwaiter_decoy_toggle = int(lift_data["decoy_toggle"])
		_update_dumbwaiter_transform()

	if data.has("curtains"):
		var curtains_data: Dictionary = data["curtains"]
		for stall_id in curtains_data:
			if _curtains.has(stall_id):
				var state: Dictionary = curtains_data[stall_id]
				var stall_entry: Dictionary = _curtains[stall_id]
				stall_entry["front_timer"] = float(state["front_timer"])
				stall_entry["back_timer"] = float(state["back_timer"])
				_update_curtain_angles(stall_entry)

	if data.has("casks"):
		var casks_data: Dictionary = data["casks"]
		for cask_id in casks_data:
			if _casks.has(cask_id):
				var state: Dictionary = casks_data[cask_id]
				var cask_entry: Dictionary = _casks[cask_id]
				cask_entry["drop_anim"] = float(state["drop_anim"])
				_apply_cask_state(cask_id, String(state["state"]), float(state["progress"]), false)

	if data.has("snares"):
		_clear_all_snares()
		var snares_data: Array = data["snares"]
		for raw_snare in snares_data:
			var snare_item: Dictionary = raw_snare
			_apply_plant_snare(
				String(snare_item["id"]),
				int(snare_item["owner_peer_id"]),
				Vector3(snare_item["pos"]),
				Vector3(snare_item["facing"]),
				float(snare_item["stealth_range"]),
				float(snare_item["remaining"])
			)

	if data.has("next_snare_id"):
		_next_snare_id = maxi(int(data["next_snare_id"]), 1)

	prop_state_changed.emit()

func sync_to_peer(target_peer_id: int) -> void:
	if not _is_online_multiplayer() or not _is_authoritative():
		return
	_rpc_apply_sync_snapshot.rpc_id(target_peer_id, get_sync_snapshot())

func reset_interactables() -> void:
	_ensure_initialized()
	for awning_id in _awnings:
		_apply_awning_state(awning_id, false, 0.0, false)
	for breakable_id in _breakables:
		_apply_breakable_state(breakable_id, 0.0, false, false)
	_dumbwaiter_current_floor = 1
	_dumbwaiter_target_floor = 1
	_dumbwaiter_current_y = BazaarLayoutScript.GROUND_Y
	_dumbwaiter_start_y = BazaarLayoutScript.GROUND_Y
	_dumbwaiter_target_y = BazaarLayoutScript.GROUND_Y
	_dumbwaiter_travel_elapsed = 0.0
	_dumbwaiter_travel_duration = DUMBWAITER_FLOOR_TRAVEL_TIME
	_dumbwaiter_moving = false
	_dumbwaiter_decoy_toggle = 0
	_update_dumbwaiter_transform()
	for stall_id in _curtains:
		var stall_entry: Dictionary = _curtains[stall_id]
		stall_entry["front_timer"] = 0.0
		stall_entry["back_timer"] = 0.0
		_update_curtain_angles(stall_entry)
	for cask_id in _casks:
		var cask_entry: Dictionary = _casks[cask_id]
		cask_entry["drop_anim"] = 0.0
		_apply_cask_state(cask_id, "raised", 0.0, false)
	_clear_all_snares()
	_next_snare_id = 1
	prop_state_changed.emit()

func is_awning_collapsed(awning_id: String) -> bool:
	_ensure_initialized()
	return _awnings.has(awning_id) and bool(_awnings[awning_id]["collapsed"])

func get_breakable_progress(breakable_id: String) -> float:
	_ensure_initialized()
	if _breakables.has(breakable_id):
		return float(_breakables[breakable_id]["progress"])
	if _casks.has(breakable_id):
		return float(_casks[breakable_id]["progress"])
	return 0.0

func is_breakable_broken(breakable_id: String) -> bool:
	_ensure_initialized()
	if _breakables.has(breakable_id):
		return bool(_breakables[breakable_id]["broken"])
	if _casks.has(breakable_id):
		return String(_casks[breakable_id]["state"]) == "broken"
	return false

func get_cask_state(cask_id: String) -> String:
	_ensure_initialized()
	if _casks.has(cask_id):
		return String(_casks[cask_id]["state"])
	return ""

func get_dumbwaiter_floor() -> int:
	return _dumbwaiter_current_floor

func get_dumbwaiter_target_floor() -> int:
	return _dumbwaiter_target_floor

func is_dumbwaiter_moving() -> bool:
	return _dumbwaiter_moving

func get_dumbwaiter_position() -> Vector3:
	return Vector3(BazaarLayoutScript.DUMBWAITER_POS.x, _dumbwaiter_current_y, BazaarLayoutScript.DUMBWAITER_POS.z)

func get_nearest_dumbwaiter_floor(world_pos: Vector3) -> int:
	var best_floor := 0
	var best_delta := INF
	for floor_index in range(BazaarLayoutScript.DUMBWAITER_FLOORS.size()):
		var floor_delta := absf(world_pos.y - BazaarLayoutScript.DUMBWAITER_FLOORS[floor_index])
		if floor_delta < best_delta:
			best_delta = floor_delta
			best_floor = floor_index
	return best_floor

func get_next_dumbwaiter_floor(world_pos: Vector3, is_knight: bool) -> int:
	var actor_floor := get_nearest_dumbwaiter_floor(world_pos)
	var floor_count := BazaarLayoutScript.DUMBWAITER_FLOORS.size()
	if _dumbwaiter_moving:
		if is_knight and _dumbwaiter_target_floor != actor_floor:
			return actor_floor
		return (_dumbwaiter_target_floor + 1) % floor_count
	if _dumbwaiter_current_floor != actor_floor:
		return actor_floor
	return (actor_floor + 1) % floor_count

func is_curtain_swaying(stall_id: String, is_back_side: bool) -> bool:
	_ensure_initialized()
	if not _curtains.has(stall_id):
		return false
	var stall_entry: Dictionary = _curtains[stall_id]
	return float(stall_entry["back_timer"] if is_back_side else stall_entry["front_timer"]) > 0.0

func get_active_snares() -> Array[Dictionary]:
	_ensure_initialized()
	var result: Array[Dictionary] = []
	for snare_entry in _snares:
		result.append({
			"id": snare_entry["id"],
			"owner_peer_id": snare_entry["owner_peer_id"],
			"pos": snare_entry["pos"],
			"facing": snare_entry["facing"],
			"stealth_range": snare_entry["stealth_range"],
			"remaining": snare_entry["remaining"],
		})
	return result

func update_snare_visibility(viewer_pos: Vector3, is_knight: bool) -> void:
	_ensure_initialized()
	for snare_entry in _snares:
		var snare_root: Node3D = snare_entry["node"]
		if not is_knight:
			snare_root.visible = true
			continue
		var stealth_range: float = snare_entry["stealth_range"]
		var snare_pos: Vector3 = snare_entry["pos"]
		snare_root.visible = viewer_pos.distance_to(snare_pos) <= stealth_range

func _ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true
	_build_materials()
	_awnings_root = _create_group_root("Awnings")
	_breakables_root = _create_group_root("Breakables")
	_dumbwaiter_root = _create_group_root("Dumbwaiter")
	_curtains_root = _create_group_root("CurtainStalls")
	_casks_root = _create_group_root("CaskBarricades")
	_snares_root = _create_group_root("VineSnares")
	_build_awnings()
	_build_breakables()
	_build_dumbwaiter()
	_build_curtains()
	_build_casks()

func _create_group_root(node_name: String) -> Node3D:
	var container := Node3D.new()
	container.name = node_name
	add_child(container)
	return container

func _build_materials() -> void:
	_materials["canvas_main"] = _make_material(Color(0.76, 0.30, 0.18), 0.88, 0.0)
	_materials["canvas_stripe"] = _make_material(Color(0.92, 0.84, 0.68), 0.90, 0.0)
	_materials["wood_dark"] = _make_material(Color(0.32, 0.21, 0.13), 0.86, 0.0)
	_materials["wood_light"] = _make_material(Color(0.56, 0.39, 0.23), 0.82, 0.0)
	_materials["iron"] = _make_material(Color(0.24, 0.26, 0.30), 0.45, 0.72)
	_materials["brass"] = _make_material(Color(0.78, 0.62, 0.24), 0.35, 0.80)
	_materials["rope"] = _make_material(Color(0.72, 0.58, 0.38), 0.94, 0.0)
	_materials["herb_green"] = _make_material(Color(0.24, 0.56, 0.28), 0.85, 0.0)
	_materials["herb_jar"] = _make_material(Color(0.42, 0.74, 0.82), 0.22, 0.10)
	_materials["cask_oak"] = _make_material(Color(0.45, 0.26, 0.14), 0.80, 0.0)
	var coal_mat := _make_material(Color(0.14, 0.12, 0.13), 0.92, 0.0)
	coal_mat.emission_enabled = true
	coal_mat.emission = Color(0.85, 0.26, 0.08)
	coal_mat.emission_energy_multiplier = 0.55
	_materials["coal"] = coal_mat
	var vine_mat := _make_material(Color(0.24, 0.84, 0.36), 0.65, 0.0)
	vine_mat.emission_enabled = true
	vine_mat.emission = Color(0.22, 0.96, 0.42)
	vine_mat.emission_energy_multiplier = 1.6
	_materials["vine"] = vine_mat
	for color_index in range(CURTAIN_COLORS.size()):
		var curtain_mat := ShaderMaterial.new()
		curtain_mat.shader = preload("res://scenes/map/bazaar_curtain.gdshader")
		curtain_mat.set_shader_parameter("dye", CURTAIN_COLORS[color_index])
		_materials["curtain_%d" % color_index] = curtain_mat

func _make_material(albedo: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = albedo
	material.roughness = roughness
	material.metallic = metallic
	return material

func _build_awnings() -> void:
	for awning_def in BazaarLayoutScript.AWNINGS:
		var awning_id: String = awning_def["id"]
		var roof_pos: Vector3 = awning_def["pos"]
		var roof_size: Vector3 = awning_def["size"]
		var rope_pos: Vector3 = awning_def["rope_pos"]

		var holder := Node3D.new()
		holder.name = awning_id
		_awnings_root.add_child(holder)

		var roof_body := StaticBody3D.new()
		roof_body.name = "RoofBody"
		roof_body.position = roof_pos
		roof_body.collision_layer = 1
		roof_body.collision_mask = 1
		holder.add_child(roof_body)

		var roof_shape := CollisionShape3D.new()
		var roof_box := BoxShape3D.new()
		roof_box.size = roof_size
		roof_shape.shape = roof_box
		roof_body.add_child(roof_shape)

		var canvas_mesh := _make_box_mesh(roof_size, _materials["canvas_main"])
		roof_body.add_child(canvas_mesh)

		var stripe_count := 3
		var stripe_width := roof_size.x / float(stripe_count * 2 + 1)
		for stripe_index in range(stripe_count):
			var offset_x := -roof_size.x * 0.5 + stripe_width * float(stripe_index * 2 + 1.5)
			var stripe_mesh := _make_box_mesh(Vector3(stripe_width, 0.03, roof_size.z + 0.02), _materials["canvas_stripe"])
			stripe_mesh.position = Vector3(offset_x, roof_size.y * 0.5 + 0.01, 0.0)
			roof_body.add_child(stripe_mesh)

		var beam_front := _make_box_mesh(Vector3(roof_size.x + 0.12, 0.12, 0.14), _materials["wood_dark"])
		beam_front.position = Vector3(0.0, -roof_size.y * 0.5 - 0.04, roof_size.z * 0.5 - 0.08)
		roof_body.add_child(beam_front)

		var beam_back := _make_box_mesh(Vector3(roof_size.x + 0.12, 0.12, 0.14), _materials["wood_dark"])
		beam_back.position = Vector3(0.0, -roof_size.y * 0.5 - 0.04, -roof_size.z * 0.5 + 0.08)
		roof_body.add_child(beam_back)

		var post_root := Node3D.new()
		post_root.name = "RopePost"
		post_root.position = rope_pos
		holder.add_child(post_root)

		var post_mesh := _make_cylinder_mesh(0.085, 0.10, 1.15, _materials["wood_dark"])
		post_mesh.position = Vector3(0.0, 0.575, 0.0)
		post_root.add_child(post_mesh)

		var knot_mesh := _make_cylinder_mesh(0.12, 0.12, 0.16, _materials["rope"])
		knot_mesh.position = Vector3(0.0, 0.92, 0.0)
		post_root.add_child(knot_mesh)

		var anchor_x := roof_pos.x + (roof_size.x * 0.5 if rope_pos.x >= roof_pos.x else -roof_size.x * 0.5)
		var anchor_z := roof_pos.z + (roof_size.z * 0.5 if rope_pos.z >= roof_pos.z else -roof_size.z * 0.5)
		var roof_anchor := Vector3(anchor_x, roof_pos.y - roof_size.y * 0.5, anchor_z)
		var post_anchor := rope_pos + Vector3(0.0, 0.92, 0.0)
		var rope_mesh := _create_segment_cylinder(post_anchor, roof_anchor, 0.032, _materials["rope"])
		rope_mesh.name = "GuyRope"
		holder.add_child(rope_mesh)

		_awnings[awning_id] = {
			"id": awning_id,
			"pos": roof_pos,
			"size": roof_size,
			"rope_pos": rope_pos,
			"roof_body": roof_body,
			"roof_shape": roof_shape,
			"rope_mesh": rope_mesh,
			"collapsed": false,
			"respawn_timer": 0.0,
		}

func _build_breakables() -> void:
	for breakable_def in BazaarLayoutScript.BREAKABLES:
		var breakable_id: String = breakable_def["id"]
		var kind: String = breakable_def["kind"]
		var pos: Vector3 = breakable_def["pos"]
		var size: Vector3 = breakable_def["size"]
		var break_time: float = breakable_def["time"]

		var body := StaticBody3D.new()
		body.name = breakable_id
		body.position = pos
		body.collision_layer = 1
		body.collision_mask = 1
		_breakables_root.add_child(body)

		var collider := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		collider.shape = box_shape
		body.add_child(collider)

		var visual := Node3D.new()
		visual.name = "Visual"
		body.add_child(visual)
		_populate_breakable_visual(visual, kind, size)

		_breakables[breakable_id] = {
			"id": breakable_id,
			"kind": kind,
			"pos": pos,
			"size": size,
			"time": break_time,
			"body": body,
			"collider": collider,
			"visual": visual,
			"progress": 0.0,
			"broken": false,
		}

func _populate_breakable_visual(visual: Node3D, kind: String, size: Vector3) -> void:
	var half_size := size * 0.5
	match kind:
		"herb_rack":
			var left_post := _make_box_mesh(Vector3(0.12, size.y, 0.12), _materials["wood_dark"])
			left_post.position = Vector3(0.0, 0.0, -half_size.z + 0.08)
			visual.add_child(left_post)
			var right_post := _make_box_mesh(Vector3(0.12, size.y, 0.12), _materials["wood_dark"])
			right_post.position = Vector3(0.0, 0.0, half_size.z - 0.08)
			visual.add_child(right_post)
			for shelf_index in range(3):
				var shelf_y := -half_size.y + 0.35 + float(shelf_index) * (size.y * 0.32)
				var shelf := _make_box_mesh(Vector3(size.x * 0.88, 0.08, size.z), _materials["wood_light"])
				shelf.position = Vector3(0.0, shelf_y, 0.0)
				visual.add_child(shelf)
				var jar := _make_cylinder_mesh(0.11, 0.12, 0.26, _materials["herb_jar"])
				jar.position = Vector3(0.0, shelf_y + 0.17, -half_size.z * 0.45)
				visual.add_child(jar)
				var bundle := _make_box_mesh(Vector3(0.28, 0.22, 0.55), _materials["herb_green"])
				bundle.position = Vector3(0.0, shelf_y + 0.15, half_size.z * 0.35)
				visual.add_child(bundle)
		"chairs":
			var base_chair := _make_box_mesh(Vector3(size.x * 0.52, 0.12, size.z * 0.56), _materials["wood_light"])
			base_chair.position = Vector3(-0.22, -0.1, 0.0)
			visual.add_child(base_chair)
			var base_back := _make_box_mesh(Vector3(0.1, size.y * 0.72, size.z * 0.56), _materials["wood_dark"])
			base_back.position = Vector3(-0.56, 0.12, 0.0)
			visual.add_child(base_back)
			var stacked_chair := _make_box_mesh(Vector3(size.x * 0.55, 0.12, size.z * 0.52), _materials["wood_light"])
			stacked_chair.position = Vector3(0.24, 0.18, 0.08)
			stacked_chair.rotation_degrees = Vector3(14.0, 22.0, -28.0)
			visual.add_child(stacked_chair)
			var cross_leg := _make_box_mesh(Vector3(0.12, size.y * 0.9, 0.12), _materials["wood_dark"])
			cross_leg.position = Vector3(0.28, -0.05, -0.22)
			cross_leg.rotation_degrees = Vector3(18.0, 0.0, 24.0)
			visual.add_child(cross_leg)
		"barrel_pallet":
			var pallet := _make_box_mesh(Vector3(size.x, 0.16, size.z), _materials["wood_dark"])
			pallet.position = Vector3(0.0, -half_size.y + 0.08, 0.0)
			visual.add_child(pallet)
			for barrel_index in range(2):
				var offset_x := -0.38 if barrel_index == 0 else 0.38
				var barrel := _make_cylinder_mesh(0.32, 0.34, size.y - 0.22, _materials["cask_oak"])
				barrel.position = Vector3(offset_x, 0.06, 0.0)
				visual.add_child(barrel)
				var band := _make_cylinder_mesh(0.35, 0.35, 0.08, _materials["iron"])
				band.position = Vector3(offset_x, 0.22, 0.0)
				visual.add_child(band)
		"sluice_door":
			var frame_top := _make_box_mesh(Vector3(size.x * 0.75, 0.18, size.z), _materials["wood_dark"])
			frame_top.position = Vector3(0.0, half_size.y - 0.10, 0.0)
			visual.add_child(frame_top)
			var frame_mid := _make_box_mesh(Vector3(size.x * 0.75, 0.16, size.z), _materials["wood_dark"])
			frame_mid.position = Vector3(0.0, 0.0, 0.0)
			visual.add_child(frame_mid)
			var frame_bottom := _make_box_mesh(Vector3(size.x * 0.75, 0.18, size.z), _materials["wood_dark"])
			frame_bottom.position = Vector3(0.0, -half_size.y + 0.10, 0.0)
			visual.add_child(frame_bottom)
			for bar_index in range(5):
				var bar_z := -half_size.z + 0.25 + float(bar_index) * ((size.z - 0.5) / 4.0)
				var iron_bar := _make_cylinder_mesh(0.045, 0.045, size.y - 0.12, _materials["iron"])
				iron_bar.position = Vector3(0.0, 0.0, bar_z)
				visual.add_child(iron_bar)
		"coal_cart":
			var tub := _make_box_mesh(Vector3(size.x * 0.88, size.y * 0.56, size.z * 0.88), _materials["wood_dark"])
			tub.position = Vector3(0.0, -0.05, 0.0)
			visual.add_child(tub)
			var coal_heap := _make_box_mesh(Vector3(size.x * 0.76, size.y * 0.28, size.z * 0.74), _materials["coal"])
			coal_heap.position = Vector3(0.0, size.y * 0.28, 0.0)
			visual.add_child(coal_heap)
			for wheel_side in [-1.0, 1.0]:
				for wheel_end in [-1.0, 1.0]:
					var wheel := _make_cylinder_mesh(0.28, 0.28, 0.10, _materials["iron"])
					wheel.position = Vector3(wheel_side * (half_size.x - 0.08), -half_size.y + 0.28, wheel_end * (half_size.z * 0.55))
					wheel.rotation_degrees = Vector3(0.0, 0.0, 90.0)
					visual.add_child(wheel)
		"siege_ladder":
			for rail_side in [-1.0, 1.0]:
				var rail := _make_box_mesh(Vector3(0.11, size.y, 0.14), _materials["wood_dark"])
				rail.position = Vector3(rail_side * (half_size.x - 0.14), 0.0, 0.0)
				visual.add_child(rail)
			var rung_count := 9
			for rung_index in range(rung_count):
				var rung_y := -half_size.y + 0.32 + float(rung_index) * ((size.y - 0.64) / float(rung_count - 1))
				var rung := _make_box_mesh(Vector3(size.x - 0.22, 0.09, 0.10), _materials["wood_light"])
				rung.position = Vector3(0.0, rung_y, 0.0)
				visual.add_child(rung)
		_:
			visual.add_child(_make_box_mesh(size, _materials["wood_dark"]))

func _build_dumbwaiter() -> void:
	var shaft_pos := Vector3(BazaarLayoutScript.DUMBWAITER_POS.x, 0.0, BazaarLayoutScript.DUMBWAITER_POS.z)
	var min_y := BazaarLayoutScript.DUMBWAITER_FLOORS[0]
	var max_y := _dumbwaiter_top_y
	var rail_height := max_y - min_y
	var rail_mid_y := (min_y + max_y) * 0.5

	for corner_x in [-1.02, 1.02]:
		for corner_z in [-1.02, 1.02]:
			var rail := _make_box_mesh(Vector3(0.11, rail_height, 0.11), _materials["wood_dark"])
			rail.position = Vector3(shaft_pos.x + corner_x, rail_mid_y, shaft_pos.z + corner_z)
			_dumbwaiter_root.add_child(rail)

	var top_beam := _make_box_mesh(Vector3(2.2, 0.18, 0.24), _materials["wood_dark"])
	top_beam.position = Vector3(shaft_pos.x, max_y, shaft_pos.z)
	_dumbwaiter_root.add_child(top_beam)

	var pulley := _make_cylinder_mesh(0.24, 0.24, 0.14, _materials["brass"])
	pulley.position = Vector3(shaft_pos.x, max_y - 0.16, shaft_pos.z)
	pulley.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_dumbwaiter_root.add_child(pulley)

	for floor_y in BazaarLayoutScript.DUMBWAITER_FLOORS:
		var crank_post := _make_box_mesh(Vector3(0.14, 0.95, 0.14), _materials["wood_dark"])
		crank_post.position = Vector3(shaft_pos.x + 1.24, floor_y + 0.475, shaft_pos.z)
		_dumbwaiter_root.add_child(crank_post)
		var crank_wheel := _make_cylinder_mesh(0.22, 0.22, 0.06, _materials["brass"])
		crank_wheel.position = Vector3(shaft_pos.x + 1.35, floor_y + 0.85, shaft_pos.z)
		crank_wheel.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		_dumbwaiter_root.add_child(crank_wheel)

	_dumbwaiter_cab = AnimatableBody3D.new()
	_dumbwaiter_cab.name = "DumbwaiterCab"
	_dumbwaiter_cab.sync_to_physics = true
	_dumbwaiter_cab.collision_layer = 1
	_dumbwaiter_cab.collision_mask = 1
	_dumbwaiter_cab.position = Vector3(shaft_pos.x, _dumbwaiter_current_y, shaft_pos.z)
	_dumbwaiter_root.add_child(_dumbwaiter_cab)

	var floor_collider := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(1.88, 0.22, 1.88)
	floor_collider.shape = floor_box
	floor_collider.position = Vector3(0.0, -0.11, 0.0)
	_dumbwaiter_cab.add_child(floor_collider)

	var deck := _make_box_mesh(Vector3(1.88, 0.16, 1.88), _materials["wood_light"])
	deck.position = Vector3(0.0, -0.08, 0.0)
	_dumbwaiter_cab.add_child(deck)

	for post_x in [-0.88, 0.88]:
		for post_z in [-0.88, 0.88]:
			var cab_post := _make_box_mesh(Vector3(0.09, 1.75, 0.09), _materials["wood_dark"])
			cab_post.position = Vector3(post_x, 0.875, post_z)
			_dumbwaiter_cab.add_child(cab_post)
		for slat_index in range(4):
			var slat := _make_box_mesh(Vector3(0.06, 0.12, 1.72), _materials["wood_light"])
			slat.position = Vector3(post_x, 0.30 + float(slat_index) * 0.38, 0.0)
			_dumbwaiter_cab.add_child(slat)

	var cab_roof := _make_box_mesh(Vector3(1.88, 0.12, 1.88), _materials["wood_dark"])
	cab_roof.position = Vector3(0.0, 1.76, 0.0)
	_dumbwaiter_cab.add_child(cab_roof)

	_dumbwaiter_rope = _make_cylinder_mesh(0.03, 0.03, 1.0, _materials["rope"])
	_dumbwaiter_rope.name = "HoistRope"
	_dumbwaiter_root.add_child(_dumbwaiter_rope)
	_update_dumbwaiter_transform()

func _build_curtains() -> void:
	for stall_index in range(BazaarLayoutScript.CURTAIN_STALLS.size()):
		var stall_def: Dictionary = BazaarLayoutScript.CURTAIN_STALLS[stall_index]
		var stall_id: String = stall_def["id"]
		var stall_pos: Vector3 = stall_def["pos"]
		var stall_size: Vector3 = stall_def["size"]
		var curtain_mat: ShaderMaterial = _materials["curtain_%d" % (stall_index % CURTAIN_COLORS.size())]

		var holder := Node3D.new()
		holder.name = stall_id
		holder.position = stall_pos
		_curtains_root.add_child(holder)

		var header_height := stall_size.y - BazaarLayoutScript.CRAWL_CLEARANCE
		var header_body := StaticBody3D.new()
		header_body.name = "StallFrame"
		header_body.collision_layer = 1
		header_body.collision_mask = 1
		holder.add_child(header_body)

		var header_collider := CollisionShape3D.new()
		var header_box := BoxShape3D.new()
		header_box.size = Vector3(stall_size.x, header_height, stall_size.z)
		header_collider.shape = header_box
		header_collider.position = Vector3(0.0, BazaarLayoutScript.CRAWL_CLEARANCE + header_height * 0.5, 0.0)
		header_body.add_child(header_collider)

		var canopy_mesh := _make_box_mesh(Vector3(stall_size.x + 0.14, 0.20, stall_size.z + 0.14), _materials["wood_dark"])
		canopy_mesh.position = Vector3(0.0, stall_size.y - 0.10, 0.0)
		holder.add_child(canopy_mesh)

		var fascia_mesh := _make_box_mesh(Vector3(stall_size.x - 0.12, 0.24, stall_size.z - 0.60), _materials["wood_light"])
		fascia_mesh.position = Vector3(0.0, BazaarLayoutScript.CRAWL_CLEARANCE + header_height * 0.55, 0.0)
		holder.add_child(fascia_mesh)

		for side_sign in [-1.0, 1.0]:
			var side_wall_collider := CollisionShape3D.new()
			var side_box := BoxShape3D.new()
			side_box.size = Vector3(0.24, stall_size.y, stall_size.z)
			side_wall_collider.shape = side_box
			side_wall_collider.position = Vector3(side_sign * (stall_size.x * 0.5 - 0.12), stall_size.y * 0.5, 0.0)
			header_body.add_child(side_wall_collider)

			var side_panel := _make_box_mesh(Vector3(0.18, stall_size.y, stall_size.z - 0.08), _materials["wood_dark"])
			side_panel.position = Vector3(side_sign * (stall_size.x * 0.5 - 0.09), stall_size.y * 0.5, 0.0)
			holder.add_child(side_panel)

		var panel := QuadMesh.new()
		panel.size = Vector2((stall_size.x - 0.44) * 0.5, stall_size.y - 0.30)
		panel.subdivide_width = 48
		panel.subdivide_depth = 14
		curtain_mat.set_shader_parameter("panel_size", panel.size)
		var rod_height := stall_size.y - 0.25
		var pivots: Array[Node3D] = []
		for facing: float in [-1.0, 1.0]:
			var pivot := Node3D.new()
			pivot.name = "FrontCurtainPivot" if facing < 0.0 else "BackCurtainPivot"
			pivot.position = Vector3(0.0, rod_height, facing * (stall_size.z * 0.5 - 0.04))
			holder.add_child(pivot)
			pivots.append(pivot)
			var rod := _make_cylinder_mesh(0.055, 0.055, stall_size.x - 0.25, _materials["brass"])
			rod.rotation.z = PI * 0.5
			rod.position = pivot.position
			holder.add_child(rod)
			for side: float in [-1.0, 1.0]:
				var drape := MeshInstance3D.new()
				drape.mesh = panel
				drape.material_override = curtain_mat
				drape.position = Vector3(side * panel.size.x * 0.5, -panel.size.y * 0.5, 0.0)
				drape.rotation.y = PI if facing < 0.0 else 0.0
				drape.set_instance_shader_parameter("side", side * facing)
				pivot.add_child(drape)
				var upright := _make_box_mesh(Vector3(0.24, rod_height, 0.24), _materials["wood_light"])
				upright.position = Vector3(side * (stall_size.x * 0.5 - 0.12), rod_height * 0.5, pivot.position.z)
				holder.add_child(upright)
				for course: float in [0.19, rod_height - 0.16]:
					var cuff := _make_box_mesh(Vector3(0.26, 0.12, 0.26), _materials["iron"])
					cuff.position = Vector3(upright.position.x, course, upright.position.z)
					holder.add_child(cuff)

		_curtains[stall_id] = {
			"id": stall_id,
			"pos": stall_pos,
			"size": stall_size,
			"front_pivot": pivots[0],
			"back_pivot": pivots[1],
			"front_timer": 0.0,
			"back_timer": 0.0,
		}

func _build_casks() -> void:
	for cask_def in BazaarLayoutScript.CASK_BARRICADES:
		var cask_id: String = cask_def["id"]
		var cask_pos: Vector3 = cask_def["pos"]
		var cask_size: Vector3 = cask_def["size"]

		var holder := Node3D.new()
		holder.name = cask_id
		holder.position = cask_pos
		_casks_root.add_child(holder)

		var rack_frame := Node3D.new()
		rack_frame.name = "RackFrame"
		holder.add_child(rack_frame)
		for side_sign in [-1.0, 1.0]:
			var upright := _make_box_mesh(Vector3(0.14, cask_size.y + CASK_RAISED_OFFSET_Y, 0.14), _materials["wood_dark"])
			upright.position = Vector3(side_sign * (cask_size.x * 0.5 + 0.14), CASK_RAISED_OFFSET_Y * 0.5, 0.0)
			rack_frame.add_child(upright)
		var lever := _make_box_mesh(Vector3(0.10, 0.65, 0.10), _materials["brass"])
		lever.position = Vector3(cask_size.x * 0.5 + 0.28, -0.25, 0.0)
		lever.rotation_degrees = Vector3(0.0, 0.0, -24.0)
		rack_frame.add_child(lever)

		var obstacle_body := StaticBody3D.new()
		obstacle_body.name = "CaskObstacle"
		obstacle_body.collision_layer = 1
		obstacle_body.collision_mask = 1
		holder.add_child(obstacle_body)

		var collider := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = cask_size
		collider.shape = box_shape
		collider.disabled = true
		obstacle_body.add_child(collider)

		var barrel_group := Node3D.new()
		barrel_group.name = "Barrels"
		barrel_group.position = Vector3(0.0, CASK_RAISED_OFFSET_Y, 0.0)
		holder.add_child(barrel_group)

		for barrel_index in range(2):
			var offset_y := -0.34 if barrel_index == 0 else 0.34
			var barrel := _make_cylinder_mesh(0.42, 0.42, cask_size.x * 0.92, _materials["cask_oak"])
			barrel.position = Vector3(0.0, offset_y, 0.0)
			barrel.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			barrel_group.add_child(barrel)
			for hoop_offset in [-0.46, 0.46]:
				var hoop := _make_cylinder_mesh(0.44, 0.44, 0.09, _materials["iron"])
				hoop.position = Vector3(hoop_offset, offset_y, 0.0)
				hoop.rotation_degrees = Vector3(0.0, 0.0, 90.0)
				barrel_group.add_child(hoop)

		_casks[cask_id] = {
			"id": cask_id,
			"pos": cask_pos,
			"size": cask_size,
			"collider": collider,
			"barrel_group": barrel_group,
			"lever": lever,
			"state": "raised",
			"progress": 0.0,
			"drop_anim": 0.0,
		}

func _step_awnings(delta: float) -> void:
	for awning_id in _awnings:
		var entry: Dictionary = _awnings[awning_id]
		if not entry["collapsed"]:
			continue
		var remaining: float = float(entry["respawn_timer"]) - delta
		entry["respawn_timer"] = maxf(remaining, 0.0)
		if remaining <= 0.0:
			_apply_awning_state(awning_id, false, 0.0, false)
			if _is_online_multiplayer() and _is_authoritative():
				_rpc_apply_awning_state.rpc(awning_id, false, 0.0, false)

func _step_dumbwaiter(delta: float) -> void:
	if not _dumbwaiter_moving:
		return
	_dumbwaiter_travel_elapsed += delta
	var linear_progress := clampf(_dumbwaiter_travel_elapsed / _dumbwaiter_travel_duration, 0.0, 1.0)
	var smooth_progress := smoothstep(0.0, 1.0, linear_progress)
	_dumbwaiter_current_y = lerpf(_dumbwaiter_start_y, _dumbwaiter_target_y, smooth_progress)
	_update_dumbwaiter_transform()
	if linear_progress >= 1.0:
		_dumbwaiter_current_y = _dumbwaiter_target_y
		_dumbwaiter_current_floor = _dumbwaiter_target_floor
		_dumbwaiter_moving = false
		_update_dumbwaiter_transform()
		prop_state_changed.emit()

func _step_curtains(delta: float) -> void:
	for stall_id in _curtains:
		var stall_entry: Dictionary = _curtains[stall_id]
		var changed := false
		var front_timer: float = stall_entry["front_timer"]
		if front_timer > 0.0:
			stall_entry["front_timer"] = maxf(front_timer - delta, 0.0)
			changed = true
		var back_timer: float = stall_entry["back_timer"]
		if back_timer > 0.0:
			stall_entry["back_timer"] = maxf(back_timer - delta, 0.0)
			changed = true
		if changed:
			_update_curtain_angles(stall_entry)

func _step_casks(delta: float) -> void:
	for cask_id in _casks:
		var entry: Dictionary = _casks[cask_id]
		if entry["state"] != "dropped":
			continue
		var drop_anim: float = entry["drop_anim"]
		if drop_anim < 1.0:
			drop_anim = minf(drop_anim + delta * CASK_DROP_ANIM_SPEED, 1.0)
			entry["drop_anim"] = drop_anim
			var barrel_group: Node3D = entry["barrel_group"]
			barrel_group.position.y = lerpf(CASK_RAISED_OFFSET_Y, 0.0, drop_anim * drop_anim)

func _step_snares(delta: float) -> void:
	if _snares.is_empty():
		return
	var expired_indices: Array[int] = []
	for snare_index in range(_snares.size()):
		var snare_entry: Dictionary = _snares[snare_index]
		var remaining: float = float(snare_entry["remaining"]) - delta
		snare_entry["remaining"] = remaining
		if remaining <= 0.0:
			expired_indices.append(snare_index)
	if not expired_indices.is_empty():
		expired_indices.reverse()
		for remove_index in expired_indices:
			var expired_entry: Dictionary = _snares[remove_index]
			var expired_node: Node3D = expired_entry["node"]
			expired_node.queue_free()
			_snares.remove_at(remove_index)
		prop_state_changed.emit()
	_refresh_local_snare_stealth()

func _refresh_local_snare_stealth() -> void:
	if not is_inside_tree() or _snares.is_empty():
		return
	var viewport := get_viewport()
	if viewport == null:
		return
	var active_camera := viewport.get_camera_3d()
	if active_camera == null:
		return
	var state_node := get_node_or_null("/root/GameState")
	var local_is_knight := state_node != null and bool(state_node.call("is_peer_hunter", _local_peer_id()))
	update_snare_visibility(active_camera.global_position, local_is_knight)

func _apply_awning_state(awning_id: String, collapsed: bool, respawn_timer: float, emit_noise: bool) -> void:
	var entry: Dictionary = _awnings[awning_id]
	entry["collapsed"] = collapsed
	entry["respawn_timer"] = respawn_timer if collapsed else 0.0
	var roof_body: StaticBody3D = entry["roof_body"]
	var roof_shape: CollisionShape3D = entry["roof_shape"]
	var rope_mesh: MeshInstance3D = entry["rope_mesh"]
	roof_body.visible = not collapsed
	roof_shape.disabled = collapsed
	rope_mesh.visible = not collapsed
	if emit_noise and collapsed:
		noise_event.emit(entry["pos"], NOISE_COLOR_AWNING, "ТЕНТ!", true)
	prop_state_changed.emit()

func _apply_breakable_state(breakable_id: String, progress: float, broken: bool, emit_noise: bool) -> void:
	var entry: Dictionary = _breakables[breakable_id]
	entry["progress"] = clampf(progress, 0.0, 1.0)
	entry["broken"] = broken
	var collider: CollisionShape3D = entry["collider"]
	var visual: Node3D = entry["visual"]
	collider.disabled = broken
	visual.visible = not broken
	if not broken:
		visual.rotation.z = sin(float(entry["progress"]) * 30.0) * 0.09 * float(entry["progress"])
	else:
		visual.rotation.z = 0.0
		if emit_noise:
			noise_event.emit(entry["pos"], NOISE_COLOR_BREAKABLE, "СЛОМ!", true)
		prop_state_changed.emit()

func _apply_dumbwaiter_crank(start_y: float, target_floor: int, travel_duration: float, fake_crank_perk: bool, decoy_offset: Vector3) -> void:
	_dumbwaiter_start_y = start_y
	_dumbwaiter_current_y = start_y
	_dumbwaiter_target_floor = target_floor
	_dumbwaiter_target_y = BazaarLayoutScript.DUMBWAITER_FLOORS[target_floor]
	_dumbwaiter_travel_elapsed = 0.0
	_dumbwaiter_travel_duration = maxf(travel_duration, 0.25)
	_dumbwaiter_moving = true
	_update_dumbwaiter_transform()
	var cab_world_pos := get_dumbwaiter_position()
	noise_event.emit(cab_world_pos, NOISE_COLOR_DUMBWAITER, "ЛИФТ!", true)
	if fake_crank_perk:
		var decoy_pos := cab_world_pos + decoy_offset
		noise_event.emit(decoy_pos, NOISE_COLOR_DECOY, "ШАГИ!", true)
	prop_state_changed.emit()

func _apply_curtain_brush(stall_id: String, is_back_side: bool) -> void:
	var stall_entry: Dictionary = _curtains[stall_id]
	if is_back_side:
		stall_entry["back_timer"] = CURTAIN_SWAY_DURATION
	else:
		stall_entry["front_timer"] = CURTAIN_SWAY_DURATION
	_update_curtain_angles(stall_entry)
	prop_state_changed.emit()

func _apply_cask_state(cask_id: String, state: String, progress: float, emit_noise: bool) -> void:
	var entry: Dictionary = _casks[cask_id]
	var previous_state: String = entry["state"]
	entry["state"] = state
	entry["progress"] = clampf(progress, 0.0, 1.0)
	var collider: CollisionShape3D = entry["collider"]
	var barrel_group: Node3D = entry["barrel_group"]
	var lever: MeshInstance3D = entry["lever"]
	if state == "raised":
		collider.disabled = true
		barrel_group.visible = true
		barrel_group.position.y = CASK_RAISED_OFFSET_Y
		barrel_group.rotation.z = 0.0
		lever.rotation_degrees.z = -24.0
		entry["drop_anim"] = 0.0
	elif state == "dropped":
		collider.disabled = false
		barrel_group.visible = true
		lever.rotation_degrees.z = 32.0
		if previous_state == "raised":
			entry["drop_anim"] = 0.0
			barrel_group.position.y = CASK_RAISED_OFFSET_Y
			if emit_noise:
				noise_event.emit(entry["pos"], NOISE_COLOR_CASK, "БОЧКИ!", true)
			prop_state_changed.emit()
		else:
			var drop_anim: float = entry["drop_anim"]
			barrel_group.position.y = lerpf(CASK_RAISED_OFFSET_Y, 0.0, drop_anim * drop_anim)
		barrel_group.rotation.z = sin(float(entry["progress"]) * 30.0) * 0.08 * float(entry["progress"])
	else:
		collider.disabled = true
		barrel_group.visible = false
		barrel_group.rotation.z = 0.0
		lever.rotation_degrees.z = 32.0
		entry["drop_anim"] = 1.0
		if emit_noise:
			noise_event.emit(entry["pos"], NOISE_COLOR_BREAKABLE, "СЛОМ!", true)
		prop_state_changed.emit()

func _apply_plant_snare(snare_id: String, owner_peer_id: int, world_pos: Vector3, facing: Vector3, stealth_range: float, remaining: float) -> void:
	while _snares.size() >= MAX_ACTIVE_SNARES:
		var oldest: Dictionary = _snares[0]
		var oldest_node: Node3D = oldest["node"]
		oldest_node.queue_free()
		_snares.remove_at(0)

	var snare_node := _build_snare_visual(snare_id, world_pos, facing)
	_snares_root.add_child(snare_node)
	_snares.append({
		"id": snare_id,
		"owner_peer_id": owner_peer_id,
		"pos": world_pos,
		"facing": facing,
		"stealth_range": stealth_range,
		"remaining": remaining,
		"node": snare_node,
	})
	_refresh_local_snare_stealth()
	prop_state_changed.emit()

func _apply_snare_triggered(snare_id: String, owner_id: int, knight_peer_id: int, snare_pos: Vector3, duration: float) -> void:
	for snare_index in range(_snares.size()):
		var snare_entry: Dictionary = _snares[snare_index]
		if snare_entry["id"] == snare_id:
			var snare_node: Node3D = snare_entry["node"]
			snare_node.queue_free()
			_snares.remove_at(snare_index)
			break
	snare_triggered.emit(owner_id, knight_peer_id, snare_pos, duration)
	noise_event.emit(snare_pos, NOISE_COLOR_SNARE, "ЛИАНА!", true)
	prop_state_changed.emit()

func _build_snare_visual(snare_id: String, world_pos: Vector3, facing: Vector3) -> Node3D:
	var snare_root := Node3D.new()
	snare_root.name = snare_id
	snare_root.position = world_pos

	var span_dir := facing.cross(Vector3.UP).normalized()
	var left_anchor := -span_dir * SNARE_HALF_SPAN
	var right_anchor := span_dir * SNARE_HALF_SPAN

	for peg_anchor in [left_anchor, right_anchor]:
		var peg := _make_cylinder_mesh(0.048, 0.06, 0.42, _materials["wood_dark"])
		peg.position = peg_anchor + Vector3(0.0, 0.21, 0.0)
		snare_root.add_child(peg)
		var peg_ring := _make_cylinder_mesh(0.065, 0.065, 0.06, _materials["vine"])
		peg_ring.position = peg_anchor + Vector3(0.0, 0.28, 0.0)
		snare_root.add_child(peg_ring)

	var strand_upper := _create_segment_cylinder(
		left_anchor + Vector3(0.0, 0.28, 0.0) + facing * 0.03,
		right_anchor + Vector3(0.0, 0.22, 0.0) - facing * 0.03,
		0.032,
		_materials["vine"]
	)
	snare_root.add_child(strand_upper)

	var strand_lower := _create_segment_cylinder(
		left_anchor + Vector3(0.0, 0.22, 0.0) - facing * 0.03,
		right_anchor + Vector3(0.0, 0.28, 0.0) + facing * 0.03,
		0.032,
		_materials["vine"]
	)
	snare_root.add_child(strand_lower)

	for bud_step in [-0.45, 0.0, 0.45]:
		var bud := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.055
		sphere.height = 0.11
		bud.mesh = sphere
		bud.material_override = _materials["vine"]
		bud.position = span_dir * bud_step + Vector3(0.0, 0.25, 0.0)
		snare_root.add_child(bud)

	return snare_root

func _clear_all_snares() -> void:
	for snare_entry in _snares:
		var snare_node: Node3D = snare_entry["node"]
		snare_node.queue_free()
	_snares.clear()

func _update_dumbwaiter_transform() -> void:
	var shaft_pos := BazaarLayoutScript.DUMBWAITER_POS
	_dumbwaiter_cab.position = Vector3(shaft_pos.x, _dumbwaiter_current_y, shaft_pos.z)
	var cab_roof_y := _dumbwaiter_current_y + 1.82
	var rope_length := maxf(_dumbwaiter_top_y - cab_roof_y, 0.1)
	_dumbwaiter_rope.position = Vector3(shaft_pos.x, cab_roof_y + rope_length * 0.5, shaft_pos.z)
	_dumbwaiter_rope.scale = Vector3(1.0, rope_length, 1.0)

func _update_curtain_angles(stall_entry: Dictionary) -> void:
	var front_pivot: Node3D = stall_entry["front_pivot"]
	var back_pivot: Node3D = stall_entry["back_pivot"]
	var front_timer: float = stall_entry["front_timer"]
	var back_timer: float = stall_entry["back_timer"]
	for pivot: Node3D in [front_pivot, back_pivot]:
		var direction := 1.0 if pivot == front_pivot else -1.0
		var angle := _curtain_sway_angle(front_timer if pivot == front_pivot else back_timer, direction)
		pivot.rotation.x = angle * 0.6
		for panel: MeshInstance3D in pivot.get_children():
			panel.set_instance_shader_parameter("brush", angle * direction)

func _curtain_sway_angle(remaining: float, direction_sign: float) -> float:
	if remaining <= 0.0:
		return 0.0
	var normalized := remaining / CURTAIN_SWAY_DURATION
	var elapsed := CURTAIN_SWAY_DURATION - remaining
	return sin(elapsed * 11.0) * CURTAIN_SWAY_ANGLE_RAD * normalized * direction_sign

func _compute_dumbwaiter_duration(from_y: float, target_floor: int) -> float:
	var floor_zero := BazaarLayoutScript.DUMBWAITER_FLOORS[0]
	var floor_one := BazaarLayoutScript.DUMBWAITER_FLOORS[1]
	var floor_two := BazaarLayoutScript.DUMBWAITER_FLOORS[2]
	var current_floor_float := 0.0
	if from_y <= floor_one:
		current_floor_float = clampf((from_y - floor_zero) / maxf(floor_one - floor_zero, 0.1), 0.0, 1.0)
	else:
		current_floor_float = 1.0 + clampf((from_y - floor_one) / maxf(floor_two - floor_one, 0.1), 0.0, 1.0)
	var floor_distance := absf(float(target_floor) - current_floor_float)
	return maxf(floor_distance * DUMBWAITER_FLOOR_TRAVEL_TIME, 0.25)

func _dumbwaiter_prompt(actor_floor: int, suggested_floor: int, is_knight: bool) -> String:
	if _dumbwaiter_moving and is_knight and suggested_floor == actor_floor:
		return "Перехватить лифт [E]"
	if _dumbwaiter_current_floor != actor_floor and suggested_floor == actor_floor:
		return "Вызвать лифт [E]"
	return "Отправить лифт [E]"

func _sanitize_facing(facing: Vector3) -> Vector3:
	var flat := Vector3(facing.x, 0.0, facing.z)
	if flat.length_squared() < 0.0001:
		return Vector3.FORWARD
	return flat.normalized()

func _closest_point_on_box(point: Vector3, center: Vector3, size: Vector3) -> Vector3:
	var half := size * 0.5
	return Vector3(
		clampf(point.x, center.x - half.x, center.x + half.x),
		clampf(point.y, center.y - half.y, center.y + half.y),
		clampf(point.z, center.z - half.z, center.z + half.z)
	)

func _make_box_mesh(size: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	instance.mesh = box
	instance.material_override = material
	return instance

func _make_cylinder_mesh(top_radius: float, bottom_radius: float, height: float, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = top_radius
	cylinder.bottom_radius = bottom_radius
	cylinder.height = height
	cylinder.radial_segments = 12
	instance.mesh = cylinder
	instance.material_override = material
	return instance

func _create_segment_cylinder(start_pos: Vector3, end_pos: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var delta_vec := end_pos - start_pos
	var segment_length := maxf(delta_vec.length(), 0.01)
	var mesh_node := _make_cylinder_mesh(radius, radius, segment_length, material)
	var up_axis := delta_vec / segment_length
	var ref_axis := Vector3.RIGHT if absf(up_axis.dot(Vector3.UP)) > 0.95 else Vector3.UP
	var right_axis := ref_axis.cross(up_axis).normalized()
	var forward_axis := right_axis.cross(up_axis).normalized()
	mesh_node.transform = Transform3D(Basis(right_axis, up_axis, forward_axis), (start_pos + end_pos) * 0.5)
	return mesh_node

func _is_online_multiplayer() -> bool:
	if not is_inside_tree():
		return false
	var state_node := get_node_or_null("/root/GameState")
	if state_node != null and bool(state_node.get("solo_practice_mode")):
		return false
	var active_peer := multiplayer.multiplayer_peer
	return active_peer != null and not active_peer is OfflineMultiplayerPeer

func _is_authoritative() -> bool:
	if not _is_online_multiplayer():
		return true
	return multiplayer.is_server()

func _local_peer_id() -> int:
	if not _is_online_multiplayer():
		return 1
	return multiplayer.get_unique_id()

@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_slash_awning(awning_id: String, actor_peer_id: int) -> void:
	if not _is_authoritative():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	slash_awning_rope(awning_id, sender_id if sender_id != 0 else actor_peer_id)

@rpc("authority", "call_remote", "reliable")
func _rpc_apply_awning_state(awning_id: String, collapsed: bool, respawn_timer: float, emit_noise: bool) -> void:
	_ensure_initialized()
	if _awnings.has(awning_id):
		_apply_awning_state(awning_id, collapsed, respawn_timer, emit_noise)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_damage_breakable(breakable_id: String, delta: float, break_speed_mult: float, actor_peer_id: int) -> void:
	if not _is_authoritative():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	damage_breakable(breakable_id, delta, break_speed_mult, sender_id if sender_id != 0 else actor_peer_id)

@rpc("authority", "call_remote", "reliable")
func _rpc_apply_breakable_state(breakable_id: String, progress: float, broken: bool, emit_noise: bool) -> void:
	_ensure_initialized()
	if _breakables.has(breakable_id):
		_apply_breakable_state(breakable_id, progress, broken, emit_noise)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_crank_dumbwaiter(target_floor: int, actor_peer_id: int, fake_crank_perk: bool) -> void:
	if not _is_authoritative():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	crank_dumbwaiter(target_floor, sender_id if sender_id != 0 else actor_peer_id, fake_crank_perk)

@rpc("authority", "call_remote", "reliable")
func _rpc_apply_dumbwaiter_crank(start_y: float, target_floor: int, travel_duration: float, fake_crank_perk: bool, decoy_offset: Vector3) -> void:
	_ensure_initialized()
	_apply_dumbwaiter_crank(start_y, target_floor, travel_duration, fake_crank_perk, decoy_offset)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_brush_curtain(stall_id: String, is_back_side: bool) -> void:
	if not _is_authoritative():
		return
	brush_curtain(stall_id, is_back_side, false)

@rpc("authority", "call_remote", "reliable")
func _rpc_apply_curtain_brush(stall_id: String, is_back_side: bool) -> void:
	_ensure_initialized()
	if _curtains.has(stall_id):
		_apply_curtain_brush(stall_id, is_back_side)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_drop_cask(cask_id: String, actor_peer_id: int) -> void:
	if not _is_authoritative():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	drop_cask_barricade(cask_id, sender_id if sender_id != 0 else actor_peer_id)

@rpc("authority", "call_remote", "reliable")
func _rpc_apply_cask_state(cask_id: String, state: String, progress: float, emit_noise: bool) -> void:
	_ensure_initialized()
	if _casks.has(cask_id):
		_apply_cask_state(cask_id, state, progress, emit_noise)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_plant_snare(owner_peer_id: int, world_pos: Vector3, facing: Vector3, stealth_range: float) -> void:
	if not _is_authoritative():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	plant_vine_snare(sender_id if sender_id != 0 else owner_peer_id, world_pos, facing, stealth_range)

@rpc("authority", "call_remote", "reliable")
func _rpc_apply_plant_snare(snare_id: String, owner_peer_id: int, world_pos: Vector3, facing: Vector3, stealth_range: float, remaining: float) -> void:
	_ensure_initialized()
	_apply_plant_snare(snare_id, owner_peer_id, world_pos, facing, stealth_range, remaining)

@rpc("any_peer", "call_remote", "reliable")
func _rpc_request_trigger_snare(snare_id: String, knight_peer_id: int, snare_duration_mult: float) -> void:
	if not _is_authoritative():
		return
	for snare_entry in _snares:
		if snare_entry["id"] == snare_id:
			var owner_id: int = snare_entry["owner_peer_id"]
			var snare_pos: Vector3 = snare_entry["pos"]
			var duration := SNARE_BASE_DURATION * maxf(snare_duration_mult, 0.1)
			_apply_snare_triggered(snare_id, owner_id, knight_peer_id, snare_pos, duration)
			if _is_online_multiplayer():
				_rpc_apply_snare_triggered.rpc(snare_id, owner_id, knight_peer_id, snare_pos, duration)
			return

@rpc("authority", "call_remote", "reliable")
func _rpc_apply_snare_triggered(snare_id: String, owner_id: int, knight_peer_id: int, snare_pos: Vector3, duration: float) -> void:
	_ensure_initialized()
	_apply_snare_triggered(snare_id, owner_id, knight_peer_id, snare_pos, duration)

@rpc("authority", "call_remote", "reliable")
func _rpc_apply_sync_snapshot(data: Dictionary) -> void:
	apply_sync_snapshot(data)
