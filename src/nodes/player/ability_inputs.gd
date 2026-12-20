class_name AbilityInputs
extends RefCounted

const DASH: StringName = &"dash"
const SLAM: StringName = &"slam"
const RECALL: StringName = &"recall"
const WARD: StringName = &"ward"
const DEADZONE: float = 0.5


static func register() -> void:
	for def in AbilityCatalog.main().defs:
		if def.action != &"" and not def.default_events.is_empty():
			_add(def.action, def.default_events)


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
