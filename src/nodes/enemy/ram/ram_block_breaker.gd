class_name RamBlockBreaker
extends RefCounted

const SMASH_PASSES := 8

var _ram: Ram
var _exceptions: Array[RID] = []
var _collision := KinematicCollision2D.new()


func _init(ram: Ram) -> void:
	_ram = ram


func smash_ahead(direction: int, distance: float, columns_left: int, last_column: int) -> Vector2i:
	var motion := Vector2(direction * (distance + 1.0), 0.0)
	var columns := 0
	for _pass in SMASH_PASSES:
		if not _ram.test_move(_ram.global_transform, motion, _collision):
			break
		var block := _collision.get_collider() as CrackedBlock
		if block == null or not block.breaks_from_dash:
			break
		var column := floori(block.global_position.x / CrackedBlock.SIZE)
		if column != last_column:
			if columns_left - columns <= 0:
				break
			columns += 1
			last_column = column
		block.break_block()
		_ram.blocks_smashed += 1
		_ram.add_collision_exception_with(block)
		_exceptions.append(block.get_rid())
		_ram.smashed_block.emit(block)
	return Vector2i(columns, last_column)


func clear_exceptions() -> void:
	for rid in _exceptions:
		PhysicsServer2D.body_remove_collision_exception(_ram.get_rid(), rid)
	_exceptions.clear()


func route_crosses_blocks(route: NavRoute, path_finder: Pathfinder) -> bool:
	if route == null or path_finder == null:
		return false
	var map := path_finder.tile_map
	var blocked := {}
	for node in _ram.get_tree().get_nodes_in_group(CrackedBlock.GROUP):
		var block := node as CrackedBlock
		if block != null and not block.is_queued_for_deletion():
			blocked[map.local_to_map(map.to_local(block.global_position))] = true
	if blocked.is_empty():
		return false
	var profile := _ram.get_movement_profile()
	for step in route.steps:
		if step.is_flight():
			for point in step.arc(profile):
				if _body_hits_cells(map, point, blocked):
					return true
		else:
			for cell in step.cells:
				if _body_hits_cells(map, path_finder.standing_position(profile, cell), blocked):
					return true
	return false


func _body_hits_cells(map: TileMapLayer, feet: Vector2, blocked: Dictionary) -> bool:
	for x in [-Ram.HALF_WIDTH + 1.0, 0.0, Ram.HALF_WIDTH - 1.0]:
		for y in [-2.0, -Ram.BACK_HEIGHT * 0.5, -Ram.BACK_HEIGHT + 2.0]:
			if blocked.has(map.local_to_map(map.to_local(feet + Vector2(x, y)))):
				return true
	return false
