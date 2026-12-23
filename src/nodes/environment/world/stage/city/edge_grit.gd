class_name EdgeGrit
extends Node2D
## Stone that moves outside the picture sends grit in from that edge.

## px beyond the edge
@export var reach := 420.0
@export var left: CPUParticles2D
@export var right: CPUParticles2D

var _stones: Array[UnseenStone] = []


func _enter_tree() -> void:
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	_stones.assign(LevelManager.of(self).find_children("*", "UnseenStone", true, false))


func _physics_process(_delta: float) -> void:
	var view := DepthPlane.view_rect(get_viewport())
	left.emitting = _comes(left, view.position.x, -1.0)
	right.emitting = _comes(right, view.end.x, 1.0)


func _comes(grit: CPUParticles2D, edge: float, side: float) -> bool:
	for stone in _stones:
		var from := stone.dust.global_position
		var away := (from.x - edge) * side
		if stone.dust.emitting and away > 0.0 and away < reach:
			grit.global_position = Vector2(edge, from.y)
			return true
	return false
