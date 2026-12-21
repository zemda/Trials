class_name MenuKeys
extends Node

## back and tab-switch keys for a menu screen, active while the screen is visible, B on a pad goes back too
signal back_requested
signal tab_stepped(direction: int)

const TAB_KEYS := {KEY_TAB: 1, KEY_E: 1, KEY_Q: -1}
const MOVE_KEYS := {&"ui_up": KEY_W, &"ui_down": KEY_S, &"ui_left": KEY_A, &"ui_right": KEY_D}

## return true to let something else take the keys, e.g. while a key is being rebound
var is_blocked: Callable

var _screen: Control


static func attach(screen: Control) -> MenuKeys:
	var keys := MenuKeys.new()
	keys._screen = screen
	screen.add_child(keys)
	return keys


static func register() -> void:
	for action: StringName in MOVE_KEYS:
		var key := InputEventKey.new()
		key.physical_keycode = MOVE_KEYS[action]
		if not InputMap.action_has_event(action, key):
			InputMap.action_add_event(action, key)
	# the engine leaves pads without a confirm button
	var confirm := InputEventJoypadButton.new()
	confirm.button_index = JOY_BUTTON_A
	confirm.device = -1
	if not InputMap.action_has_event(&"ui_accept", confirm):
		InputMap.action_add_event(&"ui_accept", confirm)


func _input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo() or not _screen.is_visible_in_tree():
		return
	if is_blocked.is_valid() and is_blocked.call() or _popup_open():
		return
	var key := event as InputEventKey
	var pad := event as InputEventJoypadButton
	if event.is_action(&"ui_cancel", true) or pad != null and pad.button_index == JOY_BUTTON_B:
		if back_requested.get_connections().is_empty():
			return
		back_requested.emit()
	elif key != null and TAB_KEYS.has(key.physical_keycode) and not key.ctrl_pressed and not key.alt_pressed:
		if tab_stepped.get_connections().is_empty():
			return
		var direction: int = TAB_KEYS[key.physical_keycode]
		tab_stepped.emit(-1 if key.shift_pressed and direction > 0 else direction)
	else:
		return
	get_viewport().set_input_as_handled()


func _popup_open() -> bool:
	var focused := get_viewport().gui_get_focus_owner()
	return focused is OptionButton and (focused as OptionButton).get_popup().visible
