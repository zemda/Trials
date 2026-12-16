extends RamTest

const LANE := [
	"#.........................................#",
	"#.........................................#",
	"#.........................................#",
	"#.........................................#",
	"#.........................................#",
	"#.........................................#",
	"#....R....................................#",
	"###########################################",
]
const HIGH_EXIT := [
	"#.........................................#",
	"#.........................................#",
	"#.........................................#",
	"#.................................L.......#",
	"#.............................#############",
	"#.............................#############",
	"#.............................#############",
	"#.............................#############",
	"#.............................#############",
	"#....R........................#############",
	"###########################################",
]


func hop_on(ram: Ram) -> int:
	await between_ticks()
	press(&"move_up")
	press(&"move_left" if ram.global_position.x < player().global_position.x else &"move_right")
	var landed := -1
	for tick in 60:
		await get_tree().physics_frame
		if tick == 6:
			release(&"move_up")
		if tick == 10:
			await release_inputs()
		if ram.carries(player()):
			landed = tick
			break
	await release_inputs()
	return landed


func ride(ram: Ram, until: Callable, limit: int) -> Dictionary:
	var result := {"ticks": 0, "carried": 0, "worst_feet": 0.0, "lowest_offset": INF, "highest_offset": -INF,
			"knocked": false, "start_offset": player().global_position.x - ram.global_position.x}
	while not until.call() and result["ticks"] < limit:
		await get_tree().physics_frame
		result["ticks"] += 1
		var body := ram.player_body(player())
		result["carried"] += 1 if ram.carries(player()) else 0
		result["worst_feet"] = maxf(result["worst_feet"], absf(body.end.y - ram.back_top()))
		var offset := player().global_position.x - ram.global_position.x
		result["lowest_offset"] = minf(result["lowest_offset"], offset)
		result["highest_offset"] = maxf(result["highest_offset"], offset)
		result["knocked"] = result["knocked"] or knocked() or player().is_dead
	return result


func test_hops_on_during_the_windup_and_rides_the_whole_charge() -> void:
	await host_level()
	var made := arena(LANE)
	var ground := floor_y(made, 7)
	var ram := spawn(made, made.cell("R"))
	await physics_frames(2)
	await stand(ram.global_position.x + Ram.HALF_WIDTH + 9.0, ground, 2)
	await wait_for(state_is(ram, &"WINDUP"), 1.0)
	var landed := await hop_on(ram)
	metric("hop_on_ticks", landed)
	check(landed >= 0 and ram.state_name() == &"WINDUP", "a short hop back lands on its back before the wind-up ends (tick %d)" % landed)
	await wait_for(state_is(ram, &"CHARGE"), 1.0)
	var charge := await ride(ram, func() -> bool: return not ram.is_charging(), 300)
	var stun := await ride(ram, func() -> bool: return ram.state_name() == &"IDLE", 400)
	var lag: float = ram.charge_speed / Engine.physics_ticks_per_second
	metric("charge_ticks", charge["ticks"])
	metric("feet_off_back_px", snappedf(maxf(charge["worst_feet"], stun["worst_feet"]), 0.01))
	metric("offset_range_px", [snappedf(charge["lowest_offset"], 0.01), snappedf(charge["highest_offset"], 0.01)])
	check(ram.is_on_floor() and ram.walls == 1, "the charge ended against the wall")
	check(charge["carried"] == charge["ticks"] and stun["carried"] == stun["ticks"], "carried on every tick of the charge and the daze")
	check(charge["worst_feet"] < 0.6 and stun["worst_feet"] < 0.6, "the feet never sink into the back or lift off it")
	check(charge["lowest_offset"] >= charge["start_offset"] - lag - 0.5 and charge["highest_offset"] <= charge["start_offset"] + 0.5,
			"the rider lags at most one tick of motion behind (offsets %.2f..%.2f, start %.2f)" % [charge["lowest_offset"], charge["highest_offset"], charge["start_offset"]])
	var end_offset := player().global_position.x - ram.global_position.x
	metric("end_offset_vs_boarding_px", snappedf(end_offset - charge["start_offset"], 0.01))
	check(end_offset >= charge["start_offset"] - lag - 0.5 and end_offset <= charge["start_offset"] + 0.5 and ram.carries(player()),
			"the hard stop neither throws the rider nor drops them (%.2f px from where they boarded)" % (end_offset - charge["start_offset"]))
	check(not charge["knocked"] and not stun["knocked"] and ram.hits == 0, "the rider is never hit")
	await finish(made)


func test_rides_across_spikes_unhurt() -> void:
	await host_level()
	var made := arena(LANE)
	var ground := floor_y(made, 7)
	spikes(made, made.cell("R") + Vector2i(5, 0), 28)
	var ram := spawn(made, made.cell("R"))
	await physics_frames(2)
	deaths = 0
	await stand(ram.global_position.x + Ram.HALF_WIDTH + 9.0, ground, 2)
	await wait_for(state_is(ram, &"WINDUP"), 1.0)
	check(await hop_on(ram) >= 0, "it boards")
	await wait_for(state_is(ram, &"CHARGE"), 1.0)
	var trip := await ride(ram, func() -> bool: return not ram.is_charging(), 300)
	await physics_frames(10)
	var far_end := made.center(made.cell("R") + Vector2i(32, 0)).x
	check(player().global_position.x > far_end, "it carried the player past the spikes")
	check(deaths == 0 and not trip["knocked"], "the player crossed the spikes unhurt")
	check(not ram.is_dead() and ram.is_stunned(), "spikes do not hurt the ram (state %s)" % ram.state_name())
	await finish(made)


func test_its_back_carries_while_it_walks() -> void:
	await host_level()
	var made := arena(LANE)
	var ram := spawn(made, made.cell("R") + Vector2i(10, 0), {"patrol_distance": 40.0})
	await physics_frames(2)
	await stand(ram.global_position.x, ram.back_top() - 2.0, 10)
	check(ram.carries(player()), "standing on its back")
	var walk := await ride(ram, func() -> bool: return false, ticks_for(4.0))
	metric("walk_offset_range_px", [snappedf(walk["lowest_offset"], 0.01), snappedf(walk["highest_offset"], 0.01)])
	check(walk["carried"] == walk["ticks"], "carried on every tick of a four second patrol with turns")
	check(walk["highest_offset"] - walk["lowest_offset"] < 3.0, "the rider stays put on its back")
	check(ram.state_name() == &"IDLE", "a rider is not on its level, so it does not charge")
	await finish(made)


func test_a_dazed_ram_is_a_step_to_a_ledge_out_of_reach() -> void:
	await host_level()
	var made := arena(HIGH_EXIT)
	var ground := floor_y(made, 10)
	var top := floor_y(made, 4)
	var wall_x := made.center(made.cell("R") + Vector2i(26, 0)).x - 8.0
	await stand(wall_x - 30.0, ground, 2)
	press(&"move_right")
	await between_ticks()
	press(&"move_up")
	var highest := INF
	for tick in 60:
		await get_tree().physics_frame
		highest = minf(highest, player().global_position.y + Ram.PLAYER_FEET)
	await release_inputs()
	metric("best_jump_px", snappedf(ground - highest, 0.1))
	check(highest > top, "the ledge is out of reach from the floor")

	var ram := spawn(made, made.cell("R"))
	await physics_frames(2)
	await stand(ram.global_position.x + 120.0, ground, 0)
	await wait_for(state_is(ram, &"WINDUP"), 1.0)
	await stand(ram.global_position.x - 60.0, ground - 40.0, 0)
	check(await wait_for(state_is(ram, &"STUN"), 3.0) >= 0, "it charges into the wall and is dazed")
	await stand(ram.global_position.x - 80.0, ground, 2)
	press(&"move_right")
	await wait_for(func() -> bool: return player().global_position.x > ram.global_position.x - Ram.HALF_WIDTH - 20.0, 2.0)
	await between_ticks()
	press(&"move_up")
	await wait_for(func() -> bool: return ram.carries(player()), 1.0)
	release(&"move_up")
	await physics_frames(2)
	await between_ticks()
	press(&"move_up")
	var made_it := await wait_for(func() -> bool: return player().is_on_floor() and absf(player().global_position.y + Ram.PLAYER_FEET - top) < 1.0, 1.5)
	await release_inputs()
	check(ram.is_stunned(), "still dazed while the player climbs")
	check(made_it >= 0, "from its back the player reaches the ledge")
	await finish(made)
