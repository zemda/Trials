class_name WeaverDoor
extends Node2D
## It stands open with light behind it, and falls shut before he is there.

## px its leaf is up while it stands open
@export var opening := 52.0

var is_shut := false
var _leaf_at := RigSpring.new(4.5, 0.42)

@onready var _leaf: Sprite2D = $Leaf
@onready var _light: CanvasItem = $Light
@onready var _thud: AudioStreamPlayer2D = $Thud


func put(shut_already: bool) -> void:
	is_shut = shut_already
	_leaf_at.snap(0.0 if is_shut else -opening)
	_show()
	set_physics_process(false)


func shut() -> void:
	if is_shut:
		return
	is_shut = true
	_thud.play()
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_leaf_at.step(0.0, delta)
	_show()
	if absf(_leaf_at.value) < 0.1 and absf(_leaf_at.velocity) < 1.0:
		set_physics_process(false)


func _show() -> void:
	var up := clampf(-_leaf_at.value, 0.0, opening)
	var size := _leaf.texture.get_size()
	_leaf.region_rect = Rect2(0.0, up, size.x, size.y - up)
	_light.visible = up > 0.0
