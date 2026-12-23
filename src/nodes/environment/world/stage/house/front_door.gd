class_name FrontDoor
extends StaticBody2D
## The way out of the house. It opens to the side and lets the grey of the quay in.

signal opened

const TILE := 16.0
const LEAF := Color(0.27, 0.2, 0.17)
const EDGE := Color(0.7, 0.6, 0.48)
const DAY := Color(0.72, 0.8, 0.86)

## tiles, from its place up
@export var size := Vector2(1.0, 6.0)
@export var opens_in := 1.2
## tiles its light reaches into the house
@export var reaches := 12.0

var is_open := false

var _open := 0.0

@onready var _shape: CollisionShape2D = $Shape


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	var box := RectangleShape2D.new()
	box.size = size * TILE
	_shape.shape = box
	_shape.position = Vector2(size.x, -size.y) * TILE * 0.5
	reset()


func reset() -> void:
	is_open = false
	_open = 0.0
	_shape.set_deferred(&"disabled", false)
	set_process(false)
	queue_redraw()


func open() -> void:
	if is_open:
		return
	is_open = true
	opened.emit()
	_shape.set_deferred(&"disabled", true)
	set_process(true)


func _process(delta: float) -> void:
	_open = move_toward(_open, 1.0, delta / opens_in)
	queue_redraw()
	set_process(_open < 1.0)


func _draw() -> void:
	var tall := size.y * TILE
	var wide := size.x * TILE
	if _open > 0.0:
		var far := reaches * TILE * _open
		draw_polygon(PackedVector2Array([Vector2(wide, -tall), Vector2(wide, 0.0), Vector2(-far, 0.0), Vector2(-far * 0.55, -tall * 0.2)]), PackedColorArray([Color(DAY, 0.6), Color(DAY, 0.6), Color(DAY, 0.0), Color(DAY, 0.0)]))
		draw_rect(Rect2(0.0, -tall, wide, tall), Color(DAY, _open))
	var leaf := Rect2(0.0, -tall, wide * lerpf(1.0, 0.15, smoothstep(0.0, 1.0, _open)), tall)
	draw_rect(leaf, LEAF)
	draw_rect(leaf, EDGE, false, 1.5)
	draw_circle(Vector2(leaf.size.x * 0.3, tall * -0.45), 2.0, EDGE)
	draw_rect(Rect2(-3.0, -tall - 5.0, wide + 6.0, 5.0), EDGE)
