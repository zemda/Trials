class_name MaskStare
extends Node2D
## His face in the light of a mask: the stone begins to climb while he looks back into it, the shield shuts its eyes.
## A golden edge round him says that he is lit.

const RIM := Color(1.0, 0.86, 0.45, 0.9)

var _player: Player
var _creep: StoneCreep
var _is_lit := false

@onready var _gaze: PlayerGaze = get_parent()


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	process_physics_priority = -24


func _ready() -> void:
	_player = GameManager.get_player()


func _physics_process(_delta: float) -> void:
	if _gaze.others.is_empty():
		return
	var met := _gaze.met()
	if met != null:
		if _player.ward.is_up():
			met.turn_back()
		else:
			_stare(met.eyes())
	var lit := _gaze.is_lit(_gaze.eyes())
	if lit != _is_lit:
		_is_lit = lit
		queue_redraw()
	if lit:
		_follow.call_deferred()


func reset() -> void:
	_is_lit = false
	queue_redraw()


func _stare(eyes: Vector2) -> void:
	if _creep == null:
		_creep = StoneCreep.of(self)
	_creep.stare(eyes)


## once he has moved in this tick
func _follow() -> void:
	global_position = _player.body_rect().position


func _draw() -> void:
	if _is_lit:
		draw_rect(Rect2(Vector2.ZERO, _player.body_rect().size).grow(1.0), RIM, false, 1.0)
