class_name FallingWall
extends StaticBody2D
## A wall that falls away from him in one piece and leaves the way open. Its place is its outer foot.

signal landed

## 1 falls to the right
@export_range(-1, 1, 2) var way := 1
@export_range(0.1, 3.0, 0.1) var takes := 0.7
@export var shake := 4.0

var _over := 0.0

@onready var _shape: CollisionShape2D = $Shape
@onready var _stone: Node2D = $Stone


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	reset()


func _physics_process(delta: float) -> void:
	_over = minf(_over + delta / takes, 1.0)
	_stone.rotation = way * PI * 0.5 * _over * _over
	if _over == 1.0:
		set_physics_process(false)
		GameManager.get_player().camera.shake(shake, 0.35)
		landed.emit()


func fall() -> void:
	_shape.set_deferred(&"disabled", true)
	set_physics_process(true)


func reset() -> void:
	_over = 0.0
	_stone.rotation = 0.0
	_shape.set_deferred(&"disabled", false)
	set_physics_process(false)
