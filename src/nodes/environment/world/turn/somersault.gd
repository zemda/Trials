class_name Somersault
extends Node

const TIME := 0.45

var _age := TIME
var _way := 1.0
var _view: RigView

@onready var _player: Player = GameManager.get_player()


func _ready() -> void:
	(get_parent() as TurningHalls).turned.connect(_start)
	set_process(false)


func _exit_tree() -> void:
	if is_instance_valid(_view):
		_view.global_transform = Transform2D.IDENTITY


func _start() -> void:
	_view = (_player.get_node(^"Rig") as PlayerRig).view as RigView
	_way = -1.0 if _player.velocity.x < 0.0 else 1.0
	_age = 0.0
	set_process(true)


func _process(delta: float) -> void:
	_age = TIME if _player.is_dead else minf(_age + delta, TIME)
	var left := 1.0 - ease(_age / TIME, 0.6)
	var middle := (_view.shown_pose() as RigPose).points[RigPose.HIPS]
	_view.global_transform = Transform2D(-PI * left * _way, middle) * Transform2D(0.0, -middle)
	set_process(_age < TIME)
