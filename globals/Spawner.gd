extends Node

@onready var SpawnerNode := MultiplayerSpawner.new()

var scenes: Dictionary[StringName, PackedScene] = {
	"player": preload("res://scenes/player/scene.tscn"),
}

func _do_spawn(data: Dictionary) -> Node3D:
	var entity := scenes[data.entity].instantiate() as Node3D
	if data.entity == &"player":
		var sync := entity.get_node("MultiplayerSynchronizer") as MultiplayerSynchronizer
		sync.replication_interval = 1.0 / 30.0
		var config := sync.replication_config.duplicate() as SceneReplicationConfig
		for property in [^"Label:text", ^"StunEffect:scale", ^"StunEffect:modulate", ^"StunEffect:position"]:
			config.remove_property(property)
		config.property_set_replication_mode(^"Rig:rotation", SceneReplicationConfig.REPLICATION_MODE_ALWAYS)
		sync.replication_config = config
	if data["data"].has("peer_id"):
		entity.name = str(data["data"]["peer_id"])
	if entity.has_method("_on_before_spawn"):
		entity._on_before_spawn(data["data"])
	return entity

func _ready() -> void:
	SpawnerNode.name = "MultiplayerSpawner"
	add_child(SpawnerNode)
	SpawnerNode.spawn_function = _do_spawn

func spawn_entity(entity_name: StringName, data: Dictionary) -> void:
	SpawnerNode.spawn({
		"entity": entity_name,
		"data": data,
	})

func set_path(path: NodePath) -> void:
	SpawnerNode.spawn_path = path
