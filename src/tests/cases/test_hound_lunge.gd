extends HoundTest

const FLAT := [
	"........................................",
	"........................................",
	"........................................",
	"S.........................P.............",
	"########################################",
]
const REACTION := 0.1


func test_the_lunge_is_announced_for_the_whole_warning() -> void:
	await host_level()
	for warning in [0.25, 0.5]:
		var made := arena(FLAT)
		await place_player(made, made.cell("P"))
		var hound := spawn(made, made.cell("S"), {"lethal": false, "lunge_warning": warning})
		hound.wake()
		var crouched := await wait_for(func() -> bool: return hound.state_name() == &"CROUCH", 10.0)
		check(crouched >= 0.0, "it crouches before lunging")
		var ticks := 0
		var shown := 0
		while hound.state_name() == &"CROUCH" and ticks < 200:
			if not hound.route_line.dots.is_empty():
				shown += 1
			ticks += 1
			await get_tree().physics_frame
		var expected := ticks_for(warning)
		check(ticks == expected, "crouch lasts %d ticks for %.2f s (got %d)" % [expected, warning, ticks])
		check(shown == ticks, "the lunge arc is drawn on every crouch tick (%d of %d)" % [shown, ticks])
		check(hound.state_name() == &"LUNGE", "the lunge follows the crouch (state %s)" % hound.state_name())
		metric("crouch_ticks_%.2f" % warning, ticks)
		await finish(made)


func test_a_jump_in_time_dodges_and_a_late_one_does_not() -> void:
	await host_level()
	for entry in [["in_time", REACTION], ["late", -1.0]]:
		var made := arena(FLAT)
		await place_player(made, made.cell("P"))
		var hound := spawn(made, made.cell("S"), {"lethal": false})
		hound.wake()
		await wait_for(func() -> bool: return hound.state_name() == &"CROUCH", 10.0)
		var delay: float = entry[1]
		if delay >= 0.0:
			await physics_frames(ticks_for(delay))
			press(&"move_up")
		await wait_for(func() -> bool: return hound.state_name() == &"RECOVER" or hound.catches > 0, 3.0)
		await physics_frames(10)
		await release_inputs()
		if entry[0] == "in_time":
			check(hound.catches == 0, "a jump %.2f s into the crouch dodges the lunge" % REACTION)
		else:
			check(hound.catches == 1, "standing still gets caught (catches %d)" % hound.catches)
		await finish(made)


func test_running_off_in_time_dodges() -> void:
	await host_level()
	var made := arena(FLAT)
	await place_player(made, made.cell("P"))
	var hound := spawn(made, made.cell("S"), {"lethal": false})
	hound.wake()
	await wait_for(func() -> bool: return hound.state_name() == &"CROUCH", 10.0)
	var gap := player().global_position.x - hound.global_position.x
	await physics_frames(ticks_for(REACTION))
	press(&"move_right")
	await wait_for(func() -> bool: return hound.state_name() == &"RECOVER" or hound.catches > 0, 3.0)
	await physics_frames(10)
	await release_inputs()
	check(hound.catches == 0, "running off %.2f s into the crouch dodges (crouched %.1f px away)" % [REACTION, gap])
	metric("crouch_gap_px", snappedf(gap, 0.1))
	await wait_for(func() -> bool: return hound.state_name() == &"HUNT", 3.0)
	check(hound.state_name() == &"HUNT", "it recovers and hunts again (state %s)" % hound.state_name())
	await finish(made)


func test_the_lunge_leads_an_approaching_player() -> void:
	await host_level()
	for entry in [["keeps_coming", false, 1], ["turns_back", true, 0]]:
		var made := arena(FLAT)
		await place_player(made, made.cell("P"))
		var hound := spawn(made, made.cell("S"), {"lethal": false})
		hound.wake()
		press(&"move_left")
		await wait_for(func() -> bool: return hound.state_name() == &"CROUCH", 10.0)
		var gap := player().global_position.x - hound.global_position.x
		await physics_frames(ticks_for(REACTION))
		if entry[1]:
			release(&"move_left")
			press(&"move_right")
		await wait_for(func() -> bool: return hound.state_name() == &"RECOVER" or hound.catches > 0, 3.0)
		await physics_frames(10)
		await release_inputs()
		var expected: int = entry[2]
		check(hound.catches == expected, "%s: caught %d times, expected %d (crouched %.1f px away)"
				% [entry[0], hound.catches, expected, gap])
		metric("%s_crouch_gap_px" % entry[0], snappedf(gap, 0.1))
		await finish(made)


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
