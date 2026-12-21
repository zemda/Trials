extends TrialsTest

const ORIGIN := Vector2(0.0, -6000.0)
const LEVEL := "res://levels/level01/Level01.tscn"
const BlockScene := preload("res://nodes/environment/world/cracked_block/CrackedBlock.tscn")
const PROJECTILE := preload("res://nodes/projectile/Projectile.tscn")
var _level: Node
var _extras: Array[Node] = []
var _chest := Vector2.ZERO


func _begin() -> void:
	_level = await load_level(LEVEL)
	_chest = ORIGIN + Vector2(100.0, 0.0)


func _end() -> void:
	await release_inputs()
	for node in _extras:
		if is_instance_valid(node):
			node.queue_free()
	_extras.clear()
	await physics_frames(2)


func _add(node: Node, at: Vector2) -> Node:
	_level.add_child(node)
	node.global_position = at
	_extras.append(node)
	return node


func _block(at: Vector2, from_blast := true, from_dash := true, from_projectile := true) -> CrackedBlock:
	var block: CrackedBlock = BlockScene.instantiate()
	block.breaks_from_blast = from_blast
	block.breaks_from_dash = from_dash
	block.breaks_from_projectile = from_projectile
	return _add(block, at) as CrackedBlock


func _floor() -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(2000.0, 32.0)
	shape.shape = rectangle
	body.add_child(shape)
	_add(body, ORIGIN + Vector2(0.0, 16.0))


func _gone(node) -> bool:
	return not is_instance_valid(node) or node.is_queued_for_deletion()


func test_the_player_cannot_walk_through_or_break_a_block() -> void:
	await _begin()
	_floor()
	var wall: Array[CrackedBlock] = []
	for i in 6:
		wall.append(_block(ORIGIN + Vector2(100.0, -8.0 - 16.0 * i)))
	player().global_position = ORIGIN
	player().velocity = Vector2.ZERO
	await physics_frames(10)
	press("move_right")
	await physics_frames(120)
	check(player().global_position.x < 100.0 - 8.0, "the player is stopped by the wall (x %.1f)" % player().global_position.x)
	press("move_up")
	await physics_frames(60)
	await release_inputs()
	check(player().global_position.x < 100.0 - 8.0, "jumping into it does not get through (x %.1f)" % player().global_position.x)
	check(wall.all(func(b): return not _gone(b)), "nothing broke")
	await _end()


func _shoot(block_x: float, from_projectile: bool) -> Array:
	var block := _block(ORIGIN + Vector2(block_x, -40.0), true, true, from_projectile)
	var shot: Node = PROJECTILE.instantiate()
	_add(shot, ORIGIN + Vector2(block_x - 60.0, -40.0))
	shot.velocity = Vector2(600.0, -100.0)
	await physics_frames(40)
	return [block, shot]


func test_a_projectile_breaks_a_block_and_is_used_up() -> void:
	await _begin()
	var result := await _shoot(100.0, true)
	check(_gone(result[0]), "the projectile broke the block")
	check(_gone(result[1]), "the projectile is gone")
	await _end()
