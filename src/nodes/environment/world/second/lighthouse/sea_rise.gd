class_name SeaRise
extends Node
## A sea that lurks comes up into sight, what strikes is in its place at once.

const RISES := 0.35
const DEEP := 140.0

@onready var _sea := get_parent() as Node as Wave
@onready var _look: FittedArt = $"../Water"


func _ready() -> void:
	await _sea.ready
	_sea.clock.moved.connect(_show)
	_show(_sea.clock.ticks)


func _show(ticks: int) -> void:
	var under := 1.0 - minf(RoomClock.seconds(ticks) / RISES, 1.0)
	_look.position.x = -_look.size.x - DEEP * under * under
