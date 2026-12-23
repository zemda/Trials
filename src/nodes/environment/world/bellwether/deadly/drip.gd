class_name Drip
extends Node2D
## Drops that fall one after the other, each from another place of its width.

const COLOR := Color(0.6, 0.73, 0.73, 0.75)
const DROP := Vector2(1, 3)
const GRAVITY := 460.0

@export var wide := 0.0
## s from one to the next
@export var every := 3.4
## px, then it is gone in the dark
@export var falls := 110.0

var _clock := 0.0
var _dice := 0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_dice = hash(Vector2i(global_position))
	_clock = every * (_dice % 64) / 64.0
	visible = false


func _process(delta: float) -> void:
	_clock += delta
	if _clock > every:
		_clock = 0.0
		_dice = hash(_dice)
		position.x = floorf(wide * (0.06 + 0.88 * (_dice % 256) / 256.0))
	position.y = 0.5 * GRAVITY * _clock * _clock
	visible = position.y < falls


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, DROP), COLOR)
