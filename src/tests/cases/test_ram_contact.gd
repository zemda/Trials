extends RamTest

const FLAT := [
	"#..................................................#",
	"#..................................................#",
	"#..................................................#",
	"#..................................................#",
	"#..................................................#",
	"#..................................................#",
	"#....R.............................................#",
	"####################################################",
]
const SHORT := [
	"#.....................#",
	"#.....................#",
	"#.....................#",
	"#.....................#",
	"#.....................#",
	"#.....................#",
	"#....R................#",
	"#######################",
]


func test_a_charge_throws_the_player() -> void:
	await host_level()
	var made := arena(FLAT)
	var ram := spawn(made, made.cell("R"))
	await physics_frames(2)
	deaths = 0
	await stand(ram.global_position.x + 150.0, floor_y(made, 7), 0)
	var hit := await wait_for(func() -> bool: return ram.hits > 0, 3.0)
	check(hit >= 0, "the charge connects")
	await get_tree().physics_frame
	var thrown := player().velocity
	metric("throw_velocity", thrown.round())
	check(knocked(), "the player is knocked back")
	check(thrown.x > 250.0 and thrown.y < -300.0, "hard, forward and up (%s)" % thrown)
	check(deaths == 0 and not player().is_dead, "a plain ram does not kill")
	await physics_frames(30)
	check(ram.hits == 1, "one charge hits once (%d)" % ram.hits)
	await finish(made)


func test_a_lethal_charge_kills() -> void:
	await host_level()
	var made := arena(FLAT)
	var ram := spawn(made, made.cell("R"), {"lethal": true})
	await physics_frames(2)
	deaths = 0
	await stand(ram.global_position.x + 150.0, floor_y(made, 7), 0)
	check(await wait_for(func() -> bool: return deaths > 0, 3.0) >= 0, "the charge kills the player")
	check(ram.hits == 1, "it registered the hit")
	await physics_frames(60)
	await finish(made)


func test_touching_it_is_harmless_unless_it_charges() -> void:
	await host_level()
	var made := arena(SHORT)
	var ground := floor_y(made, 7)
	var ram := spawn(made, made.cell("R") + Vector2i(4, 0), {"sees_behind": false})
	await physics_frames(2)
	deaths = 0
	await stand(ram.global_position.x - 20.0, ground, 0)
	var harmed := false
	for tick in 60:
		await get_tree().physics_frame
		harmed = harmed or knocked() or player().is_dead
	check(not harmed and ram.state_name() == &"IDLE", "leaning on its rump while it stands is harmless (state %s)" % ram.state_name())

	await stand(ram.global_position.x + 12.0, ground, 0)
	await wait_for(state_is(ram, &"WINDUP"), 0.5)
	while ram.state_name() == &"WINDUP":
		harmed = harmed or knocked() or player().is_dead
		check(not ram.is_harmful(), "a winding-up ram is not harmful")
		await get_tree().physics_frame
	check(not harmed, "standing in its face during the whole wind-up is harmless")

	await stand(ram.global_position.x - 80.0, ground - 64.0, 0)
	check(await wait_for(state_is(ram, &"STUN"), 3.0) >= 0, "it charges into the wall and is dazed")
	calm_player()
	await stand(ram.global_position.x - 60.0, ground, 2)
	press(&"move_right")
	for tick in 40:
		await get_tree().physics_frame
		harmed = harmed or knocked() or player().is_dead
	release(&"move_right")
	press(&"move_left")
	for tick in 40:
		await get_tree().physics_frame
		harmed = harmed or knocked() or player().is_dead
	release(&"move_left")
	check(ram.is_stunned(), "it is still dazed")
	check(not harmed and deaths == 0, "walking through a dazed ram and back is harmless")
	check(not ram.is_harmful(), "a dazed ram is not harmful")
	await finish(made)


func test_jumping_over_the_charge_dodges_it() -> void:
	await host_level()
	var made := arena(FLAT)
	var ram := spawn(made, made.cell("R"))
	await physics_frames(2)
	await stand(ram.global_position.x + 220.0, floor_y(made, 7), 2)
	await wait_for(state_is(ram, &"CHARGE"), 2.0)
	await wait_for(func() -> bool: return player().global_position.x - (ram.global_position.x + Ram.HALF_WIDTH) < 110.0, 2.0)
	await between_ticks()
	press(&"move_up")
	var cleared := false
	for tick in 50:
		await get_tree().physics_frame
		cleared = cleared or player().global_position.x < ram.global_position.x - Ram.HALF_WIDTH
	release(&"move_up")
	await physics_frames(20)
	check(ram.hits == 0 and not knocked(), "a jump over the charge is not hit")
	check(cleared, "the ram passed under the player")
	await finish(made)
