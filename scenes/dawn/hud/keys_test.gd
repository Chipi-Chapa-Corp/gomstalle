extends SceneTree

const Keys := preload("keys.gd")
const ACTIONS: Array[StringName] = [&"interact", &"run", &"crouch", &"attack", &"jump", &"skill_1", &"plant_vine", &"menu", &"zoom"]
const STEERING: Array[StringName] = [&"move_left", &"move_right", &"move_forward", &"move_backward", &"look_left", &"look_right", &"look_up", &"look_down"]

var _failures := 0

func _init() -> void:
	for pad: bool in [false, true]:
		Keys.pad = pad
		var labels: Array[String] = []
		for action in ACTIONS:
			var label := Keys.label(action)
			_expect(not label.is_empty() and label not in labels, "%s has no key of its own, pad %s" % [action, pad])
			labels.append(label)
	for action in STEERING:
		_expect(InputMap.action_get_events(action).any(func(event: InputEvent) -> bool: return event is InputEventJoypadMotion), "%s ignores the stick" % action)
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_A
	var drift := InputEventJoypadMotion.new()
	drift.axis_value = 0.1
	Keys.pad = false
	_expect(not Keys.notice(drift) and not Keys.pad, "Stick drift switched the prompts")
	_expect(Keys.notice(button) and Keys.pad and not Keys.notice(button), "A pad press did not switch the prompts once")
	_expect(Keys.notice(InputEventKey.new()) and not Keys.pad, "A key press did not bring the keyboard prompts back")
	print("Keys failures: %d" % _failures)
	quit(_failures)

func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		push_error(message)
