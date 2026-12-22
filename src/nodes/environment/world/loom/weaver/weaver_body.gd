class_name WeaverBody
extends Node2D
## What hangs between her legs. She breathes, her head turns to him, the heavy part swings after.

## px of the bones of her feelers
const FEELER := 13.0

## px her head and then her eyes give way to where he is
@export var looks := Vector2(4.0, 3.0)
@export var peers := Vector2(1.6, 1.4)
## radians her jaws gape
@export var gapes := 0.55
## share the heavy part grows with a breath
@export var deep := 0.02
## px, where the tips of her feelers are, and how they knead
@export var feels_at := Vector2(4.0, 20.0)
@export var kneads := Vector2(3.0, 2.6)

var _look := RigSpringVector.new(2.4, 0.8)
var _jaw := RigSpring.new(6.0, 0.32)
var _swing := RigSpring.new(0.95, 0.22)
var _shine := RigSpring.new(1.8, 0.9)
var _breath := 0.0
var _busy := 0.0
var _feelers: Array[RigSpringVector] = [RigSpringVector.new(4.5, 0.45), RigSpringVector.new(4.5, 0.45)]

@onready var _back: Node2D = $Back
@onready var _head: Node2D = $Head
@onready var _eyes: Node2D = $Head/Eyes
@onready var _jaws: Array[Node2D] = [$Head/JawLeft, $Head/JawRight]
@onready var _upper: Array[Node2D] = [$Head/FeelerLeft, $Head/FeelerRight]
@onready var _lower: Array[Node2D] = [$Head/FeelerLeft/Lower, $Head/FeelerRight/Lower]
@onready var _head_at := _head.position


func settle(mood: WeaverState) -> void:
	_look.snap(Vector2.DOWN)
	_jaw.snap(mood.gape)
	_swing.snap(0.0)
	_shine.snap(mood.bright)
	for i in 2:
		_feelers[i].snap(_tip_of(i))
	_show()


func jolt(turn: float) -> void:
	_swing.velocity += turn
	_jaw.velocity += 9.0


## him from her middle, and how fast that moves
func tick(him: Vector2, speed: Vector2, mood: WeaverState, delta: float) -> void:
	_look.step(him.limit_length(160.0) / 160.0, delta)
	_jaw.step(mood.gape, delta)
	_shine.step(mood.bright, delta)
	_swing.step(clampf(-speed.x * 0.0006, -0.12, 0.12), delta)
	_breath = fmod(_breath + mood.pants * delta, 1.0)
	_busy = fmod(_busy + delta, 10.0)
	for i in 2:
		_feelers[i].step(_tip_of(i), delta)
	_show()


func _show() -> void:
	var full := sin(_breath * TAU) * deep
	_back.scale = Vector2(1.0 + full, 1.0 + full * 0.6)
	_back.rotation = _swing.value
	_head.position = _head_at + _look.value * looks
	_eyes.position = _look.value * peers
	_eyes.modulate.a = clampf(_shine.value, 0.0, 1.0)
	for i in 2:
		var side := i * 2.0 - 1.0
		_jaws[i].rotation = -side * maxf(_jaw.value, 0.0) * gapes
		var tip := _feelers[i].value
		var knee := TwoBone.joint(Vector2.ZERO, tip, FEELER, FEELER, Vector2(side, -0.4))
		_upper[i].rotation = knee.angle()
		_lower[i].rotation = (tip - knee).angle() - knee.angle()


func _tip_of(i: int) -> Vector2:
	var side := i * 2.0 - 1.0
	var turn := _busy * TAU + i * 1.9
	return Vector2(side * (feels_at.x + sin(turn * 0.7) * kneads.x), feels_at.y + sin(turn * 1.1) * kneads.y)
