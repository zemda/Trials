class_name InputBinding
extends RefCounted

static func from_event(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		return {"type": "key", "keycode": event.physical_keycode}
	if event is InputEventJoypadButton:
		return {"type": "joypad", "button_index": event.button_index}
	if event is InputEventMouseButton:
		return {"type": "mouse", "button_index": event.button_index}
	return {}


static func to_event(binding: Dictionary) -> InputEvent:
	match binding.get("type"):
		"key":
			var key := InputEventKey.new()
			key.physical_keycode = binding["keycode"]
			return key
		"joypad":
			var button := InputEventJoypadButton.new()
			button.button_index = binding["button_index"]
			return button
		"mouse":
			var click := InputEventMouseButton.new()
			click.button_index = binding["button_index"]
			return click
	return null


static func of_action(action: String) -> Array:
	var bindings := []
	for event in InputMap.action_get_events(action):
		var binding := from_event(event)
		if not binding.is_empty():
			bindings.append(binding)
	return bindings


static func label(event: InputEvent) -> String:
	if event is InputEventKey:
		return OS.get_keycode_string(event.physical_keycode)
	if event is InputEventJoypadButton:
		return "Joypad " + str(event.button_index)
	if event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_LEFT: return "Mouse Left"
			MOUSE_BUTTON_RIGHT: return "Mouse Right"
			MOUSE_BUTTON_MIDDLE: return "Mouse Middle"
			MOUSE_BUTTON_WHEEL_UP: return "Mouse Wheel Up"
			MOUSE_BUTTON_WHEEL_DOWN: return "Mouse Wheel Down"
			_: return "Mouse " + str(event.button_index)
	return "Unknown"
