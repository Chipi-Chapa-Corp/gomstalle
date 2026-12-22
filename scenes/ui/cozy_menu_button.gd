extends Button
class_name CozyMenuButton

const GLOW_SHADER := preload("res://theme/shaders/hover_candle_glow.gdshader")

@export var hover_nudge_px: float = 8.0
@export var spark_color: Color = Color(0.98, 0.81, 0.44, 1.0)

var _glow_rect: ColorRect
var _glow_material: ShaderMaterial
var _hover_weight: float = 0.0
var _hover_tween: Tween
var _elapsed: float = 0.0

func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	if theme_type_variation == &"DangerButton":
		spark_color = Color(0.95, 0.56, 0.48, 1.0)
	_glow_material = ShaderMaterial.new()
	_glow_material.shader = GLOW_SHADER
	_glow_material.set_shader_parameter("glow_color", spark_color)
	_glow_material.set_shader_parameter("strength", 0.0)
	_glow_rect = ColorRect.new()
	_glow_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow_rect.show_behind_parent = true
	_glow_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glow_rect.offset_left = -26.0
	_glow_rect.offset_top = -10.0
	_glow_rect.offset_right = 28.0
	_glow_rect.offset_bottom = 10.0
	_glow_rect.material = _glow_material
	add_child(_glow_rect)
	mouse_entered.connect(_on_highlight_entered)
	mouse_exited.connect(_on_highlight_exited)
	focus_entered.connect(_on_highlight_entered)
	focus_exited.connect(_on_highlight_exited)

func _process(delta: float) -> void:
	if _hover_weight > 0.01:
		_elapsed += delta
		queue_redraw()

func _draw() -> void:
	if _hover_weight <= 0.01:
		return
	var pulse := 0.88 + 0.12 * sin(_elapsed * 4.5)
	var center := Vector2(-14.0, size.y * 0.5 + 1.0)
	var halo_color := Color(spark_color.r, spark_color.g, spark_color.b, _hover_weight * 0.24 * pulse)
	var core_color := Color(1.0, 0.94, 0.78, _hover_weight * 0.92 * pulse)
	draw_circle(center, 7.5 * _hover_weight, halo_color)
	var half := 3.6 * _hover_weight
	var diamond := PackedVector2Array([
		center + Vector2(0.0, -half),
		center + Vector2(half, 0.0),
		center + Vector2(0.0, half),
		center + Vector2(-half, 0.0),
	])
	draw_colored_polygon(diamond, core_color)

func _on_highlight_entered() -> void:
	if disabled:
		return
	_animate_state(true)

func _on_highlight_exited() -> void:
	_animate_state(false)

func _animate_state(active: bool) -> void:
	if _hover_tween != null:
		_hover_tween.kill()
	_hover_tween = create_tween().set_parallel(true)
	var target_x := hover_nudge_px if active else 0.0
	var target_weight := 1.0 if active else 0.0
	_hover_tween.tween_property(self, "position:x", target_x, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_hover_tween.tween_method(_set_hover_weight, _hover_weight, target_weight, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _set_hover_weight(value: float) -> void:
	_hover_weight = value
	_glow_material.set_shader_parameter("strength", value)
	queue_redraw()
