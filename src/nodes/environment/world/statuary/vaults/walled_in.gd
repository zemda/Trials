class_name WalledIn
extends Node2D
## People in the rock. Whoever he has seen and then left alone for a moment stands there otherwise: the pictures below it.

const PATIENCE := 0.5
const NEVER_SEEN := -1.0
## px round his eyes in which he can have seen one
const NEAR := Vector2(370.0, 230.0)

var _gaze: PlayerGaze
var _unseen: PackedFloat32Array
var _people: Array[Sprite2D] = []

@onready var _crumbs: CPUParticles2D = $Crumbs
@onready var _sound: SoundCue = $Sound


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)


func _ready() -> void:
	_gaze = PlayerGaze.of(self)
	for person in get_children():
		if person is Sprite2D:
			_people.append(person)
	_unseen.resize(_people.size())
	reset()


func _physics_process(delta: float) -> void:
	var eyes := _gaze.eyes()
	for i in _people.size():
		if _people[i].visible:
			continue
		var where := _people[i].get_rect().get_center()
		var away := (where - eyes).abs()
		if _gaze.sees(where):
			if away.x < NEAR.x and away.y < NEAR.y:
				_unseen[i] = 0.0
		elif _unseen[i] != NEVER_SEEN:
			_unseen[i] += delta
			if _unseen[i] >= PATIENCE:
				_people[i].visible = true
				_crumbs.global_position = where
				_crumbs.restart()
				_sound.say_at(where, &"crumbs", 0.7)


func reset() -> void:
	_unseen.fill(NEVER_SEEN)
	_crumbs.emitting = false
	for person in _people:
		person.visible = false
