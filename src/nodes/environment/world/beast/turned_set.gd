class_name TurnedSet
extends Node2D
## Once a puppet knows its part all under it hangs the other way up. Its y is the middle it turns about.

## behind the dark everything goes back to where it was, a round of the puppet alone does not say this
signal went_back
signal turned
## which way up it is to be seen, a guide turns only that
signal hung(turned_over: bool)

const TIPPING := preload("res://nodes/environment/world/beast/tipping.tscn")

@export var stage: TakeStage

var is_turned := false
## from a spot of the take to the same spot now it is turned, and back
var mirror := Transform2D.IDENTITY
var boards: Array[CanvasBoard] = []
var _guide: Node2D
var _guide_was := Vector2.ZERO


func _enter_tree() -> void:
	mirror = Transform2D(Vector2.RIGHT, Vector2.UP, Vector2(0.0, 2.0 * global_position.y))


func _ready() -> void:
	boards.assign(find_children("*", "CanvasBoard"))
	stage.clears_on_tap = true
	stage.began.connect(_set_back)
	_set_back()
	add_to_group(GuidePlayback.WATCHERS)
	var tipping: Tipping = TIPPING.instantiate()
	tipping.house = self
	add_child(tipping)


func _set_back() -> void:
	var turns := stage.cast.knows_anyone()
	if turns != is_turned:
		is_turned = turns
		_hang(turns)
		turned.emit()
	went_back.emit()


func _hang(turns: bool) -> void:
	scale.y = -1.0 if turns else 1.0
	reset_physics_interpolation()
	hung.emit(turns)


# only the picture turns, the pieces rest and keep their state
func follow_guide(figure: Node2D) -> void:
	_guide = figure
	_guide_was = figure.global_position
	_hang(false)
	var frame := get_tree().process_frame
	frame.connect(_watch_guide)
	figure.tree_exiting.connect(_leave_guide.bind(frame))


# a leg holds the take and the way after it, in between he is put back to the start
func _watch_guide() -> void:
	var at := _guide.global_position
	if at.distance_to(_guide_was) > RecordedTrack.JUMP and at.distance_to(stage.begins_at) < RecordedTrack.JUMP:
		_hang(true)
	_guide_was = at


func _leave_guide(frame: Signal) -> void:
	frame.disconnect(_watch_guide)
	_guide = null
	_hang(is_turned)
