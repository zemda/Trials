extends RoomSound


func _ready() -> void:
	super()
	var wave := get_parent() as Node as Wave
	await wave.ready
	room = wave.clock
