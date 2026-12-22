class_name StageTurn
extends Node
## What stands on the turntable: in the take it lies on the other side, after it where it was put.

@export var stage: TakeStage
## go over to the other side
@export var things: Array[Node2D] = []
## are there on one side of the turn only, such as a ramp
@export var in_the_take: Array[CollisionObject2D] = []
@export var after_it: Array[CollisionObject2D] = []

var _homes := PackedFloat32Array()
var _layers: Dictionary[CollisionObject2D, int] = {}


func _ready() -> void:
	for thing in things:
		_homes.append(thing.global_position.x)
	for body in in_the_take + after_it:
		_layers[body] = body.collision_layer
	stage.began.connect(_turn)
	_turn()


func _turn() -> void:
	var has_turned := stage.cast.knows_anyone()
	for i in things.size():
		things[i].global_position.x = _homes[i] if has_turned else 2.0 * stage.middle - _homes[i]
		things[i].reset_physics_interpolation()
	for body in _layers:
		var is_here := in_the_take.has(body) != has_turned
		body.visible = is_here
		body.collision_layer = _layers[body] if is_here else 0
