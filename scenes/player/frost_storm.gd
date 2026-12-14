extends RefCounted

const STORM_DURATION := 1.92
const RIME := preload("res://scenes/player/frost_rime.gdshader")
const CRYSTAL := preload("res://scenes/player/frost_crystal.gdshader")
const WIND := preload("res://scenes/player/frost_wind.gdshader")
const SNOW := preload("res://scenes/player/frost_snow.gdshader")
const VEINS := preload("res://scenes/player/frost_veins.png")

static func _static_init() -> void:
	if DisplayServer.get_name() != "headless":
		for shader: Shader in [RIME, CRYSTAL, WIND, SNOW]:
			shader.get_rid()

static func cast(parent: Node3D, origin: Vector3, direction: Vector3, length: float) -> void:
	if length <= 0.0:
		return
	var storm := Node3D.new()
	storm.name = "Icefall"
	storm.top_level = true
	parent.add_child(storm)
	storm.global_transform = Transform3D(Basis.looking_at(direction, Vector3.UP, true), origin)
	_animate(storm, length, STORM_DURATION)

static func chill(target: CharacterBody3D, duration: float) -> void:
	var aura := Node3D.new()
	aura.name = "Chill"
	target.add_child(aura)
	_animate(aura, 0.0, duration)

static func _animate(root: Node3D, reach: float, duration: float) -> void:
	var attached := reach == 0.0
	var volume := BoxMesh.new()
	volume.size = Vector3(1.38, 2.4, 1.38) if attached else Vector3(3.2, 3.0, reach)
	var projection := MeshInstance3D.new()
	projection.mesh = volume
	projection.position = Vector3(0, 0.85, reach * 0.5)
	root.add_child(projection)
	var prism := CylinderMesh.new()
	prism.radial_segments = 5
	prism.rings = 2
	prism.cap_top = false
	prism.cap_bottom = false
	var stream := PlaneMesh.new()
	stream.subdivide_width = 40
	var shards := _batch(root, prism, 15 if attached else ceili(reach * 2.0) * 7)
	var gusts := _batch(root, stream, 3 if attached else 7)
	var flakes := _batch(root, QuadMesh.new(), 48 if attached else ceili(reach * 34.0))
	var timeline := root.create_tween().set_parallel()
	GameState.state_changed.connect(root.queue_free.unbind(1))
	if not attached:
		var light := OmniLight3D.new()
		light.light_bake_mode = Light3D.BAKE_DISABLED
		light.light_color = Color("64cbff")
		light.omni_range = minf(3.2, reach)
		light.light_energy = 0.0
		light.position.y = 1.1
		root.add_child(light)
		timeline.tween_property(light, ^"position:z", reach * 0.81, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		timeline.tween_property(light, ^"light_energy", 2.7, 0.42)
		timeline.tween_property(light, ^"light_energy", 0.0, 0.51).from(2.7).set_delay(0.42)
	var shaders: Dictionary[GeometryInstance3D, Shader] = {projection: RIME, shards: CRYSTAL, gusts: WIND, flakes: SNOW}
	for layer in shaders:
		var material := ShaderMaterial.new()
		material.shader = shaders[layer]
		material.set_shader_parameter(&"age", 0.0)
		material.set_shader_parameter(&"reach", reach)
		material.set_shader_parameter(&"duration", duration)
		if layer == projection:
			material.set_shader_parameter(&"veins", VEINS)
			material.render_priority = -1
		else:
			layer.custom_aabb = AABB(-volume.size * 0.5 + projection.position, volume.size).grow(0.45)
		layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		layer.material_override = material
		timeline.tween_property(material, ^"shader_parameter/age", duration, duration)
	timeline.chain().tween_callback(root.queue_free)

static func _batch(root: Node3D, mesh: Mesh, count: int) -> MultiMeshInstance3D:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = count
	for index in count:
		batch.set_instance_transform(index, Transform3D.IDENTITY)
	var layer := MultiMeshInstance3D.new()
	layer.multimesh = batch
	root.add_child(layer)
	return layer
