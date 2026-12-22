class_name RoomPose
extends AnimationPlayer
## shows its animation at the time of the room it stands in, for what belongs to a piece he can touch

const POSE := &"caught"

## seconds it is ahead of the room, below 0 it waits as long
@export var before := 0.0

var _ticks := 0
var _step := 0
var _moved_at := 0
var _length := 0.0


func _ready() -> void:
	callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	assigned_animation = POSE
	_length = get_animation(POSE).length
	var room := RoomClock.around(get_parent() as Node2D)
	_ticks = room.ticks
	room.moved.connect(_on_moved)
	_process(0.0)


func _process(_delta: float) -> void:
	var moves := _moved_at == Engine.get_physics_frames()
	var ahead := _step * (1.0 - Engine.get_physics_interpolation_fraction()) if moves else 0.0
	seek(fposmod(maxf((_ticks - ahead) / Engine.physics_ticks_per_second + before, minf(before, 0.0) - before), _length), true)
	set_process(moves)


func _on_moved(ticks: int) -> void:
	_step = ticks - _ticks
	_ticks = ticks
	_moved_at = Engine.get_physics_frames()
	set_process(true)
