class_name RoomSound
extends ClockSound
## sounds at the time of the room it stands in and only while that runs, so a loop keeps step with the pieces there

## the one it stands in when empty
@export var room: RoomClock
## for what is heard once and is not cut off where the room ends
@export var rings_out := false

var _heard := 0


func _ready() -> void:
	super()
	if room == null:
		room = RoomClock.around(self)


func _on_passed(_ticks: int) -> void:
	var now := room.ticks
	var step := now - _heard
	_heard = now
	if step <= 0:
		if step < 0 or not rings_out:
			stop()
		return
	var at := RoomClock.seconds(now) + before
	if playing or at < 0.0 or global_position.distance_to(GameManager.get_player().global_position) > max_distance:
		return
	if loops or at < stream.get_length():
		play(fposmod(at, stream.get_length()))
