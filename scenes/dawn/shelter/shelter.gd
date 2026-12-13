extends Node3D

const Sculpt := preload("sculpt.gd")
const PAINT := preload("paint.gdshader")

static var meshes: Dictionary[Vector2i, ArrayMesh] = {}
static var material := ShaderMaterial.new()
var model := MeshInstance3D.new()
var glow: OmniLight3D

static func _static_init() -> void:
	material.shader = PAINT

func setup(kind: int, variant: int) -> void:
	var key := Vector2i(kind, posmod(variant, 4))
	if not meshes.has(key):
		meshes[key] = Sculpt.new().build(key, material)
	model.mesh = meshes[key]
	add_child(model)
	if kind == 0 or kind == 3:
		glow = OmniLight3D.new()
		glow.position = Vector3(0, 1.07, 0 if kind == 0 else 0.94)
		glow.light_color = Color("ffac56")
		glow.light_specular = 0.0
		glow.light_energy = 1.1 if kind == 0 else 0.65
		glow.omni_range = 2.67 if kind == 0 else 2.2
		glow.omni_attenuation = 0.62
		glow.visible = kind == 0
		add_child(glow)

func activate(lit := true) -> void:
	model.set_instance_shader_parameter(&"lit", lit)
	glow.visible = lit
