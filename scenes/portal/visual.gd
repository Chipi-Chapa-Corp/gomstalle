class_name PortalVisual
extends Node3D

var age := 0.0
var light := OmniLight3D.new()
var lamps: Array[OmniLight3D] = []
var motes := MultiMeshInstance3D.new()
var crossing: SubViewport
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
	light.position.y = 0.24
	light.light_color = CastleDressing.SPECTRAL
	light.omni_attenuation = 0.84
	light.light_volumetric_fog_energy = 0.6
	add_child(light)
	for side in [-1.0, 1.0]:
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(side * 1.335, -0.39, 0.38)
		lamp.light_color = CastleDressing.AMBER
		lamp.omni_range = 2.85
		lamp.omni_attenuation = 0.72
		gate.add_child(lamp)
		lamps.append(lamp)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = QuadMesh.new()
	batch.instance_count = 32
	batch.custom_aabb = AABB(Vector3(-3.6, -2.0, -3.6), Vector3(7.2, 6.5, 7.2))
	for index in batch.instance_count:
		batch.set_instance_transform(index, Transform3D.IDENTITY)
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://scenes/portal/fireflies.gdshader")
	motes.multimesh = batch
	motes.material_override = glow
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gate.add_child(motes)
	if DisplayServer.get_name() != "headless":
		crossing = preload("res://scenes/portal/crossing.gd").new()
		add_child(crossing)
		sky.set_shader_parameter(&"destination", crossing.get_texture())
		process_priority = 50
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
	if crossing:
		var camera := get_viewport().get_camera_3d()
		if camera:
			crossing.follow(camera, gate)
	var opening := smoothstep(0.0, 1.15, age)
	sky.set_shader_parameter(&"clock", age)
	sky.set_shader_parameter(&"opening", smoothstep(0.24, 1.65, age))
	surface_material.set_shader_parameter(&"clock", age)
	surface_material.set_shader_parameter(&"opening", opening)
	motes.set_instance_shader_parameter(&"clock", age)
	var strike := exp(-abs(age - 1.62) * 5.0)
	light.light_energy = (1.72 + sin(age * 2.2) * 0.21 + 4.1 * strike) * opening
	for lamp in lamps:
		lamp.light_energy = (0.94 + 0.09 * sin(age * 7.7) + 0.64 * strike) * smoothstep(0.83, 1.01, age)
