class_name PlaneSound
extends ClockSound

var _heard := 0

@onready var _piece := get_parent() as DepthPiece


func _on_passed(_ticks: int) -> void:
	var now := _piece.clock.ticks
	var at := RoomClock.seconds(now) - _piece.arrives + before
	if _piece.every > 0.0 and at >= 0.0:
		at = fposmod(at, _piece.every)
	if now > _heard and not playing and at >= 0.0 and at < stream.get_length():
		play(at)
	_heard = now
