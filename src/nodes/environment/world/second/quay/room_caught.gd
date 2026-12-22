extends AnimationPlayer
## Like Caught, but at the time of a room: for what hangs on one of its pieces or gives way under it.
## A looped one goes round for as long as the room goes on.

const POSE := &"caught"
## a longer step than this is a new try
const JUMP := 12

## the one it stands in when empty
@export var room: RoomClock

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
		room.run_until(ceili(_length * Engine.physics_ticks_per_second))
	room.moved.connect(_show)
	_show(room.ticks)


func _show(ticks: int) -> void:
	var seconds := RoomClock.seconds(ticks)
	seek(fmod(seconds, _length) if _loops else minf(seconds, _length), true)
	if absi(ticks - _shown) > JUMP:
		_root.reset_physics_interpolation()
	_shown = ticks
