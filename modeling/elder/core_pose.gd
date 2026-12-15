extends "res://scripts/art/dawn/elder_pose.gd"

const Elder := preload("res://scenes/dawn/troll/troll.gd")

func _ready() -> void:
	super()
	var elder := get_child(0) as Elder
	elder._sack.hide()
	elder.get_child(1).hide()
