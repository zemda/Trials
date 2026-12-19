class_name TideLevel
extends RefCounted

var _level: Node


func _init(level: Node) -> void:
	_level = level


func node() -> Node:
	return _level


func busy() -> bool:
	var manager := _level as LevelManager
	return manager != null and manager.is_respawning()


func span() -> Vector2:
	var left = _level.get("camera_limit_left") if _level else null
	var right = _level.get("camera_limit_right") if _level else null
	return Vector2(left if left != null else 0.0, right if right != null else 10000.0)


func respawn_y(fallback: float) -> float:
	var manager := _level as LevelManager
	return manager.respawn_position().y if manager else fallback
