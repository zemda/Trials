class_name RewardPicture
extends Node2D

const HOP := 3.0
const HOP_TIME := 0.12

@onready var _chest: Node2D = $Chest
@onready var _closed: CanvasItem = $Chest/Closed
@onready var _open: CanvasItem = $Chest/Open
@onready var _outline: CanvasItem = $Chest/Outline
@onready var _hint: CanvasItem = $Hint
@onready var _puff: CPUParticles2D = $Puff


func present(is_open: bool, focused: bool, available: bool) -> void:
	_closed.visible = not is_open
	_open.visible = is_open
	_outline.visible = focused
	_hint.visible = available


func burst() -> void:
	_puff.restart()
	var hop := create_tween()
	hop.tween_property(_chest, "position:y", -HOP, HOP_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	hop.tween_property(_chest, "position:y", 0.0, HOP_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
