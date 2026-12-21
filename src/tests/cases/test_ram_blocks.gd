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
