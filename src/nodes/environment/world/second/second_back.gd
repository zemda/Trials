class_name SecondBack
extends Node
## X gives the room around the player its last second of air back, the player stays where he is

## the ability and its key
const ACTION := &"second_back"
## ticks back in one tick
const PACE := 2

@export var seconds := 1.0

var _clock: RoomClock
var _left := 0


func _ready() -> void:
	add_to_group(LevelManager.RESETS)


func reset() -> void:
	_left = 0


## ticks the world goes back in this one
func pull() -> int:
	var player := GameManager.get_player()
	if _left == 0 and Input.is_action_just_pressed(ACTION) and player.abilities.has(ACTION):
		_clock = RoomClock.around(player)
		_left = _clock.claim(roundi(seconds * Engine.physics_ticks_per_second)) if _clock != null else 0
	if _left == 0:
		return 0
	var free := _clock.free_ticks_back(mini(PACE, _left))
	_left = _left - free if free > 0 else 0
	return free
