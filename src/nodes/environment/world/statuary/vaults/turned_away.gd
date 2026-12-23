class_name TurnedAway
extends Node2D
## Stone people on a sheet of a vista. Once he has seen one and looked away for a moment, it stands turned to him: the second frame of its picture.

const EVERY := 0.25
## looks in a row in which he did not see it
const PATIENCE := 2
const NEVER_SEEN := -1

var _gaze: PlayerGaze
var _clock := 0.0
var _people: Array[Sprite2D] = []
var _unseen: PackedInt32Array

@onready var _plane := get_viewport() as VistaPlane


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)


func _ready() -> void:
	for person: Sprite2D in get_children():
		_people.append(person)
	_unseen.resize(_people.size())
	_unseen.fill(NEVER_SEEN)


func _physics_process(delta: float) -> void:
	_clock += delta
	if _clock < EVERY:
		return
	_clock = 0.0
	if _gaze == null:
		_gaze = PlayerGaze.of(self)
		if _gaze == null:
			return
	var size := Vector2(_plane.size)
	var view := Rect2(_plane.view_center() - size * 0.5, size)
	for i in _people.size():
		var where := _plane.in_front(_people[i].position)
		if view.has_point(where) and _gaze.sees(where):
			_unseen[i] = 0
		elif _unseen[i] != NEVER_SEEN:
			_unseen[i] += 1
			if _unseen[i] >= PATIENCE:
				_people[i].frame = 1


func reset() -> void:
	_unseen.fill(NEVER_SEEN)
	for person in _people:
		person.frame = 0
