class_name AbilityInputs
extends RefCounted

const DASH: StringName = &"dash"
const SLAM: StringName = &"slam"
const DEADZONE: float = 0.5


static func register() -> void:
	_add(DASH, [_key(KEY_Q), _mouse(MOUSE_BUTTON_RIGHT)])
	_add(SLAM, [_key(KEY_C)])


static func label(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			return OS.get_keycode_string(event.physical_keycode)
		if event is InputEventMouseButton:
			return "Mouse %d" % event.button_index
	return "?"


static func _add(action: StringName, events: Array[InputEvent]) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, DEADZONE)
	for event in events:
		InputMap.action_add_event(action, event)


static func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	return event


static func _mouse(button: MouseButton) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = button
	return event
