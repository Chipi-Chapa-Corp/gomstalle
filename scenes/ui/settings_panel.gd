class_name SettingsPanel
extends VBoxContainer

const COLOR_SURFACE := Color("172438")
const COLOR_HOVER := Color("243a56")
const COLOR_GOLD := Color("ffc773")
const COLOR_BORDER := Color("54728f")
const COLOR_TEXT := Color("fff2d9")
const COLOR_BARK := Color("2c1609")

var _choice_groups: Dictionary = {}
var _sliders: Dictionary = {}

func _ready() -> void:
	theme = StorybookTheme.shared
	add_theme_constant_override("separation", 12)
	_add_choices("Графика", ["Быстрая", "Баланс", "Красивая"], &"quality")
	_add_choices("Экран", ["Окно", "Полный"], &"fullscreen")
	_add_choices("Интерфейс", ["Обычный", "Крупный"], &"large_interface")
	_add_choices("Камера", ["Живая", "Плавная"], &"calm_camera")
	_add_slider("Мышь", 0.3, 2.0, &"look_speed")
	_add_slider("Звук", 0.0, 1.0, &"master_volume")
	refresh()

func refresh() -> void:
	for prop: StringName in _choice_groups:
		var current := int(Settings.get(prop))
		var buttons: Array = _choice_groups[prop]
		for index in buttons.size():
			_style_choice(buttons[index] as Button, index == current)
	for prop: StringName in _sliders:
		var slider := _sliders[prop] as HSlider
		slider.set_value_no_signal(float(Settings.get(prop)))

func _add_choices(caption: String, answers: Array[String], property: StringName) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	row.add_child(_make_label(caption))
	var pill_row := HBoxContainer.new()
	pill_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pill_row.add_theme_constant_override("separation", 6)
	row.add_child(pill_row)
	var buttons: Array = []
	for index in answers.size():
		var button := Button.new()
		button.text = answers[index]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(0.0, 34.0)
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(func() -> void:
			_store(property, type_convert(index, typeof(Settings.get(property))))
			for other_idx in buttons.size():
				_style_choice(buttons[other_idx] as Button, other_idx == index)
		)
		pill_row.add_child(button)
		buttons.append(button)
	_choice_groups[property] = buttons

func _add_slider(caption: String, low: float, high: float, property: StringName) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	row.add_child(_make_label(caption))
	var slider := HSlider.new()
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(180.0, 30.0)
	slider.min_value = low
	slider.max_value = high
	slider.step = (high - low) / 20.0
	slider.value = float(Settings.get(property))
	slider.value_changed.connect(func(value: float) -> void:
		_store(property, value)
	)
	row.add_child(slider)
	_sliders[property] = slider

func _make_label(caption: String) -> Label:
	var label := Label.new()
	label.text = caption
	label.custom_minimum_size = Vector2(104.0, 32.0)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", StorybookTheme.strong_font())
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", COLOR_TEXT)
	return label

func _style_choice(button: Button, selected: bool) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = COLOR_GOLD if selected else COLOR_SURFACE
	normal.border_color = COLOR_GOLD if selected else COLOR_BORDER
	normal.set_border_width_all(2 if selected else 1)
	normal.set_corner_radius_all(10)
	normal.content_margin_left = 10.0
	normal.content_margin_right = 10.0
	normal.content_margin_top = 4.0
	normal.content_margin_bottom = 4.0
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = COLOR_GOLD.lightened(0.1) if selected else COLOR_HOVER
	hover.border_color = COLOR_GOLD
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", normal)
	button.add_theme_font_override("font", StorybookTheme.strong_font())
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", COLOR_BARK if selected else COLOR_TEXT)
	button.add_theme_color_override("font_hover_color", COLOR_BARK if selected else COLOR_GOLD)

func _store(property: StringName, value: Variant) -> void:
	Settings.set(property, value)
	Settings.apply()
	Settings.save()
