extends CompositorEffect

const SHADER := preload("painter.glsl")

var cold := Color(0.1, 0.34, 0.74)
var warm := Color(1.0, 0.4, 0.09)
var unify := 0.16
var brush := 5.0
var focus := 7.0
var exposure := 1.0
var _device := RenderingServer.get_rendering_device()
var _program: RID
var _pipeline: RID
var _sampler: RID

func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	_program = _device.shader_create_from_spirv(SHADER.get_spirv())
	_pipeline = _device.compute_pipeline_create(_program)
	var filter := RDSamplerState.new()
	filter.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	filter.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	_sampler = _device.sampler_create(filter)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_device.free_rid(_sampler)
		_device.free_rid(_program)

func _render_callback(_type: int, data: RenderData) -> void:
	var buffers: RenderSceneBuffersRD = data.get_render_scene_buffers()
	var size := buffers.get_internal_size()
	if not buffers.has_texture(&"painter", &"photo"):
		var usage := RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT
		buffers.create_texture(&"painter", &"photo", RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, usage, RenderingDevice.TEXTURE_SAMPLES_1, size, 1, 1, true, false)
	var photo := buffers.get_texture(&"painter", &"photo")
	var canvas := buffers.get_color_layer(0)
	var depth := buffers.get_depth_layer(0)
	var near: float = data.get_render_scene_data().get_cam_projection().get_z_near()
	_pass(photo, canvas, depth, size, near, 0.0)
	_pass(canvas, photo, depth, size, near, 1.0)

func _pass(target: RID, source: RID, depth: RID, size: Vector2i, near: float, grading: float) -> void:
	var params := PackedFloat32Array([
		cold.r, cold.g, cold.b, 0.0, warm.r, warm.g, warm.b, 0.0,
		size.x, size.y, near, exposure, unify, brush, focus, grading]).to_byte_array()
	var uniforms := UniformSetCacheRD.get_cache(_program, 0, [_image(0, target), _texture(1, source), _texture(2, depth)])
	var list := _device.compute_list_begin()
	_device.compute_list_bind_compute_pipeline(list, _pipeline)
	_device.compute_list_bind_uniform_set(list, uniforms, 0)
	_device.compute_list_set_push_constant(list, params, params.size())
	_device.compute_list_dispatch(list, ceili(size.x / 8.0), ceili(size.y / 8.0), 1)
	_device.compute_list_end()

func _image(binding: int, texture: RID) -> RDUniform:
	var uniform := RDUniform.new()
	uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	uniform.binding = binding
	uniform.add_id(texture)
	return uniform

func _texture(binding: int, texture: RID) -> RDUniform:
	var uniform := RDUniform.new()
	uniform.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	uniform.binding = binding
	uniform.add_id(_sampler)
	uniform.add_id(texture)
	return uniform
