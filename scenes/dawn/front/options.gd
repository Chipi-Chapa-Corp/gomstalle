extends Control

const Choice := preload("choice.gd")
const ROW := 58
const LABEL := 132
const FIELD := 284
const TALL := 40

func _ready() -> void:
	_choices(0, "Graphics", ["Fast", "Balanced", "Pretty"], &"quality")
	_choices(1, "Screen", ["Window", "Full screen"], &"fullscreen")
	_choices(2, "Text", ["Normal", "Large"], &"large_interface")
	_choices(3, "Camera", ["Lively", "Calm"], &"calm_camera")
	_slider(4, "Mouse", 0.3, 2.0, &"look_speed")
	_slider(5, "Sound", 0.0, 1.0, &"master_volume")

func _label(row: int, caption: String) -> void:
	var label := Label.new()
	label.theme_type_variation = &"Strong"
	label.text = caption
	label.position = Vector2(0, row * ROW)
	label.size = Vector2(LABEL, TALL)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(label)

func _choices(row: int, caption: String, answers: Array[String], property: StringName) -> void:
	_label(row, caption)
	var buttons: Array[Choice] = []
	var width := (FIELD - 6.0 * (answers.size() - 1)) / answers.size()
	for index in answers.size():
		var button := Choice.new()
		button.kind = Choice.Kind.OPTION
		button.glyph = Choice.Icon.NONE
		button.caption = tr(answers[index])
		button.accessibility_name = "%s: %s" % [tr(caption), button.caption]
		button.selected = index == int(Settings.get(property))
		button.position = Vector2(LABEL + index * (width + 6.0), row * ROW)
		button.size = Vector2(width, TALL)
		button.pressed.connect(func() -> void:
			_store(property, type_convert(index, typeof(Settings.get(property))))
			for other in buttons.size():
				buttons[other].selected = other == index)
		buttons.append(button)
		add_child(button)

func _slider(row: int, caption: String, low: float, high: float, property: StringName) -> void:
	_label(row, caption)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = (high - low) / 20.0
	slider.value = Settings.get(property)
	slider.accessibility_name = tr(caption)
	slider.position = Vector2(LABEL, row * ROW)
	slider.size = Vector2(FIELD, TALL)
	slider.value_changed.connect(func(value: float) -> void: _store(property, value))
	add_child(slider)

func _store(property: StringName, value: Variant) -> void:
	Settings.set(property, value)
	Settings.apply()
	Settings.save()
