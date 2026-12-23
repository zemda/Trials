class_name FirstBite
extends Node2D
## The mouth he fell into stands open until he takes a step, then it shuts on the daylight for good.

signal shuts
signal shut

@export var shake := 11.0
@export var shake_time := 0.5
## s he can look out before a step of his counts
@export var stays_open := 1.5

var _seen := 0.0

@onready var _jaws: AnimationPlayer = $Begin
@onready var _player: Player = GameManager.get_player()


func _physics_process(delta: float) -> void:
	if LoadingScreen.is_shown():
		return
	_seen += delta
	if _seen < stays_open or is_zero_approx(_player.velocity.x):
		return
	set_physics_process(false)
	_jaws.play(&"shut")
	shuts.emit()


func bite() -> void:
	_player.camera.shake(shake, shake_time)
	shut.emit()
	queue_free()
