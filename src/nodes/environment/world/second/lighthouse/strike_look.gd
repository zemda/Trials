@abstract
class_name StrikeLook
extends Node2D
## the picture of a lightning, the same strike always looks the same

var _strike := -1

@onready var _piece: Lightning = get_parent()


func _ready() -> void:
	_piece.ready.connect(_join)


func _join() -> void:
	_piece.clock.moved.connect(_on_moved)
	_on_moved(_piece.clock.ticks)


func _on_moved(ticks: int) -> void:
	var strike := (_piece.clock as JumpClock).begun_at(ticks)
	if strike != _strike:
		_strike = strike
		_turn_to(strike)


@abstract func _turn_to(strike: int) -> void
