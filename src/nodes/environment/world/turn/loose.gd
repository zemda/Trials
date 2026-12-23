class_name Loose
extends Node
## What nothing holds is always in the hall the player is in, it goes over with him and falls there.

signal crossed(map: Transform2D)

@onready var _thing: Node2D = get_parent()
@onready var _halls := TurningHalls.of(self)


func _ready() -> void:
	set_physics_process(_halls != null)
	if _halls != null:
		# after everything else that hears of the turn, still in its tick
		_halls.turned.connect(_go_along, CONNECT_DEFERRED)


func _physics_process(_delta: float) -> void:
	_go_along()


func _go_along() -> void:
	var mirror := _halls.mirror
	if mirror.is_copy(_thing.global_position) == mirror.over:
		return
	_thing.global_position = mirror.flip * _thing.global_position
	_thing.reset_physics_interpolation()
	crossed.emit(mirror.flip)
