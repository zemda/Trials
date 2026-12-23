class_name HallSway
extends Sprite2D
## It hangs from a beam of the hall, and every blow of the great beam sets it swinging.

@export var hours: HallHours
## radians per second a blow gives it
@export var push := 0.28
## times there and back in a second
@export var swings := 0.6
@export_range(0.0, 1.0) var damping := 0.09

@onready var _spring := RigSpring.new(swings, damping)


func _ready() -> void:
	hours.struck.connect(_on_struck)
	set_process(false)


func _process(delta: float) -> void:
	rotation = _spring.step(0.0, delta)
	set_process(_spring.velocity != 0.0)


func _on_struck() -> void:
	_spring.velocity += push
	set_process(true)
