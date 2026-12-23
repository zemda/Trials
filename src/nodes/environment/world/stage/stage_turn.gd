class_name StageTurn
extends Node
## What stands on the turntable: in the take it lies on the other side, after it where it was put.

@export var stage: TakeStage
## go over to the other side
@export var things: Array[Node2D] = []
## are there on one side of the turn only, bodies such as a ramp or layers of tiles
@export var in_the_take: Array[Node2D] = []
@export var after_it: Array[Node2D] = []

var _homes := PackedFloat32Array()
var _layers: Dictionary[Node2D, int] = {}


func _ready() -> void:
	for thing in things:
		_homes.append(thing.global_position.x)
	for part in in_the_take + after_it:
		if part is CollisionObject2D:
			_layers[part] = part.collision_layer
		elif part is TileMapLayer:
			part.add_to_group(FloorEdge.MOVED_TILES)
	stage.began.connect(_turn)
	_turn()


func _turn() -> void:
	var has_turned := stage.cast.knows_anyone()
	var axis := stage.global_position.x + stage.middle
	for i in things.size():
		_carry(things[i], _homes[i] if has_turned else 2.0 * axis - _homes[i])
	for part in in_the_take + after_it:
		var is_here := in_the_take.has(part) != has_turned
		part.visible = is_here
		if part is TileMapLayer:
			part.enabled = is_here
		elif part is CollisionObject2D:
			part.collision_layer = _layers[part] if is_here else 0


# the dark copies of its art hang in the view and not on it
func _carry(thing: Node2D, to: float) -> void:
	for plate in thing.find_children("*", "KitPlate", true, false):
		for copy: Node2D in plate.get_children():
			copy.position.x += to - thing.global_position.x
	thing.global_position.x = to
	thing.reset_physics_interpolation()
