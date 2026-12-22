extends Object

const BUTTONS: Dictionary[JoyButton, String] = {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_DPAD_UP: "D-pad", JOY_BUTTON_START: "Start",
}
const MOUSE: Dictionary[MouseButton, String] = {MOUSE_BUTTON_LEFT: "LMB", MOUSE_BUTTON_RIGHT: "RMB", MOUSE_BUTTON_MIDDLE: "MMB"}
const PULL := 0.4

static var pad := false

static func notice(event: InputEvent) -> bool:
	var before := pad
	if event is InputEventJoypadButton or event is InputEventJoypadMotion and absf(event.axis_value) > PULL:
		pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		pad = false
	return before != pad

static func label(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		if pad and event is InputEventJoypadButton:
			return BUTTONS[event.button_index]
		if pad and event is InputEventJoypadMotion:
			return "LT" if event.axis == JOY_AXIS_TRIGGER_LEFT else "RT"
		if not pad and event is InputEventMouseButton:
			return TranslationServer.translate(MOUSE[event.button_index])
		if not pad and event is InputEventKey:
			return OS.get_keycode_string(event.physical_keycode)
	return ""

static func held(action: StringName) -> String:
	return TranslationServer.translate("Hold %s") % label(action)

static func walk() -> String:
	return TranslationServer.translate("L stick") if pad else "W A S D"

static func look() -> String:
	return TranslationServer.translate("R stick" if pad else "Mouse")

static func hint(message: String, action: StringName) -> String:
	return TranslationServer.translate(message) % label(action)
