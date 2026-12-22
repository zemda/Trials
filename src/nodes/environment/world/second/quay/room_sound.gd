extends ClockSound
## a ClockSound whose place in the stream is the time of its room, for what goes with one of the pieces

## the one it stands in when empty
@export var room: RoomClock


func _ready() -> void:
	super()
	if room == null:
		room = RoomClock.around(self)


func _on_passed(ticks: int) -> void:
	if ticks < 0 or playing or global_position.distance_to(GameManager.get_player().global_position) > max_distance:
		return
	var at := RoomClock.seconds(room.ticks) + before
	if loops or at < stream.get_length():
		play(fposmod(at, stream.get_length()))
