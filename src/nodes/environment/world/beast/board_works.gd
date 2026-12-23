class_name BoardWorks
extends Node2D
## Under the floor the cords of a board run over wheels. A bone on their pins keeps them together, so the board stays level.

const RADIUS := 20.5
const PIN := 12.0

@export var board: CanvasBoard
@export var wheels: Array[Node2D] = []
@export var cords: Array[Sprite2D] = []
@export var rod: Node2D

var _shown := INF


func _physics_process(_delta: float) -> void:
	var height := board.global_position.y
	if height == _shown:
		return
	_shown = height
	var turn := -height / RADIUS
	for wheel in wheels:
		wheel.rotation = turn
	for cord in cords:
		cord.region_rect.position.y = -height
	rod.position = wheels[0].position + Vector2.from_angle(turn) * PIN
