class_name RewardChest
extends TextureButton
## takes the keys, what one sees of it stands in the world

signal opened

## null until the world has come
var picture: RewardPicture:
	set(value):
		picture = value
		_refresh()

var _opened := false


func _ready() -> void:
	pressed.connect(_open)
	mouse_entered.connect(_focus_on_hover)
	focus_entered.connect(_refresh)
	focus_exited.connect(_refresh)
	set_available(false)


func is_opened() -> bool:
	return _opened


func set_available(available: bool) -> void:
	disabled = _opened or not available
	focus_mode = Control.FOCUS_NONE if disabled else Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_ARROW if disabled else Control.CURSOR_POINTING_HAND
	_refresh()


func _refresh() -> void:
	if is_instance_valid(picture):
		picture.present(_opened, has_focus(), not disabled)


func _focus_on_hover() -> void:
	if not disabled:
		grab_focus()


func _open() -> void:
	if _opened:
		return
	_opened = true
	set_available(false)
	if is_instance_valid(picture):
		picture.burst()
	opened.emit()
