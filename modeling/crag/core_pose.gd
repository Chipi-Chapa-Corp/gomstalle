extends "res://modeling/crag/pose.gd"

func _ready() -> void:
	super()
	var troll := get_child(0)
	troll._sack.hide()
	troll.get_child(1).hide()
