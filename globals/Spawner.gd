extends Node

@onready var SpawnerNode = MultiplayerSpawner.new()

var _staging_container: Node

var scenes: Dictionary = {
	"player": preload("res://scenes/player/scene.tscn"),
}

func _do_spawn(data: Dictionary) -> Node3D:
	var scene = scenes[data["entity"]]
	var entity = scene.instantiate()
	if data["data"].has("peer_id"):
		entity.name = str(data["data"]["peer_id"])
	if entity.has_method("_on_before_spawn"):
		entity._on_before_spawn(data["data"])
	return entity

func _ready():
	_staging_container = Node.new()
	_staging_container.name = "Staging"
	add_child(_staging_container)
	SpawnerNode.name = "MultiplayerSpawner"
	add_child(SpawnerNode)
	SpawnerNode.spawn_path = _staging_container.get_path()
	SpawnerNode.spawn_function = Callable(self, "_do_spawn")

func spawn_entity(entity_name: StringName, data: Dictionary) -> void:
	SpawnerNode.call_deferred("spawn", {
		"entity": entity_name,
		"data": data,
	})

func set_path(path: NodePath) -> void:
	SpawnerNode.spawn_path = path
	if _staging_container == null or not is_inside_tree():
		return
	var target_container := get_node_or_null(path)
	if target_container == null or target_container == _staging_container:
		return
	for staged_child in _staging_container.get_children():
		staged_child.reparent(target_container, false)

func reset_path() -> void:
	if _staging_container == null:
		return
	SpawnerNode.spawn_path = _staging_container.get_path()
	for staged_child in _staging_container.get_children():
		staged_child.queue_free()