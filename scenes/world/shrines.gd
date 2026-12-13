extends Node
class_name WorldShrineUtils

var world: Node3D
var shrine_nodes: Array[Node] = []
var shrine_total := 0
var shrine_filled := 0
var active_paths: Array[NodePath] = []

func _init(node: Node3D) -> void:
	world = node

func register_shrines() -> void:
	shrine_nodes = world.get_tree().get_nodes_in_group("shrine")
	shrine_total = shrine_nodes.size()
	shrine_filled = 0
	for shrine in shrine_nodes:
		if shrine.has_signal("filled") and not shrine.is_connected("filled", _on_shrine_filled):
			shrine.connect("filled", _on_shrine_filled)

func choose_active_shrines() -> void:
	var selected: Array[NodePath] = []
	for kind in RitualArtwork.Kind.values():
		var candidates := shrine_nodes.filter(func(station: RitualStation) -> bool: return station.kind == kind)
		selected.append(candidates.pick_random().get_path())
	configure_active_shrines(selected)

func configure_active_shrines(paths: Array[NodePath]) -> void:
	active_paths = paths.duplicate()
	shrine_total = paths.size()
	shrine_filled = 0
	for shrine in shrine_nodes:
		shrine.set_active(paths.has(shrine.get_path()))
	if world.multiplayer.is_server():
		GameState.set_shrine_progress(0, shrine_total)

func cleanup() -> void:
	for shrine in shrine_nodes:
		if is_instance_valid(shrine) and shrine.has_signal("filled"):
			if shrine.is_connected("filled", _on_shrine_filled):
				shrine.disconnect("filled", _on_shrine_filled)

func get_shrine_amounts() -> PackedInt32Array:
	var amounts := PackedInt32Array()
	amounts.resize(shrine_nodes.size())
	var has_progress := false
	for index in shrine_nodes.size():
		var shrine := shrine_nodes[index]
		if is_instance_valid(shrine):
			amounts[index] = shrine.current_amount
			if shrine.current_amount > 0:
				has_progress = true
		else:
			amounts[index] = -1
			has_progress = true
	return amounts if has_progress else PackedInt32Array()

func apply_shrine_amounts(amounts: PackedInt32Array) -> void:
	var count := mini(amounts.size(), shrine_nodes.size())
	for index in count:
		var shrine := shrine_nodes[index]
		if not is_instance_valid(shrine):
			continue
		var amount := amounts[index]
		if amount < 0:
			shrine.apply_synced_amount(shrine.required_amount)
		elif amount > 0:
			shrine.apply_synced_amount(amount)

func _on_shrine_filled(_shrine: Node) -> void:
	shrine_filled += 1
	if world.multiplayer.is_server():
		GameState.set_shrine_progress(shrine_filled, shrine_total)
	if shrine_filled != shrine_total:
		return
	if world.multiplayer.is_server():
		world.portal_utils.trigger_portal()
