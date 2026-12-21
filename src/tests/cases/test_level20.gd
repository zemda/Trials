extends "res://tests/routes/level20_route.gd"
## Level 20 "Eclipse": each leg alone from its checkpoint, the margins around the set pieces, and the whole run.

const EXIT_CELL := Vector2(66.5, 57.5)


func test_route_clears_the_level() -> void:
	await begin()
	var started := Engine.get_physics_frames()
	await check_play()
	var clear_s := seconds(Engine.get_physics_frames() - started)
	check(clear_s >= 240.0, "a clean run takes at least 240 s (%.1f s)" % clear_s)
	check(retries == 0, "the run needs no retries (%d)" % retries)
	check(total_deaths == 0, "the run has no deaths (%d)" % total_deaths)
	metric("total_s", clear_s)
	for index in leg_count():
		var gap: float = tide_gaps.get(index, INF)
		metric("tide_gap_%d" % index, gap if gap < INF else -1.0)
		check(gap >= 160.0, "the tide stays at least 160 px behind in %s (%.0f px)" % [leg_name(index), gap])


func test_kindling_stair() -> void:
	await check_leg_alone(0)


func test_loft_and_chimney() -> void:
	await check_leg_alone(1)


func test_ferris_cogs() -> void:
	await check_leg_alone(2)


func test_pocket_and_hour_hand() -> void:
	await check_leg_alone(3)


func test_ember_chimney() -> void:
	await check_leg_alone(4)


func test_shade_nave() -> void:
	await check_leg_alone(5)


func test_ram_cistern() -> void:
	await check_leg_alone(6)


func test_updraft_flank_and_gantry() -> void:
	await check_leg_alone(7)


func test_belfry_to_the_crown() -> void:
	await check_leg_alone(8)


## the sweep plays from inside a leg, so the leg's own checkpoint ahead is the one walked to
func band_of_leg(play: Callable, values: Array, leg_index: int, baseline: Variant, metric_name: String) -> int:
	_leg = leg_index
	return await RouteMargin.new(self).band(play, values, leg_index, baseline, metric_name)


func test_margin_relay_lead() -> void:
	var play := func(lead: int) -> bool: return await stand_at(4.6) and await play_flight(FLIGHT_ONE, lead)
	var band := await band_of_leg(play, range(0, 121, 8), 0, 0, "relay_lead_band_steps")
	check(band >= 4, "the next lantern may be hooked any of %d steps of 8 ticks late" % band)


func test_margin_lantern_wait() -> void:
	var play := func(linger: int) -> bool:
		return await play_turn() and await play_flight(FLIGHT_TWO) and await play_loft(true, linger) and await play_chimney()
	var band := await band_of_leg(play, range(0, 145, 12), 1, 0, "lantern_wait_band_steps")
	check(band >= 4, "the second lantern may be lit any of %d steps of 12 ticks after the first" % band)


func test_margin_ferris_hop() -> void:
	var band := await band_of_leg(play_ferris, RouteMargin.around(-135.0, 4, 5.0), 2, -135.0, "ferris_hop_band_steps")
	check(band >= 4, "the hop between the cogs works from %d spots 5 degrees apart" % band)


func test_margin_pocket_crusher() -> void:
	var play := func(delay: int) -> bool: return await play_pocket_crusher(delay) and await play_hour_hand()
	var band := await band_of_leg(play, range(0, 61, 6), 3, 0, "pocket_crusher_band_steps")
	check(band >= 4, "the run under the crusher may start any of %d steps of 6 ticks late" % band)


func test_margin_recall() -> void:
	var play := func(after: int) -> bool: return await play_pocket_crusher() and await play_hour_hand(after)
	var band := await band_of_leg(play, range(0, 61, 6), 3, 12, "recall_band_steps")
	check(band >= 4, "the recall may come any of %d steps of 6 ticks after the slam" % band)


func test_margin_vents() -> void:
	var band := await band_of_leg(play_vents, range(8, 61, 4), 4, 24, "vent_band_steps")
	check(band >= 4, "the jump into the vents may come at any of %d steps of 4 ticks after the hiss" % band)


func test_margin_slingshot() -> void:
	var play := func(row: float) -> bool: return await play_vents() and await play_slingshot_over(24, row)
	var band := await band_of_leg(play, RouteMargin.around(292.0, 6, 0.5), 4, 292.0, "slingshot_band_steps")
	check(band >= 4, "the slingshot may turn out at any of %d half rows" % band)


func test_margin_nave_crusher() -> void:
	var play := func(delay: int) -> bool: return await play_climb_to_the_nave() and await play_first_crusher(delay) and await play_glass_jump()
	var band := await band_of_leg(play, range(0, 61, 4), 5, 0, "nave_crusher_band_steps")
	check(band >= 4, "the run under the first crusher may start any of %d steps of 4 ticks late" % band)


func test_margin_ram() -> void:
	var band := await band_of_leg(play_ram, RouteMargin.around(3.5, 6, 0.25), 6, 3.5, "ram_band_steps")
	check(band >= 4, "the jump over the ram works with it any of %d quarter cells away" % band)


func test_margin_draft_entry() -> void:
	var band := await band_of_leg(play_drafts, range(64, 161, 8), 7, ENTRY_DELAY, "draft_entry_band_steps")
	check(band >= 4, "the second draft may be entered at any of %d steps of 8 ticks" % band)


func test_margin_carriage_release() -> void:
	var play := func(shift: float) -> bool: return await play_drafts() and await play_headwind() and await play_gantry(shift)
	var band := await band_of_leg(play, RouteMargin.around(0.0, 4, 0.5), 7, 0.0, "carriage_release_band_steps")
	check(band >= 4, "the second carriage may be let go at any of %d half cells" % band)


func test_margin_belfry_beat() -> void:
	var play := func(delay: int) -> bool: return await play_belfry(delay)
	var band := await band_of_leg(play, range(-12, 21, 2), 8, 0, "belfry_beat_band_steps")
	check(band >= 4, "the hops onto the phase blocks may come at any of %d steps of 2 ticks" % band)


func test_margin_bait_lead() -> void:
	var play := func(lead: int) -> bool: return await play_belfry() and await play_bolt_face(lead)
	var band := await band_of_leg(play, range(14, 47, 2), 8, FACE_LEAD, "bait_lead_band_steps")
	check(band >= 4, "the bolt may be baited at any of %d leads 2 ticks apart" % band)


func test_margin_ward() -> void:
	var play := func(px: int) -> bool: return await play_belfry() and await play_bolt_face(FACE_LEAD, px)
	var band := await band_of_leg(play, range(26, 99, 6), 8, roundi(WARD_RANGE), "ward_band_steps")
	check(band >= 4, "the ward may go up at any of %d distances 6 px apart" % band)


func test_margin_rope_release() -> void:
	var play := func(deg: float) -> bool:
		return await play_belfry() and await play_bolt_face() and await play_peg_shaft() and await play_ropes(deg, 2)
	var band := await band_of_leg(play, RouteMargin.around(ROPE_RELEASE, 4, 5.0), 8, ROPE_RELEASE, "rope_release_band_steps")
	check(band >= 4, "the third rope may be let go at any of %d angles 5 degrees apart" % band)


func test_margin_crystal() -> void:
	var play := func(delay: int) -> bool:
		await set_down_at(Vector2(20.5, 67))
		return await play_crystal(delay)
	var band := await band_of_leg(play, range(0, 31, 2), 8, CRYSTAL_DELAY, "crystal_band_steps")
	check(band >= 4, "the dash up may come at any of %d steps of 2 ticks after the crystal" % band)


func test_margin_glide_takeoff() -> void:
	var play := func(x: float) -> bool:
		await set_down_at(Vector2(25.5, 55))
		var cleared := await play_crown(x)
		if level.is_completed():
			await SceneChanger.scene_loaded
		return cleared
	var band := await band_of_leg(play, RouteMargin.around(CROWN_TAKEOFF, 6, 0.25).slice(0, 10), 8, CROWN_TAKEOFF, "glide_takeoff_band_steps")
	check(band >= 4, "the glide to the exit may start from any of %d quarter cells" % band)

