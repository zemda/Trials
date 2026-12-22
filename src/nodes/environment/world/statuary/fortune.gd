class_name Fortune
extends Gamble
## blind, her palm on the paving: the lamp at one ear and then the other, his look means nothing to her

@onready var _ear_ahead: CanvasItem = $EarAhead/Lit
@onready var _ear_behind: CanvasItem = $EarBehind/Lit


func _point(lean: float) -> void:
	_ear_ahead.visible = lean >= 0.0
	_ear_behind.visible = lean < 0.0
