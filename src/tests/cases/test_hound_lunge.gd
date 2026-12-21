extends HoundTest

const FLAT := [
	"........................................",
	"........................................",
	"........................................",
	"S.........................P.............",
	"########################################",
]


func test_lethal_kills_and_harmless_knocks_back() -> void:
	await host_level()
	var made := arena(FLAT)
	await place_player(made, made.cell("P"))
	var hound := spawn(made, made.cell("S"), {"lethal": false})
	hound.wake()
	var player_x := player().global_position.x
	await wait_for(func() -> bool: return hound.catches > 0, 10.0)
	await get_tree().physics_frame
	check(hound.catches == 1, "the harmless lunge connects")
	check(not player().is_dead, "the harmless lunge does not kill")
	check(player().velocity.x > 0.0 and player().velocity.y < 0.0, "it throws the player away and up (velocity %s)"
			% player().velocity)
	await physics_frames(30)
	check(player().global_position.x > player_x + 4.0, "the player is pushed back (moved %.1f px)"
			% (player().global_position.x - player_x))
	await finish(made)

	made = arena(FLAT)
	await place_player(made, made.cell("P"))
	hound = spawn(made, made.cell("S"))
	var deaths := [0]
	var count := func() -> void: deaths[0] += 1
	player().player_death.connect(count)
	hound.wake()
	await wait_for(func() -> bool: return hound.catches > 0, 10.0)
	await physics_frames(2)
	check(hound.lethal, "hounds are lethal by default")
	check(deaths[0] == 1, "the lethal lunge kills once (deaths %d)" % deaths[0])
	player().player_death.disconnect(count)
	await physics_frames(60)
	player().is_dead = false
	await finish(made)
