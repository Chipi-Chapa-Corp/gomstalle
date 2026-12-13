extends Interactable

const HOLD_MSEC := 950
const HEARTBEAT_MSEC := 100
const TIMEOUT_MSEC := 350

var current_amount := 1
var participant: CharacterBody3D
var hand_position := Vector3.ZERO
var progress: float:
	get:
		return clampf(float(GameState.simulation_msec - _started) / HOLD_MSEC, 0.0, 1.0) if participant != null else 0.0

var _started := 0
var _last_held := 0
var _next_send := 0
var _owner_id := 0
@onready var _capacity := current_amount
@onready var _active_layer := collision_layer

func _ready() -> void:
	set_physics_process(false)

@rpc("authority", "call_local", "reliable")
func rekindle() -> void:
	current_amount = _capacity
	collision_layer = _active_layer
	get_parent().ignite()

func notice(enable: bool) -> void:
	get_parent().highlight(enable)
	if not enable and _next_send != 0:
		interact(false, {})
		_next_send = 0

func interaction_prompt() -> String:
	if participant != null:
		return tr("Drawing embers  ·  %d%%") % floori(progress * 100)
	return tr("Hold E  ·  Draw 1 ember") if current_amount == 1 else tr("Hold E  ·  Draw 2 embers")

func siphon(player: CharacterBody3D, held: bool) -> void:
	if player.is_bot:
		interact_for_player(player, held)
		return
	var now := GameState.simulation_msec
	if held and now >= _next_send or not held and _next_send != 0:
		interact(held, {})
		_next_send = now + HEARTBEAT_MSEC if held else 0

func can_player_interact(player: CharacterBody3D, enable: bool) -> bool:
	return enable and current_amount > 0 and player.item == null and (_owner_id == 0 or _owner_id == player.peer_id) \
		and GameState.game_state in [GameState.State.HIDING, GameState.State.STARTED] \
		and super.can_player_interact(player, enable)

func _execute_player_request(player: CharacterBody3D, enable: bool, _metadata: Dictionary) -> void:
	var now := GameState.simulation_msec
	if _owner_id != 0 and (now - _last_held > TIMEOUT_MSEC or not enable and _owner_id == player.peer_id):
		_finish(false)
	if not can_player_interact(player, enable) or is_instance_valid(player.task_focus) and player.task_focus != self:
		return
	_last_held = now
	if _owner_id == 0:
		_execute_interaction.rpc(true, {"peer_id": player.peer_id})
	elif now - _started >= HOLD_MSEC:
		_finish(true)

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(participant) or GameState.simulation_msec - _last_held > TIMEOUT_MSEC \
			or participant.task_focus != self or not can_player_interact(participant, true):
		_finish(false)

func _finish(success: bool) -> void:
	_execute_interaction.rpc(false, {"peer_id": _owner_id, "amount": current_amount if success else 0})

func do_interact(enable: bool, payload: Dictionary) -> void:
	if enable:
		participant = payload.caller
		_owner_id = payload.peer_id
		_started = GameState.simulation_msec
		set_physics_process(multiplayer.is_server())
		if participant != null:
			participant.task_focus = self
			hand_position = participant.global_position + Vector3.UP * 1.18
		return
	set_physics_process(false)
	if is_instance_valid(participant) and participant.task_focus == self:
		participant.task_focus = null
	participant = null
	_owner_id = 0
	if payload.amount > 0:
		current_amount = 0
		collision_layer = 0
		get_parent().extinguish()
		if multiplayer.is_server():
			payload.caller.inventory.add_item(CharacterInventory.InventoryItem.WOOD, payload.amount)
