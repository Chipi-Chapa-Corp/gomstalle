extends Node3D

const Shop := preload("res://scenes/dawn/market/shop.gd")
const LookingGlass := preload("res://scenes/dawn/market/looking_glass.gd")
const MirrorOak := preload("res://scenes/dawn/market/mirror_oak.gd")

var browsing: bool:
	get:
		return _mirror.is_processing()
	set(value):
		_mirror.set_process(value)
		if not value:
			_mirror.set_reflecting(false)

var _mirror := LookingGlass.new()


func setup() -> void:
	Shop.new().build(self)
	_mirror.transform = Transform3D(
		Basis.from_euler(Vector3(-0.08, -0.21, -0.039)), Vector3(1.54, 0.733, 0.718)
	)
	var branches := MeshInstance3D.new()
	branches.name = "MirrorOak"
	branches.mesh = MirrorOak.new(_mirror.transform).bake()
	add_child(branches)
	add_child(_mirror)
