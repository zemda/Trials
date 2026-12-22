extends RoomSound
## roars at the time of its wave, there is nothing to hear before that comes


func _ready() -> void:
	super()
	var wave := get_parent() as Node as Wave
	await wave.ready
	room = wave.clock
