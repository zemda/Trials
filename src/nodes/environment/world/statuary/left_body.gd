class_name LeftBody
extends Node2D
## Whenever he goes back a second, what he was stays there as stone. One at a time, the last one crumbles.

## taken in turn, moving the one he stands on would throw him
@export var stones: Array[StoneBody] = []

var _turn := 0
var _player: Player


func _ready() -> void:
	_player = GameManager.get_player()
	_player.recall.leaving.connect(_leave)


## what is left of him now, look at its visible
func stone() -> StoneBody:
	return stones[_turn]


func _leave() -> void:
	stone().crumble()
	_turn = (_turn + 1) % stones.size()
	var body := _player.body_rect()
	stone().appear(Vector2(body.get_center().x, body.end.y), _pose(), _player.is_on_floor())


func _pose() -> RigPose:
	var pose := RigPose.new()
	if GameOptions.rig_enabled():
		pose.copy_from((_player.get_node(^"Rig") as PlayerRig).view.current_pose())
		pose.carry(-_player.global_position)
		return pose
	var flipped := _player.animated_sprite_2d.flip_h
	return StoneSkin.pose_of(self, Vector2.ZERO if _player.is_on_floor() else _player.velocity, -1.0 if flipped else 1.0)
