extends Interactable
class_name RitualStation

signal filled(shrine: Node)

const ARROWS: Array[StringName] = [&"ui_up", &"ui_right", &"ui_down", &"ui_left"]
const STIR := [0, 1, 2, 3, 2, 1, 0, 3]
const PAGE_STARTS := [0, 2, 5, 9]
const PAGES := 3
const PERIOD_MSEC := 3200
const NETWORK_GRACE_MSEC := 100
const ORBITS := 3
const required_amount := 6
const required_amount_per_use := 3

@onready var artwork: RitualArtwork = get_parent()
@onready var kind := artwork.kind
@onready var task_name: String = [tr("Cauldron"), tr("Grimoire"), tr("Orrery")][kind]
@onready var _active_layer := collision_layer

var current_amount := 0
var is_filled := false
var is_active := true
var step := 0
var page := 0
var runes := PackedInt32Array()
var _epoch := 0
var _last_input := 0

var target: float:
	get:
		return 0.23 if step % 2 == 0 else 0.77
var window: float:
	get:
		return 0.15 - step * 0.015
var recalling: bool:
	get:
		return step > PAGE_STARTS[page] and GameState.simulation_msec - _last_input < 1800

func set_active(active: bool) -> void:
	is_active = active
	collision_layer = _active_layer if active and not is_filled else 0
	artwork.visible = active
	artwork.set_process(active)
	artwork.get_node("Base").collision_layer = 1 if active else 0

func notice(enable: bool) -> void:
	artwork.highlight(enable)

func interaction_prompt() -> String:
	if is_filled:
		return tr("Complete")
	if current_amount == 0:
		return tr("E  ·  Offer 3 embers")
	return skill_prompt()

func skill_prompt() -> String:
	match kind:
		RitualArtwork.Kind.CAULDRON:
			return tr("Drag clockwise or use arrow keys") if step < 4 else tr("Reverse  ·  Drag or use arrow keys")
		RitualArtwork.Kind.GRIMOIRE:
			return tr("Arrow keys  ·  Repeat from memory") if recalling else tr("Memorize the arrows, then repeat")
		_:
			return tr("Press the arrow as the star crosses gold")

func next_move(grace_msec := 0) -> StringName:
	if not is_active or current_amount == 0 or is_filled:
		return &""
	match kind:
		RitualArtwork.Kind.CAULDRON:
			return ARROWS[STIR[step]]
		RitualArtwork.Kind.GRIMOIRE:
			return ARROWS[runes[step]]
		_:
			if absf(alignment() - target) > window and absf(alignment(grace_msec) - target) > window:
				return &""
			return &"ui_left" if target < 0.5 else &"ui_right"

func alignment(ago_msec := 0) -> float:
	var phase := float((GameState.simulation_msec - _epoch - ago_msec) % PERIOD_MSEC) / PERIOD_MSEC
	return 0.5 - 0.5 * cos(TAU * phase)

func interact_for_player(player: CharacterBody3D, enable: bool) -> void:
	if current_amount == 0:
		super.interact_for_player(player, enable)
		return
	var action := next_move()
	if multiplayer.is_server() and player.is_bot and action != &"":
		_execute_player_request(player, enable, {"arrow": ARROWS.find(action), "step": step})

func can_player_interact(player: CharacterBody3D, enable: bool) -> bool:
	return enable and is_active and not is_filled and player.item == null \
		and GameState.game_state in [GameState.State.HIDING, GameState.State.STARTED] \
		and super.can_player_interact(player, enable)

func _can_interact(_enable: bool, payload: Dictionary) -> bool:
	var caller := resolve_player(payload.peer_id)
	if payload.offer:
		return current_amount == 0 and caller.inventory.has_item(CharacterInventory.InventoryItem.WOOD, required_amount_per_use)
	if current_amount == 0 or not payload.valid:
		return false
	var feet := caller.global_position
	var floor_ray := PhysicsRayQueryParameters3D.create(feet + Vector3.UP * 0.15, feet + Vector3.DOWN * 0.24, 1, [caller.get_rid()])
	return not caller.get_world_3d().direct_space_state.intersect_ray(floor_ray).is_empty()

func _build_authoritative_payload(_enable: bool, metadata: Dictionary, sender_id: int) -> Dictionary:
	var payload := {"peer_id": sender_id, "offer": metadata.is_empty()}
	if payload.offer:
		if kind == RitualArtwork.Kind.GRIMOIRE:
			var spell := PackedInt32Array()
			var direction := randi_range(0, 3)
			for index in PAGE_STARTS.back():
				direction = (direction + randi_range(1, 3)) % 4
				spell.append(direction)
			payload.runes = spell
	else:
		payload.valid = metadata.get("step") is int and metadata.step == step \
			and metadata.get("arrow") is int and metadata.arrow >= 0 and metadata.arrow < ARROWS.size()
		payload.hit = payload.valid and ARROWS[metadata.arrow] == next_move(NETWORK_GRACE_MSEC if sender_id > 1 else 0)
		if kind == RitualArtwork.Kind.ORRERY and not payload.hit:
			payload.bounce = PERIOD_MSEC - (GameState.simulation_msec - _epoch) % PERIOD_MSEC
	return payload

func do_interact(_enable: bool, payload: Dictionary) -> void:
	var caller: CharacterBody3D = payload.caller
	_last_input = GameState.simulation_msec
	if multiplayer.is_server():
		_next_interaction_time[payload.peer_id] = _last_input + (300 if kind == RitualArtwork.Kind.ORRERY else 85)
	if payload.offer:
		if multiplayer.is_server():
			caller.inventory.remove_item(CharacterInventory.InventoryItem.WOOD, required_amount_per_use)
		current_amount = required_amount_per_use
		_epoch = _last_input
		if kind == RitualArtwork.Kind.GRIMOIRE:
			runes = payload.runes
		CastleAudio.play_at(&"deposit", global_position)
	elif payload.hit:
		step += 1
		if kind == RitualArtwork.Kind.GRIMOIRE and step == PAGE_STARTS[page + 1]:
			page += 1
		CastleAudio.play_at(&"click", global_position)
	elif kind == RitualArtwork.Kind.GRIMOIRE:
		step = PAGE_STARTS[page]
	elif kind == RitualArtwork.Kind.ORRERY:
		_epoch = _last_input - payload.bounce
	var total: int = [STIR.size(), PAGE_STARTS.back(), ORBITS][kind]
	is_filled = step == total
	if is_filled:
		current_amount = required_amount
	if caller != null:
		caller.interactions.focus_task(self, not payload.offer)
	artwork.react(float(step) / total, not payload.offer and not payload.hit, caller)
	if is_filled:
		collision_layer = 0
		CastleAudio.play_at(&"shrine", global_position)
		filled.emit(self)
