class_name LiftTackle
extends Node2D
## A rope over a block under the roof: one end holds the bar of the cloth, at the other a stone goes down as it rises.

## seconds in which the rope comes down to the bar
const LET_DOWN := 0.35

@export var lift: LoomLift

var _age := 0.0

@onready var _bar: Line2D = $Bar
@onready var _stone: Line2D = $Stone
@onready var _weight: Node2D = $Weight
@onready var _short := _weight.position.y


func _ready() -> void:
	lift.visibility_changed.connect(_on_lift_shown)
	lift.arrived.connect(set_process.bind(false))
	_on_lift_shown()


func _process(delta: float) -> void:
	_age = minf(_age + delta / LET_DOWN, 1.0)
	_show()


func _on_lift_shown() -> void:
	_age = 0.0
	_bar.visible = lift.visible
	_show()
	set_process(lift.visible)


func _show() -> void:
	_bar.set_point_position(0, Vector2(_bar.points[1].x, (lift.global_position.y - global_position.y) * _age * _age))
	_weight.position.y = _short + lift.edge
	_stone.set_point_position(0, _weight.position)
