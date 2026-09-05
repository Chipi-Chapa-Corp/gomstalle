extends Interactable

@export var mesh: MeshInstance3D
@export var label: Label3D

@export var current_amount: int = 10

var _generated_index: int = -1

func configure_generated(entry_index: int, override_amount: int) -> void:
	_generated_index = entry_index
	if override_amount >= 0:
		current_amount = override_amount
		if is_node_ready():
			label.text = str(current_amount)

func get_outline_target() -> MeshInstance3D:
	return mesh

func get_is_static() -> bool:
	return true

func get_hunter_can_interact() -> bool:
	return false

func _can_interact(_enable: bool, _payload: Dictionary) -> bool:
	return current_amount > 0 and GameState.game_state in [GameState.State.HIDING, GameState.State.STARTED]

func _build_authoritative_payload(enable: bool, metadata: Dictionary, sender_id: int) -> Dictionary:
	var payload := super._build_authoritative_payload(enable, metadata, sender_id)
	payload["amount"] = mini(3, current_amount)
	return payload

func do_interact(_enable: bool, payload: Dictionary) -> void:
	var caller: CharacterBody3D = payload.get("caller")
	if caller == null:
		return
	var amount: int = min(payload.get("amount", 1), current_amount)
	if amount <= 0:
		return
	caller.inventory.apply_add_item(CharacterInventory.InventoryItem.WOOD, amount)
	current_amount -= amount
	if multiplayer.is_server():
		Generator.record_pile_amount(_generated_index, current_amount)
	label.text = str(current_amount)
	if current_amount <= 0:
		get_parent().queue_free()

func _ready():
	super._ready()
	label.text = str(current_amount)
