extends FSMState

var _is_button_held := false
var _was_button_held := false


func _enter() -> void:
	_is_button_held = Input.is_action_pressed("grapple")
	host.let_go()


func update(_delta: float) -> void:
	_was_button_held = _is_button_held
	_is_button_held = Input.is_action_pressed("grapple")
	if _is_button_held and host.can_grapple():
		if not _was_button_held:
			host.create_hook(host.global_position, host.get_global_mouse_position())
	elif _was_button_held and (not host.hooked or not host.can_grapple()):
		host.cleanup_current_hook()


func _transition() -> int:
	if host.hooked and host.can_grapple():
		return states.PULL if host.is_pulling() else states.SWING
	if host.get_anchor() != null and not host.hooked:
		return states.FLYING
	return states.NONE
