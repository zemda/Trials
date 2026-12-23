class_name HandRide
extends Node2D
## The back of the hand while it lies there. Who leaps on it is lifted away with what it holds.

signal caught
## he is so high that the next place may begin
signal arrived

const TILE := 16.0
## of the hand while he can get on it, and of its finger ends once they close round the edge of the ground
const BEHIND_HIM := -1
const OVER_THE_EDGE := 3
## its tips from his soles, the thumb under him and a finger before him on each side
const UNDER := Vector3(14.0, 8.0, 20.0)
const BEFORE := Vector3(7.0, -14.0, 28.0)
## px between two fingers
const APART := 30.0

@export var hand: BoneHand
## in its take nobody gets on
@export var stage: TakeStage
## tiles its back is over the ground, and how much of it carries him
@export var back := 2.0
@export var width := 6.0
## s after the blow it still lies open, then the fist is closed
@export var open_for := 0.8
## s until it pulls once he is on it
@export var waits := 0.35
## s for its way up, and when he is let go on it
@export var lifts_in := 4.6
@export var arrives_after := 3.4

var _open := -1.0
var _rides := -1.0
var _seat := Vector2.ZERO
var _had := Vector2.ZERO

@onready var _before_him := hand.figure.z_index
@onready var _shape: CollisionShape2D = $Back/Shape
@onready var _player: Player = GameManager.get_player()


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	# after the hand
	process_physics_priority = 25
	var box := RectangleShape2D.new()
	box.size = Vector2(width * TILE, 6.0)
	_shape.shape = box
	_had = Vector2(hand.holds_for, hand.lifts_in)
	hand.struck.connect(_on_struck)
	hand.loomed.connect(_come_before_him.unbind(1))
	reset()


func reset() -> void:
	hand.holds_for = _had.x
	hand.lifts_in = _had.y
	if _rides >= 0.0:
		_player.launch(Vector2.ZERO)
	_rides = -1.0
	hand.figure.grip = []
	_shut()
	_come_before_him()


func _come_before_him() -> void:
	hand.figure.z_index = _before_him
	_lay_finger_ends(0)


func _lay_finger_ends(at: int, which: Array = range(BoneHandFigure.KNUCKLES.size())) -> void:
	var bones := hand.figure.parts().slice(-BoneHandFigure.KNUCKLES.size() * BoneHandFigure.PER_FINGER)
	for finger: int in which:
		for bone in range(1, BoneHandFigure.PER_FINGER):
			bones[finger * BoneHandFigure.PER_FINGER + bone].z_index = at


func _on_struck(at: Vector2) -> void:
	if stage != null and not stage.cast.knows_anyone():
		return
	global_position = at
	reset_physics_interpolation()
	_open = 0.0
	_shape.position = Vector2(0.0, -back * TILE + 3.0)
	_shape.set_deferred(&"disabled", false)
	hand.figure.z_index = BEHIND_HIM


func _shut() -> void:
	_open = -1.0
	_lay_finger_ends(OVER_THE_EDGE)
	_shape.set_deferred(&"disabled", true)


func _physics_process(delta: float) -> void:
	if _rides >= 0.0:
		_carry(delta)
	elif _open >= 0.0:
		_open += delta
		if _open > open_for or not hand.is_lying():
			_shut()
		elif _is_on_it():
			_catch()


func _is_on_it() -> bool:
	var here := to_local(_player.global_position)
	return not _player.is_dead and _player.is_on_floor() and absf(here.x) < (width + 1.0) * TILE * 0.5 and absf(here.y + back * TILE) < 8.0


func _catch() -> void:
	_shut()
	_rides = 0.0
	hand.hold()
	hand.holds_for = INF
	hand.lifts_in = lifts_in
	_player.carry(Vector2.ZERO)
	_seat = _player.global_position - hand.to_global(hand.figure.wrist)
	_close_round(_seat + Vector2(0.0, TakePuppet.FEET))
	caught.emit()


## the thumb under his feet, the two fingers beside him before him, the others make a fist
func _close_round(soles: Vector2) -> void:
	var tips := BoneHand.FIST.duplicate()
	var left := BoneHandFigure.INDEX + clampi(roundi((soles.x - BoneHandFigure.KNUCKLES[BoneHandFigure.INDEX].x) / APART - 0.5), 0, 2)
	var at := Vector3(soles.x, soles.y, 0.0)
	tips[BoneHandFigure.THUMB] = at + UNDER
	tips[left] = at + BEFORE * Vector3(-1.0, 1.0, 1.0)
	tips[left + 1] = at + BEFORE
	hand.figure.grip = tips
	_lay_finger_ends(0)
	_lay_finger_ends(OVER_THE_EDGE, [left, left + 1])


func _carry(delta: float) -> void:
	var before := _rides
	_rides += delta
	if before < waits and _rides >= waits:
		hand.holds_for = 0.0
	_player.global_position = hand.to_global(hand.figure.wrist) + _seat
	if before < arrives_after and _rides >= arrives_after:
		arrived.emit()
