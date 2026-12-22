class_name CreepingVapour
extends Node2D
## Vapour knee high on the side that is down, it creeps over to the other side after a turn.

const PACE := 0.7

@export var floor_side: CanvasItem
@export var ceiling_side: CanvasItem

var _over := -1.0
var _creeps := false

@onready var _halls := TurningHalls.of(self)


func _ready() -> void:
	_settle(0.0)
	if _halls != null:
		_halls.turned.connect(func() -> void: _creeps = can_process())


func _process(delta: float) -> void:
	var goal := 1.0 if _halls != null and _halls.mirror.over else 0.0
	if _over != goal:
		_settle(move_toward(_over, goal, PACE * delta) if _creeps else goal)


func _settle(over: float) -> void:
	_over = over
	_show(floor_side, 1.0 - smoothstep(0.0, 0.7, over))
	_show(ceiling_side, smoothstep(0.3, 1.0, over))


func _show(side: CanvasItem, amount: float) -> void:
	side.visible = amount > 0.0
	side.set_instance_shader_parameter(&"amount", amount)
