extends RamTest

const WALL := [
	"#....................................#",
	"#....................................#",
	"#....................................#",
	"#.................###.........#......#",
	"#.................BBB.........#......#",
	"#.................BBB.........#......#",
	"#....R............BBB.........#......#",
	"######################################",
]
const HOME_BEHIND_BLOCKS := [
	"#....................................#",
	"#######..............................#",
	"#.P..................................#",
	"#######...........###................#",
	"#.................BBB................#",
	"#.................BBB................#",
	"#...........H.....BBB.....R..........#",
	"######################################",
]


func _bait(ram: Ram, made: NavArena) -> void:
	var ground := floor_y(made, 7)
	await stand(ram.global_position.x + 120.0, ground, 0)
	await wait_for(state_is(ram, &"WINDUP"), 1.0)
	await stand(ram.global_position.x - 60.0, ground - 64.0, 0)


func test_smashes_through_three_columns_and_slows() -> void:
	await host_level()
	var made := arena(WALL)
	var ram := spawn(made, made.cell("R"))
	await physics_frames(2)
	check(blocks(made).size() == 9, "nine cracked blocks to start with")
	var columns: Array[int] = []
	ram.smashed_block.connect(func(block: CrackedBlock) -> void:
		var column := floori(block.global_position.x / CrackedBlock.SIZE)
		if not columns.has(column):
			columns.append(column))
	await _bait(ram, made)
	await wait_for(state_is(ram, &"CHARGE"), 1.0)
	var speed_at_stopper := 0.0
	while ram.is_charging():
		speed_at_stopper = absf(ram.velocity.x) if absf(ram.velocity.x) > 0.0 else speed_at_stopper
		await get_tree().physics_frame
	await physics_frames(2)
	var kept := pow(1.0 - ram.block_slowdown, 3)
	metric("blocks_smashed", ram.blocks_smashed)
	metric("speed_after_wall", snappedf(speed_at_stopper, 0.1))
	check(blocks(made).is_empty(), "every block of the wall is broken (%d left)" % blocks(made).size())
	check(ram.blocks_smashed == 9 and columns.size() == 3, "nine blocks in three columns (%d, %d)" % [ram.blocks_smashed, columns.size()])
	check_near(speed_at_stopper, ram.charge_speed * kept, 1.0, "each column takes its share of the speed")
	check(ram.is_stunned(), "it keeps going until the far wall dazes it (state %s)" % ram.state_name())
	var stopper := made.center(made.cell("R") + Vector2i(25, 0)).x - 8.0
	check_near(ram.global_position.x + Ram.HALF_WIDTH, stopper, 1.0, "it stops against the far wall")
	check(ram.get_collision_exceptions().is_empty(), "no collision exceptions outlive the charge")
	await finish(made)


func test_more_columns_than_it_can_break_stop_it_like_a_wall() -> void:
	await host_level()
	var made := arena(WALL)
	var ram := spawn(made, made.cell("R"), {"breaks_blocks": 2})
	await physics_frames(2)
	await _bait(ram, made)
	check(await wait_for(state_is(ram, &"STUN"), 3.0) >= 0, "the third column dazes it")
	await physics_frames(2)
	var left := blocks(made)
	check(left.size() == 3, "the third column stands (%d blocks left)" % left.size())
	var third := made.center(made.cell("R") + Vector2i(15, 0)).x - 8.0
	check_near(ram.global_position.x + Ram.HALF_WIDTH, third, 1.0, "it stops against the third column")
	await finish(made)


func test_walks_home_only_once_the_blocks_are_gone() -> void:
	await host_level()
	var made := arena(HOME_BEHIND_BLOCKS)
	var ram := spawn(made, made.cell("H"))
	await stand(made.center(made.cell("P")).x, floor_y(made, 3), 2)
	await physics_frames(2)
	var home := ram.home
	var away := feet(made, made.cell("R"))
	ram.global_position = away
	ram.reset_physics_interpolation()
	var profile := ram.get_movement_profile()
	await wait_for(func() -> bool: return made.pathfinder().is_ready_for(profile), 5.0)
	var returns := 0
	var last := ram.state_name()
	for tick in ticks_for(2.5):
		await get_tree().physics_frame
		if ram.state_name() == &"RETURN" and last != &"RETURN":
			returns += 1
		last = ram.state_name()
	check(returns >= 1, "it tries to go home")
	check(absf(ram.global_position.x - away.x) < 4.0, "it will not walk into the cracked blocks (moved %.1f px)" % (ram.global_position.x - away.x))
	for block in blocks(made):
		block.break_block()
	var ticks := await wait_for(func() -> bool: return absf(ram.global_position.x - home.x) <= Ram.HOME_SLACK, 8.0)
	metric("ticks_home_after_break", ticks)
	check(ticks >= 0, "once the blocks are broken it walks home (%.1f px from home)" % absf(ram.global_position.x - home.x))
	await finish(made)
