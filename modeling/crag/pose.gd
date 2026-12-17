extends Node3D

func _ready() -> void:
	var troll := preload("res://scenes/dawn/troll/troll.gd").new()
	troll.kind = troll.Abilities.CRAG
	add_child(troll)
	troll.setup()
	var lamp := preload("res://scenes/dawn/troll/lantern.gd").new()
	troll.add_child(lamp)
	lamp.setup(troll, troll._sides[0].hand)
