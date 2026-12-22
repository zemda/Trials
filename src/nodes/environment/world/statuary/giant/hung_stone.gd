class_name HungStone
extends AnimatableBody2D
## A disc on its chain, a broken beam. A hand that comes up under it takes it along, unless he stands under it.
## Its place is the middle of its underside.

@export var size := Vector2(80.0, 24.0)
@export var hands: Array[StoneLift] = []

@onready var _home := global_position.y
@onready var _art: Node2D = $Art


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	# after the hands, before him
	process_physics_priority = -19


func _physics_process(_delta: float) -> void:
	var y := _home
	for hand in hands:
		var line := hand.floor_line()
		if absf(line.get_center().x - global_position.x) < (line.size.x + size.x) * 0.5:
			y = minf(y, line.position.y)
	_art.position.y = global_position.y - y
	if y != global_position.y:
		global_position.y = y


func reset() -> void:
	global_position.y = _home
	_art.position.y = 0.0
	reset_physics_interpolation()
