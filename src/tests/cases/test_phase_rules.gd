extends PhaseTest


func test_a_block_over_the_player_waits_and_never_ejects() -> void:
	await stage([[1, -1, -2, 2, 2]])
	var block: PhaseBlock = get_tree().get_nodes_in_group("phase_blocks").filter(func(b: PhaseBlock) -> bool: return b.group == 1)[0]
	put_player(Vector2(0.0, -1.0))
	await physics_frames(2)
	check(not block.is_solid() and block.collision_layer == 0, "the other group starts as a ghost")
	await jump_once(3)
	check(block.is_waiting() and not block.is_solid(), "a block that would swallow the player waits")
	check(block.collision_layer == 0, "a waiting block has no collision")
	var lag := 0
	var worst := 0
	var dead := false
	for tick in 90:
		await physics_frames(1)
		dead = dead or player().is_dead
		if block.is_waiting() and not block.overlaps_body():
			lag += 1
			worst = maxi(worst, lag)
		else:
			lag = 0
	check(not dead, "the player was not killed")
	check(worst <= 1, "the block turned solid within one tick of the player leaving (%d)" % worst)
	check(block.is_solid() and not block.is_waiting(), "the block ends solid")
	await settle(60)
	check_near(player().global_position.y - ORIGIN.y, -35.0, 1.0, "the player lands on top of the block it was inside")


func test_an_enemy_inside_a_block_keeps_it_waiting() -> void:
	await stage([[1, 6, -2, 2, 2]])
	var block: PhaseBlock = get_tree().get_nodes_in_group("phase_blocks").filter(func(b: PhaseBlock) -> bool: return b.group == 1)[0]
	var enemy := StaticBody2D.new()
	enemy.collision_layer = 8
	enemy.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(12.0, 20.0)
	shape.shape = rectangle
	enemy.add_child(shape)
	level.add_child(enemy)
	enemy.global_position = block.global_position
	await physics_frames(2)
	controller.swap()
	await physics_frames(5)
	check(block.is_waiting() and not block.is_solid(), "an enemy inside keeps the block waiting")
	enemy.global_position += Vector2(0.0, -200.0)
	await physics_frames(3)
	check(block.is_solid() and not block.is_waiting(), "the block turns solid after the enemy leaves")
	enemy.queue_free()


func test_a_ghost_block_never_collides_and_a_solid_one_does() -> void:
	await stage([[1, 6, -3, 2, 3], [0, 10, -3, 2, 3]])
	var solid := get_tree().get_nodes_in_group("phase_blocks").filter(func(b: PhaseBlock) -> bool: return b.group == 0 and b.position.x > ORIGIN.x + 100.0 and b.position.x < ORIGIN.x + 300.0)[0] as PhaseBlock
	var ghost := get_tree().get_nodes_in_group("phase_blocks").filter(func(b: PhaseBlock) -> bool: return b.group == 1)[0] as PhaseBlock
	check(solid.collision_layer == 1 and solid.is_solid(), "group A is solid at start")
	check(ghost.collision_layer == 0 and not ghost.is_solid(), "group B is a ghost at start")


func test_the_swap_collapses_and_snaps_in_within_a_few_ticks() -> void:
	await stage([[1, 6, -3, 2, 3]])
	var block := get_tree().get_nodes_in_group("phase_blocks").filter(func(b: PhaseBlock) -> bool: return b.group == 1)[0] as PhaseBlock
	controller.swap()
	check(block.is_solid() and block.collision_layer == 1, "the incoming block is solid on the swap tick")
	await physics_frames(4)
	check(block._anim_left == 0, "the animation is over in four ticks")


func test_death_returns_to_the_start_state() -> void:
	await stage()
	await jump_once()
	await settle()
	check(controller.group == 1, "one jump left group B")
	player().die()
	await physics_frames(150)
	check(controller.group == 0, "death restored the start group (%d)" % controller.group)
	await settle()


func test_death_returns_to_the_state_of_the_checkpoint() -> void:
	await stage()
	var checkpoint: Node2D = get_tree().get_nodes_in_group("checkpoints")[0]
	await jump_once()
	await settle()
	check(controller.group == 1, "one jump left group B")
	player().global_position = checkpoint.global_position + Vector2(0.0, -4.0)
	player().velocity = Vector2.ZERO
	await physics_frames(20)
	await jump_once()
	await settle()
	check(controller.group == 0, "second jump left group A")
	player().die()
	await physics_frames(150)
	check(controller.group == 1, "death restored the group of the checkpoint (%d)" % controller.group)
	await settle()


func test_manual_control_from_outside() -> void:
	await stage()
	controller.swap()
	check(controller.group == 1 and swaps == [1], "swap() flips the group")
	controller.set_state(1)
	controller.set_active(false)
	await jump_once()
	await settle()
	check(swaps.size() == 2, "an inactive controller ignores jumps (%s)" % [swaps])
	controller.set_active(true)
	await jump_once()
	await settle()
	check(swaps.size() == 3, "an active controller swaps again (%s)" % [swaps])


func test_a_beat_swaps_exactly_every_beat_ticks() -> void:
	await stage()
	controller.mode = PhaseController.Mode.BEAT
	controller.beat_ticks = 50
	controller.warn_ticks = 20
	controller.set_state(0)
	swaps.clear()
	var at: Array[int] = []
	controller.swapped.connect(func(_group: int) -> void: at.append(Engine.get_physics_frames()))
	await physics_frames(260)
	check(at.size() == 5, "five beats in 260 ticks (%d)" % at.size())
	for i in range(1, at.size()):
		check(at[i] - at[i - 1] == 50, "beat %d came %d ticks after the last" % [i, at[i] - at[i - 1]])


func test_the_beat_blinks_before_the_swap() -> void:
	await stage([[1, 6, -3, 2, 3]])
	var block := get_tree().get_nodes_in_group("phase_blocks").filter(func(b: PhaseBlock) -> bool: return b.group == 0)
	controller.mode = PhaseController.Mode.BEAT
	controller.beat_ticks = 60
	controller.warn_ticks = 24
	controller.set_state(0)
	var seen := {}
	for tick in 59:
		await physics_frames(1)
		seen[controller.ticks_to_swap() <= 24 and block.is_empty() == false and block[0]._warn] = true
	check(seen.has(true), "the block blinked in the warning window")
	check(seen.has(false), "the block was not blinking outside it")


func test_the_beat_restarts_from_zero_after_death() -> void:
	await stage()
	controller.mode = PhaseController.Mode.BEAT
	controller.beat_ticks = 200
	controller.warn_ticks = 20
	controller.set_state(0)
	await physics_frames(100)
	player().die()
	await physics_frames(150)
	check(controller.group == 0, "the beat group is back at the start group")
	check(controller.beat_phase < 150, "the beat phase restarted (%d)" % controller.beat_phase)


func test_a_block_freed_before_its_controller_exists_does_not_block_later_ones() -> void:
	level = await load_level(LEVEL)
	var holder := Node2D.new()
	level.add_child(holder)
	var lost := PhaseBlock.new()
	holder.add_child(lost)
	holder.free()
	await physics_frames(2)
	add_block(0, Vector2i(500, -40), Vector2i.ONE)
	await physics_frames(3)
	var controllers := get_tree().get_nodes_in_group("phase_controller").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	check(controllers.size() == 1, "a later block got no controller")
