class_name KnockedFlat
extends StaticBody2D
## A flat that bars the way until the blow, then it lies.

@export var clock: RoomClock
## seconds of the clock until the blow
@export var at := 1.9
## degrees it goes over, about its origin
@export var goes_over := 90.0
## pixels the art drops to the boards as it goes
@export var drops := 128.0
## seconds it takes to lie
@export var takes := 0.35

@onready var _shape: CollisionShape2D = $Shape
@onready var _art: Node2D = $Art


func _ready() -> void:
	clock.moved.connect(_follow)


func _follow(ticks: int) -> void:
	var gone := clampf((RoomClock.seconds(ticks) - at) / takes, 0.0, 1.0)
	_shape.set_deferred(&"disabled", gone > 0.0)
	_art.rotation_degrees = goes_over * gone
	_art.position.y = drops * gone * gone
