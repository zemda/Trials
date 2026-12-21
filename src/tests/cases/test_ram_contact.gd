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
