extends Interactable
class_name RitualStation

signal filled(shrine: Node)

const BREW_MSEC := 1800
const PAGES := 3
const PERIOD_MSEC := 2400
const required_amount := 6
const required_amount_per_use := 3

@onready var artwork: RitualArtwork = get_parent()
@onready var kind := artwork.kind
@onready var task_name: String = [tr("Cauldron"), tr("Grimoire"), tr("Orrery")][kind]
@onready var _active_layer := collision_layer

var current_amount := 0
var is_filled := false
var is_active := true
var _primed_at := 0
var _last_stir: Dictionary[int, int] = {}
var _work := 0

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
		return tr("E  ·  Offer 3 wood")
	return tr("%s   or   E  ·  Offer 3 wood") % skill_prompt()

func skill_prompt() -> String:
	match kind:
		RitualArtwork.Kind.CAULDRON:
			return tr("Hold F  ·  Brew")
		RitualArtwork.Kind.GRIMOIRE:
			return tr("Tap F  ·  Turn page  %d/%d") % [_work, PAGES]
		_:
			return tr("F  ·  Align in gold")

func skill_requested() -> bool:
	if current_amount == 0 or is_filled:
		return false
	if kind == RitualArtwork.Kind.CAULDRON:
		return Input.is_action_pressed("skill_1")
	return Input.is_action_just_pressed("skill_1")

func alignment() -> float:
	var phase := float((GameState.simulation_msec - _primed_at) % PERIOD_MSEC) / PERIOD_MSEC
	return 0.5 - 0.5 * cos(TAU * phase)

func can_player_interact(player: CharacterBody3D, enable: bool) -> bool:
	return enable and is_active and not is_filled and player.item == null \
		and GameState.game_state in [GameState.State.HIDING, GameState.State.STARTED] \
		and super.can_player_interact(player, enable)

func _can_interact(_enable: bool, payload: Dictionary) -> bool:
	var caller := resolve_player(payload.peer_id)
	if not payload.ritual:
		return caller.inventory.has_item(CharacterInventory.InventoryItem.WOOD, required_amount_per_use)
	if current_amount == 0:
		return false
	var feet := caller.global_position
	var floor_ray := PhysicsRayQueryParameters3D.create(feet + Vector3.UP * 0.15, feet + Vector3.DOWN * 0.24, 1, [caller.get_rid()])
	return not caller.get_world_3d().direct_space_state.intersect_ray(floor_ray).is_empty()

func _build_authoritative_payload(_enable: bool, metadata: Dictionary, sender_id: int) -> Dictionary:
	var payload := {"peer_id": sender_id, "ritual": metadata.has("ritual")}
	if not payload.ritual:
		return payload
	var now := GameState.simulation_msec
	match kind:
		RitualArtwork.Kind.CAULDRON:
			var elapsed := now - int(_last_stir.get(sender_id, now))
			payload.work = _work + (mini(elapsed, 400) if elapsed <= 700 else 0)
		RitualArtwork.Kind.GRIMOIRE:
			payload.work = _work + 1
		RitualArtwork.Kind.ORRERY:
			payload.work = int(absf(alignment() - 0.5) <= 0.28)
	return payload

func do_interact(_enable: bool, payload: Dictionary) -> void:
	var caller: CharacterBody3D = payload.caller
	var progress := 0.0
	if payload.ritual:
		_work = payload.work
		match kind:
			RitualArtwork.Kind.CAULDRON:
				_last_stir[payload.peer_id] = GameState.simulation_msec
				progress = float(_work) / BREW_MSEC
			RitualArtwork.Kind.GRIMOIRE:
				progress = float(_work) / PAGES
			RitualArtwork.Kind.ORRERY:
				progress = float(_work)
		if progress >= 1.0:
			current_amount = required_amount
		CastleAudio.play_at(&"click", global_position)
	else:
		if multiplayer.is_server():
			caller.inventory.remove_item(CharacterInventory.InventoryItem.WOOD, required_amount_per_use)
		current_amount += required_amount_per_use
		_primed_at = GameState.simulation_msec
		CastleAudio.play_at(&"fuel", global_position)
	is_filled = current_amount == required_amount
	if caller != null:
		caller.interactions.focus_task(self, payload.ritual)
	artwork.react(progress, payload.ritual, caller)
	if is_filled:
		collision_layer = 0
		CastleAudio.play_at(&"shrine", global_position)
		filled.emit(self)
