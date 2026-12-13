class_name PortalVisual
extends Node3D

var age := 0.0
var light := OmniLight3D.new()
@onready var gate: MeshInstance3D = $Threshold
@onready var surface_material := _local_material($PortalSurface)
@onready var sky := _local_material(gate)

func _local_material(mesh: MeshInstance3D) -> ShaderMaterial:
	var material := mesh.get_active_material(0).duplicate() as ShaderMaterial
	mesh.material_override = material
	return material

func _ready() -> void:
	var support := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(1.0, 0.1, 1.0)
	collision.shape = floor_shape
	collision.position.y = 0.012 - floor_shape.size.y * 0.5
	support.add_child(collision)
	add_child(support)
	gate.scale = Vector3.ONE / 4.2
	gate.position.y = 2.0 / 4.2
	light.position.y = 0.18
	light.light_color = Color("6cf7df")
	light.omni_attenuation = 0.84
	light.light_volumetric_fog_energy = 0.6
	add_child(light)
	var motes := preload("res://scenes/world/fire_dust.gd").new(Vector3(0.9, 0.84, 0.75), 96, Color(0.89, 1.0, 0.68, 0.9))
	motes.position.y = 0.44
	add_child(motes)
	visibility_changed.connect(_visibility_changed)
	_animate()

func face_viewer(direction: Vector3) -> void:
	gate.rotation.y = atan2(direction.x, direction.z)

func set_diameter(diameter: float) -> void:
	scale = Vector3.ONE * diameter
	light.omni_range = diameter * 1.32

func _visibility_changed() -> void:
	if visible:
		age = 0.0
		_animate()

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	age += delta
	_animate()

func _animate() -> void:
	var opening := smoothstep(0.0, 1.15, age)
	sky.set_shader_parameter(&"clock", age)
	sky.set_shader_parameter(&"opening", smoothstep(0.24, 1.65, age))
	surface_material.set_shader_parameter(&"clock", age)
	surface_material.set_shader_parameter(&"opening", opening)
	light.light_energy = (1.22 + sin(age * 2.2) * 0.15 + 3.2 * exp(-abs(age - 1.62) * 5.0)) * opening
