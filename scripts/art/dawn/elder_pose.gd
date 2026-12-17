extends Node3D

func _ready() -> void:
	var elder := preload("res://scenes/dawn/troll/troll.gd").new()
	add_child(elder)
	elder.setup()
	var lantern := preload("res://scenes/dawn/troll/lantern.gd").new()
	elder.add_child(lantern)
	lantern.setup(elder, elder._sides[0].hand)
