class_name AgainInput
extends RefCounted

const ACTION: StringName = &"again"


static func register() -> void:
	if InputMap.has_action(ACTION):
		return
	InputMap.add_action(ACTION)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_X
	InputMap.action_add_event(ACTION, key)
