class_name LooksOut
extends Sprite2D
## Somebody comes up behind what has fallen, picture after picture, and stays with the last one.

@export var clock: RoomClock
## seconds of the clock until he begins
@export var at := 2.4
## seconds each picture stays
@export var stays := PackedFloat32Array()

var _left := 0.0


func _ready() -> void:
	visible = false
	set_process(false)
	clock.moved.connect(_follow)


func _follow(ticks: int) -> void:
	var is_there := RoomClock.seconds(ticks) >= at
	if is_there == visible:
		return
	visible = is_there
	frame = 0
	_left = stays[0]
	set_process(is_there)


func _process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	frame += 1
	set_process(frame < stays.size())
	if frame < stays.size():
		_left = stays[frame]
