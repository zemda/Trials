class_name RestartInput
extends RefCounted

const ACTION: StringName = &"restart_checkpoint"


static func register() -> void:
	if InputMap.has_action(ACTION):
		return
	InputMap.add_action(ACTION)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_R
	InputMap.action_add_event(ACTION, key)
