class_name RewardChest
extends TextureButton

signal opened

const HOP := 3.0
const HOP_TIME := 0.12

var _opened := false

@onready var _hint: CanvasItem = $Hint
@onready var _puff: CPUParticles2D = $Puff


func _ready() -> void:
	pressed.connect(_open)
	mouse_entered.connect(_focus_on_hover)
	set_available(false)


func is_opened() -> bool:
	return _opened


func set_available(available: bool) -> void:
	disabled = _opened or not available
	focus_mode = Control.FOCUS_NONE if disabled else Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_ARROW if disabled else Control.CURSOR_POINTING_HAND
	_hint.visible = not disabled


func _focus_on_hover() -> void:
	if not disabled:
		grab_focus()


func _open() -> void:
	if _opened:
		return
	_opened = true
	set_available(false)
	_puff.restart()
	var rest := position.y
	var hop := create_tween()
	hop.tween_property(self, "position:y", rest - HOP, HOP_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	hop.tween_property(self, "position:y", rest, HOP_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	opened.emit()
