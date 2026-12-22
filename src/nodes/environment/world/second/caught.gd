class_name Caught
extends AnimationPlayer
## Shows its animation at the time of the air: it stands with the player, goes on with him and can go back.
## Tracks have to be continuous and must not end or start in a pose of rest.

const POSE := &"caught"

## seconds it has been going on when it is first seen
@export var before := 0.0
## for what happens once and then goes on in a round: the round starts here
@export var round_from := 0.0
## the player has to come as far as this before it goes on, for what would be over when he arrives
@export var begins_at := -INF

var _time: AirTime
var _player: Player:
	get:
		return GameManager.get_player()
var _shown := NAN
var _length := 0.0
var _loops := false

@onready var _waits := begins_at > -INF
## the air time it goes on from, the same for all that do not wait for him
@onready var _began := INF if _waits else 0.0


func _ready() -> void:
	callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_time = AirTime.of(self)
	var pose := get_animation(POSE)
	_length = pose.length
	_loops = pose.loop_mode != Animation.LOOP_NONE
	assigned_animation = POSE
	set_process(_time != null)
	_show(before)


func _process(_delta: float) -> void:
	var now := _time.seconds
	if _waits and now <= _began:
		_began = now if _player.global_position.x >= begins_at else INF
	if now != _shown:
		_shown = now
		_show(before + maxf(now - _began, 0.0))


func _show(seconds: float) -> void:
	if _loops and seconds > _length:
		seconds = round_from + fmod(seconds - round_from, _length - round_from)
	seek(minf(seconds, _length), true)
