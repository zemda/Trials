class_name PieceSound
extends ClockSound
## the sound of the piece it hangs on, at that piece's own time: it begins `before` its end

var _heard := 0

@onready var _piece := get_parent() as WreckPiece


func _on_passed(_ticks: int) -> void:
	var now := _piece.clock.ticks
	var at := RoomClock.seconds(now - _piece.last_tick()) + before
	if now > _heard and not playing and at >= 0.0 and at < stream.get_length():
		play(at)
	_heard = now
