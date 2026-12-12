class_name TideGate
extends Area2D

enum Mode { SET_SPEED, PAUSE }

@export var mode: Mode = Mode.SET_SPEED
## New speed in px/s, or seconds of pause.
@export var value: float = 20.0
@export var size: Vector2 = Vector2(32, 64)

var _used := false


func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = size
	$Shape.shape = shape
	body_entered.connect(_on_body_entered)
	var player := GameManager.get_player()
	if player:
		player.player_death.connect(func(): _used = false)


func _on_body_entered(body: Node2D) -> void:
	if _used or not body is Player:
		return
	var tide := get_tree().get_first_node_in_group("tide") as Tide
	if tide == null:
		return
	_used = true
	if mode == Mode.SET_SPEED:
		tide.set_speed(value)
	else:
		tide.pause_for(value)
