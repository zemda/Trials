class_name TideLevel
extends RefCounted

var _level: Node


func _init(level: Node) -> void:
	_level = level


func node() -> Node:
	return _level


func busy() -> bool:
	return _level != null and _level.get("_is_recreating_nodes") == true


func span() -> Vector2:
	var left = _level.get("camera_limit_left") if _level else null
	var right = _level.get("camera_limit_right") if _level else null
	return Vector2(left if left != null else 0.0, right if right != null else 10000.0)


func respawn_y(fallback: float) -> float:
	var checkpoint = _level.get("_current_checkpoint")
	if checkpoint != null:
		var node := _level.get_node_or_null(checkpoint) as Node2D
		if node:
			return node.global_position.y
	var start_point = _level.get("player_start_point")
	return start_point.global_position.y if start_point else fallback
