class_name PaintOnSkull
extends Sprite2D
## Paint that came down on his head. It runs off after a while.

@export var stays := 5.0
@export var fades := 1.5
@export var drops: CPUParticles2D

var _left := 0.0

@onready var _player: Player = GameManager.get_player()


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	reset()


func reset() -> void:
	_left = 0.0
	visible = false
	set_process(false)


func splash() -> void:
	_left = stays + fades
	visible = true
	set_process(true)
	_follow()
	drops.global_position = global_position
	drops.restart()


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		reset()
		return
	self_modulate.a = minf(_left / fades, 1.0)
	_follow()


func _follow() -> void:
	var pose: RigPose = (_player.get_node(^"Rig") as PlayerRig).view.shown_pose()
	global_position = pose.points[RigPose.HEAD] - LimpFigure.HALF_HEAD
	flip_h = _player.animated_sprite_2d.flip_h
