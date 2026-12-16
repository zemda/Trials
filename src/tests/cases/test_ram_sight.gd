extends RamTest

const FLAT := [
	"#..................................................#",
	"#..................................................#",
	"#..................................................#",
	"#..................................................#",
	"#..................................................#",
	"#..................................................#",
	"#...............R..................................#",
	"####################################################",
]
const STEP := [
	"#..................................................#",
	"#..................................................#",
	"#..................................................#",
	"#..................................................#",
	"#..................................................#",
	"#..................................................#",
	"#...............R..........#################.......#",
	"####################################################",
]
const LOW_WALL := [
	"#..................................................#",
	"#..................................................#",
	"#..................................................#",
	"#..................................................#",
	"#..................................................#",
	"#..................................................#",
	"#...............R......#...........................#",
	"####################################################",
]


func test_sees_on_its_level_within_range() -> void:
	await host_level()
	var made := arena(FLAT)
	var ram := spawn(made, made.cell("R"), {"sees_behind": false})
	var ground := floor_y(made, 7)
	await stand(ram.global_position.x + 300.0, ground)
	await physics_frames(2)
	for dx in [40.0, 120.0, 200.0, 223.0]:
		await stand(ram.global_position.x + dx, ground, 1)
		check(ram.sees(player()), "it sees the player %d px ahead" % dx)
	for dx in [226.0, 260.0, 400.0]:
		await stand(ram.global_position.x + dx, ground, 1)
		check(not ram.sees(player()), "it does not see the player %d px ahead" % dx)
	check(ram.state_name() == &"IDLE" or ram.state_name() == &"WINDUP", "it is idle or winding up (state %s)" % ram.state_name())
	await finish(made)


func test_winds_up_the_tick_the_player_comes_in_range() -> void:
	await host_level()
	var made := arena(FLAT)
	var ram := spawn(made, made.cell("R"), {"sees_behind": false})
	var ground := floor_y(made, 7)
	await stand(ram.global_position.x + 260.0, ground, 30)
	check(ram.state_name() == &"IDLE", "it ignores a player out of range (state %s)" % ram.state_name())
	await stand(ram.global_position.x + 200.0, ground, 0)
	var ticks := await wait_for(state_is(ram, &"WINDUP"), 0.5)
	metric("ticks_to_notice", ticks)
	check(ticks >= 0 and ticks <= 2, "it starts the wind-up at once (%d ticks)" % ticks)
	await finish(made)


func test_level_band_decides_who_is_on_its_level() -> void:
	await host_level()
	var made := arena(STEP)
	var ram := spawn(made, made.cell("R"))
	var step_top := floor_y(made, 6)
	await stand(ram.global_position.x + 180.0, step_top, 30)
	check(not ram.sees(player()), "a player one tile up is not on its level")
	check(ram.state_name() == &"IDLE", "it does not wind up at a player one tile up (state %s)" % ram.state_name())
	ram.level_band = 20.0
	check(not ram.sees(player()), "a wider band does not help: the step blocks its lane")
	var ground := floor_y(made, 7)
	ram.level_band = 12.0
	await stand(ram.global_position.x + 80.0, ground - 10.0, 0)
	check(ram.sees(player()), "a player hopping 10 px over its floor is on its level")
	await stand(ram.global_position.x + 80.0, ground - 14.0, 0)
	check(not ram.sees(player()), "a player 14 px over its floor is not")
	await finish(made)


func test_anything_solid_in_its_lane_blocks_sight() -> void:
	await host_level()
	var made := arena(LOW_WALL)
	var ram := spawn(made, made.cell("R"))
	var ground := floor_y(made, 7)
	await stand(ram.global_position.x + 160.0, ground, 30)
	check(not ram.sees(player()), "a one-tile block in its lane hides the player")
	check(ram.state_name() == &"IDLE", "it stays idle (state %s)" % ram.state_name())
	await stand(ram.global_position.x + 80.0, ground, 2)
	check(ram.sees(player()), "on its side of the block the player is seen")
	await finish(made)


func test_blind_behind_unless_told_otherwise() -> void:
	await host_level()
	var made := arena(FLAT)
	var ram := spawn(made, made.cell("R") + Vector2i(14, 0), {"sees_behind": false, "start_facing": 1})
	var ground := floor_y(made, 7)
	await stand(ram.global_position.x - 120.0, ground, 40)
	check(not ram.sees(player()), "it does not see a player behind it")
	check(ram.state_name() == &"IDLE" and ram.facing == 1, "it keeps facing away (state %s, facing %d)" % [ram.state_name(), ram.facing])
	await finish(made)

	made = arena(FLAT)
	ram = spawn(made, made.cell("R") + Vector2i(14, 0), {"sees_behind": true, "start_facing": 1})
	await stand(ram.global_position.x - 120.0, ground, 0)
	var ticks := await wait_for(state_is(ram, &"WINDUP"), 0.5)
	check(ticks >= 0, "it notices a player behind it")
	check(ram.charge_direction == -1 and ram.facing == -1, "it turns to face the player (direction %d)" % ram.charge_direction)
	await finish(made)
