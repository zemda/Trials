extends TrialsTest

const ORIGIN := Vector2(0.0, -6000.0)
const LEVEL := "res://levels/level01/Level01.tscn"
const BlockScene := preload("res://nodes/environment/world/cracked_block/CrackedBlock.tscn")
const WISP_SCENE := preload("res://nodes/enemy/wisp/Wisp.tscn")
const ASSASSIN := "res://nodes/enemy/assassin/Assassin.tscn"
const PROJECTILE := preload("res://nodes/projectile/Projectile.tscn")
const CHEST := Vector2(0.0, -14.0)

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


func _hold(frames: int) -> void:
	for i in frames:
		player().global_position = _chest - CHEST
		player().velocity = Vector2.ZERO
		await get_tree().physics_frame


func _wisp() -> Wisp:
	var wisp: Wisp = WISP_SCENE.instantiate()
	_add(wisp, ORIGIN)
	wisp.sight_range = 600.0
	await _hold(2)
	return wisp


func _dash_through(wisp: Wisp) -> void:
	for i in 120:
		if wisp.fsm.current_state.state_name == &"AIM":
			break
		await _hold(1)
	for i in 120:
		if wisp.aim_locked:
			break
		await _hold(1)
	_chest = ORIGIN + Vector2(0.0, 150.0)
	for i in 180:
		await _hold(1)
		if wisp.fsm.current_state.state_name == &"RECOVER":
			break
	await _hold(3)


func _wall_of(count: int, first_x: float, from_dash := true) -> Array[CrackedBlock]:
	var blocks: Array[CrackedBlock] = []
	for i in count:
		blocks.append(_block(ORIGIN + Vector2(first_x + 16.0 * i, 0.0), true, from_dash))
	return blocks


func _broken(blocks: Array[CrackedBlock]) -> int:
	var count := 0
	for block in blocks:
		if _gone(block):
			count += 1
	return count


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


func test_a_projectile_is_stopped_when_its_switch_is_off() -> void:
	await _begin()
	var result := await _shoot(100.0, false)
	check(not _gone(result[0]), "the block survives")
	check(_gone(result[1]), "the projectile is stopped")
	await _end()


func _blast(offsets: Array, switches: Array) -> Array:
	var assassin: Assasin = load(ASSASSIN).instantiate()
	assassin._gravity_enabled = false
	_add(assassin, ORIGIN + Vector2(0.0, -200.0))
	assassin.init_references(null, player(), null)
	assassin.fsm.process_mode = Node.PROCESS_MODE_DISABLED
	var blocks: Array = []
	for i in offsets.size():
		blocks.append(_block(assassin.global_position + offsets[i], switches[i]))
	await physics_frames(5)
	assassin.fuse_time = 0.0
	assassin.fsm.process_mode = Node.PROCESS_MODE_INHERIT
	assassin.fsm.change_state_to(assassin.fsm.states.EXPLODE)
	await physics_frames(4)
	return [assassin, blocks]


func test_blast_breaks_blocks_inside_the_radius_only() -> void:
	await _begin()
	var sample := load(ASSASSIN).instantiate() as Assasin
	var radius: float = sample.blast_radius
	sample.free()
	var result := await _blast([Vector2(radius - 0.5, 0.0), Vector2(-radius - 0.5, 0.0), Vector2(0.0, -radius + 0.5), Vector2(0.0, radius + 20.0)], [true, true, true, true])
	var blocks: Array = result[1]
	check(_gone(blocks[0]), "a block just inside the radius breaks")
	check(not _gone(blocks[1]), "a block just outside the radius stays")
	check(_gone(blocks[2]), "the radius works upwards too")
	check(not _gone(blocks[3]), "far below stays")
	metric("blast_radius_px", radius)
	await _end()


func test_blast_switch_off_keeps_the_block() -> void:
	await _begin()
	var result := await _blast([Vector2(20.0, 0.0), Vector2(-20.0, 0.0)], [false, true])
	check(not _gone(result[1][0]), "breaks_from_blast = false survives the blast")
	check(_gone(result[1][1]), "its neighbour with the switch on breaks")
	await _end()


func test_a_wisp_dash_breaks_up_to_two_blocks_and_stops() -> void:
	for thickness in [1, 2, 3, 4]:
		await _begin()
		var wisp := await _wisp()
		var blocks := _wall_of(thickness, 140.0)
		await _dash_through(wisp)
		var broken := _broken(blocks)
		metric("wisp_broken_of_%d_thick" % thickness, broken)
		check(broken == mini(thickness, wisp.breaks_blocks), "thickness %d: %d broken" % [thickness, broken])
		check(wisp.global_position.x < 140.0, "it stopped at the wall (x %.1f)" % wisp.global_position.x)
		check(wisp.fsm.current_state.state_name != &"DASH", "the dash ended")
		await _end()


func test_a_wisp_breaks_more_when_breaks_blocks_is_raised() -> void:
	await _begin()
	var wisp := await _wisp()
	wisp.breaks_blocks = 4
	var blocks := _wall_of(4, 140.0)
	await _dash_through(wisp)
	check(_broken(blocks) == 4, "four of four break (%d)" % _broken(blocks))
	await _end()


func test_a_wisp_does_not_break_what_is_beyond_its_dash() -> void:
	await _begin()
	var wisp := await _wisp()
	var blocks := _wall_of(1, 140.0 + wisp.dash_distance)
	await _dash_through(wisp)
	check(wisp.global_position.x > 100.0, "the dash did happen (x %.1f)" % wisp.global_position.x)
	check(_broken(blocks) == 0, "out of reach, nothing breaks")
	await _end()


func test_a_wisp_dash_switch_off_keeps_the_block() -> void:
	await _begin()
	var wisp := await _wisp()
	var blocks := _wall_of(2, 140.0, false)
	await _dash_through(wisp)
	check(wisp.global_position.x > 100.0, "the dash did happen")
	check(_broken(blocks) == 0, "breaks_from_dash = false survives")
	check(wisp.global_position.x < 140.0, "and it still stops there (x %.1f)" % wisp.global_position.x)
	await _end()


func test_blocks_come_back_with_their_switches_after_a_death() -> void:
	await _begin()
	var a := ORIGIN + Vector2(0.0, -300.0)
	var b := ORIGIN + Vector2(16.0, -300.0)
	_block(a, false, false, true)
	var lost := _block(b)
	var manager = get_tree().get_first_node_in_group("level_manager")
	manager._store_initial_level_state()
	lost.break_block()
	await physics_frames(2)
	check(_gone(lost), "broken")
	player().die()
	await physics_frames(120)
	var at_a := 0
	var at_b := 0
	for block in get_tree().get_nodes_in_group("cracked_blocks"):
		if _gone(block):
			continue
		if block.global_position.distance_to(a) < 1.0:
			at_a += 1
			check(not block.breaks_from_blast and not block.breaks_from_dash and block.breaks_from_projectile, "the switches survive")
		if block.global_position.distance_to(b) < 1.0:
			at_b += 1
	check(at_a == 1 and at_b == 1, "both blocks are back exactly once (%d, %d)" % [at_a, at_b])
	for block in get_tree().get_nodes_in_group("cracked_blocks"):
		block.queue_free()
	await _end()


func test_an_assassin_meets_a_block_in_its_way() -> void:
	await _begin()
	for enemy in get_tree().get_nodes_in_group("Enemies"):
		enemy.queue_free()
	var level_manager: PathfinderManager = _level.get_node_or_null("Pathfinder")
	if level_manager != null:
		level_manager.unregister_characters()
	var rows := [
		"..........................",
		"..........................",
		"..........................",
		"..........................",
		"S.........P...............",
		"##########################",
	]
	var arena := NavArena.create(self, rows, Vector2i(-400, -200), Vector2.ZERO, false, false)
	arena.manager.set_player(player())
	var start := player().global_position
	GameManager.place_player_in_level(arena.center(arena.cell("P")), true)
	await physics_frames(30)
	var enemy := arena.spawn(ASSASSIN, arena.cell("S"))
	(enemy as Assasin).should_wander = false
	for i in 300:
		await get_tree().physics_frame
		if enemy.global_position.x > arena.center(arena.cell("S")).x + 32.0:
			break
	var blocks: Array[CrackedBlock] = []
	for row in 5:
		var block: CrackedBlock = BlockScene.instantiate()
		block.breaks_from_blast = false
		arena.add_child(block)
		block.global_position = arena.center(Vector2i(arena.cell("S").x + 6, arena.cell("S").y - row))
		blocks.append(block)
	var wall_x := blocks[0].global_position.x
	var flips := 0
	var last_sign := 0
	var furthest := -INF
	var exploded := false
	for i in 600:
		await get_tree().physics_frame
		if not is_instance_valid(enemy):
			break
		furthest = maxf(furthest, enemy.global_position.x)
		var sign_now := int(signf(enemy.velocity.x))
		if sign_now != 0 and last_sign != 0 and sign_now != last_sign:
			flips += 1
		if sign_now != 0:
			last_sign = sign_now
		if enemy.fsm.current_state.name == "state_explode":
			exploded = true
			break
	metric("assassin_at_block_direction_flips", flips)
	metric("assassin_at_block_exploded", int(exploded))
	metric("assassin_at_block_gap_to_wall_px", snappedf(wall_x - 8.0 - furthest, 0.1))
	check(furthest < wall_x, "the assassin does not pass through the blocks (x %.1f, wall %.1f)" % [furthest, wall_x])
	check(furthest > wall_x - 80.0, "it did walk up to the blocks (x %.1f, wall %.1f)" % [furthest, wall_x])
	for block in blocks:
		check(not _gone(block), "a block with its blast switch off survives")
	GameManager.place_player_in_level(start, true)
	arena.queue_free()
	await _end()
