class_name FrontDoor
extends StaticBody2D
## The way out of the house. It opens to the side and lets the grey of the quay in.

signal opened

const TILE := 16.0
## the leaf in the light of the quay
const DAYLIT := Color(1.35, 1.6, 1.85)

## tiles, from its place up
@export var size := Vector2(1.0, 6.0)
@export var opens_in := 1.2

var is_open := false

var _open := 0.0

@onready var _shape: CollisionShape2D = $Shape
@onready var _leaf: Sprite2D = $Leaf
@onready var _day: CanvasItem = $Day
@onready var _mist: CPUParticles2D = $Mist
@onready var _sea: AudioStreamPlayer2D = $Sea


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
	_mist.emitting = false
	_sea.stop()
	_show()


func open() -> void:
	if is_open:
		return
	is_open = true
	opened.emit()
	_shape.set_deferred(&"disabled", true)
	set_process(true)
	_mist.emitting = true
	_sea.play()


func _process(delta: float) -> void:
	_open = move_toward(_open, 1.0, delta / opens_in)
	_show()
	set_process(_open < 1.0)


func _show() -> void:
	var way := ease(_open, 0.4)
	_leaf.frame = roundi(way * (_leaf.hframes - 1))
	_leaf.modulate = Color.WHITE.lerp(DAYLIT, way)
	_day.modulate.a = way
	_day.visible = way > 0.0
