class_name RoomTiles
extends TileMapLayer
## the ground of a room that is a scene of its own, in a level it becomes part of the one map there


func _enter_tree() -> void:
	var level := LevelManager.of(self)
	if level == null:
		return
	var ground := level.get_node("Map/base") as TileMapLayer
	var corner := ground.to_local(to_global(map_to_local(get_used_rect().position)))
	ground.set_pattern(ground.local_to_map(corner), get_pattern(get_used_cells()))
	clear()
	queue_free()
