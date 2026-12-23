class_name FallenWreck
extends StaticBody2D
## Hangs over a way until the bell rings, from then on it lies in the way for good.

## nothing is left to do for it behind the wreck
@export var nerve: Nerve

@export_storage var fallen := false
@export_storage var kept_fallen := false

@onready var _shape: CollisionShape2D = $Shape
@onready var _hangs: Node2D = $Hangs
@onready var _lies: Node2D = $Lies


func _enter_tree() -> void:
	add_to_group(Nerve.SLEEPERS)
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.KEEPS)


func _ready() -> void:
	_show()


func wake() -> void:
	fallen = true
	_show()


func keep() -> void:
	kept_fallen = fallen


func reset() -> void:
	fallen = kept_fallen
	_show()


func _show() -> void:
	_shape.set_deferred(&"disabled", not fallen)
	_hangs.visible = not fallen
	_lies.visible = fallen
	nerve.set_awake(not fallen)
