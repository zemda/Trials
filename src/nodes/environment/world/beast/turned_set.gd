class_name TurnedSet
extends Node2D
## Once a puppet knows its part all under it hangs the other way up. Its y is the middle it turns about.

## behind the dark everything goes back to where it was, a round of the puppet alone does not say this
signal went_back
signal turned

const TIPPING := preload("res://nodes/environment/world/beast/tipping.tscn")

@export var stage: TakeStage

var is_turned := false
## from a spot of the take to the same spot now it is turned, and back
var mirror := Transform2D.IDENTITY
var boards: Array[CanvasBoard] = []


func _enter_tree() -> void:
	mirror = Transform2D(Vector2.RIGHT, Vector2.UP, Vector2(0.0, 2.0 * global_position.y))


func _ready() -> void:
	boards.assign(find_children("*", "CanvasBoard"))
	stage.clears_on_tap = true
	stage.began.connect(_set_back)
	_set_back()
	var tipping: Tipping = TIPPING.instantiate()
	tipping.house = self
	add_child(tipping)


func _set_back() -> void:
	var turns := stage.cast.knows_anyone()
	if turns != is_turned:
		is_turned = turns
		scale.y = -1.0 if turns else 1.0
		reset_physics_interpolation()
		turned.emit()
	went_back.emit()
