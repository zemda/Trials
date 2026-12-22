class_name RoomCaught
extends AnimationPlayer
## Like Caught, but at the time of a room: for what hangs on one of its pieces, gives way under it or is moved by them.
## Tracks have to be continuous.

const POSE := &"caught"
## a longer step than this is a new try
const JUMP := 12

## the one it stands in when empty
@export var room: RoomClock
## seconds it is ahead of the room, below 0 it waits as long
@export var before := 0.0
## for what happens once and then goes on in a round: the round starts here
@export var round_from := 0.0

var _length := 0.0
var _loops := false
var _shown := 0

@onready var _root := get_node(root_node) as Node2D


func _ready() -> void:
	callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if room == null:
		room = RoomClock.around(_root)
	var pose := get_animation(POSE)
	_length = pose.length
	_loops = pose.loop_mode != Animation.LOOP_NONE
	assigned_animation = POSE
	if not _loops:
		room.run_until(ceili((_length - before) * Engine.physics_ticks_per_second))
	room.moved.connect(_show)
	_show(room.ticks)


# on the tick like the pieces, so physics interpolation smooths both alike
func _show(ticks: int) -> void:
	var seconds := maxf(RoomClock.seconds(ticks) + before, 0.0)
	if _loops and seconds >= _length:
		seconds = round_from + fmod(seconds - round_from, _length - round_from)
	seek(minf(seconds, _length), true)
	if absi(ticks - _shown) > JUMP:
		_root.reset_physics_interpolation()
	_shown = ticks
