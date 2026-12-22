class_name Top
extends Topple
## strikes whoever is under it, and is floor whenever it is level
## a front with an open window is two of them about the same foot

@export var kills := false

var _layer := 0
var _crush_layer := 0

@onready var _body := self as Node as CollisionObject2D
@onready var _shape: CollisionShape2D = $Shape
@onready var _crush: Area2D = $Crush


func _ready() -> void:
	_layer = _body.collision_layer
	_crush_layer = _crush.collision_layer
	super()


func follow(ticks: int) -> void:
	super(ticks)
	var level := rotation == 0.0
	_body.collision_layer = _layer if level else 0
	_crush.collision_layer = _crush_layer if kills and not level else 0


func carries(body: Rect2) -> bool:
	return plumb and super(body)


func is_clear_of(body: Rect2, then: int) -> bool:
	if plumb or not counts_at(then):
		return true
	var him := RectangleShape2D.new()
	him.size = body.size
	var there := Transform2D(angle_at(then), place_at(then))
	return not _shape.shape.collide(there, him, Transform2D(0.0, body.get_center()))
