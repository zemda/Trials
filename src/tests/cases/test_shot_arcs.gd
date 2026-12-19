extends ShotTest

const LEDGE := [
	"....................",
	"....................",
	"....................",
	"....................",
	"......##............",
	"......##............",
	"......##............",
	"..S...##......P.....",
	"####################",
]
const OPEN := [
	"............................",
	"............................",
	"............................",
	"............................",
	"............................",
	"............................",
	"..S.......P.................",
	"############################",
]
const HIT_PX := 24.0
const LURK := [
	"####################",
	"..L.................",
	"....................",
	"....................",
	"....................",
	"..........P.........",
	"####################",
]
func _block(at: Vector2, size: Vector2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	shape.shape = rect
	body.add_child(shape)
	get_tree().current_scene.add_child(body)
	body.global_position = at
	return body


func test_a_ledge_lip_is_cleared_with_a_higher_arc() -> void:
	await stage(LEDGE)
	var spitter: Enemy = await shooter(SPITTER, "S")
	await put_player("P")
	var plan := spitter.weapon.plan_shot()
	check(not plan.is_empty(), "a plan exists")
	var base: float = spitter.weapon.base_arc
	check(plan.arc > base, "the default arc is replaced by a higher lob (arc %s)" % plan.get("arc", -1))
	var tick := 1.0 / Engine.physics_ticks_per_second
	var target := spitter.weapon.lead_target(player(), base)
	var ticks := Projectile.flight_ticks(spitter.global_position, target, base, 2000.0, tick)
	var velocity := Projectile.launch_velocity(spitter.global_position, target, base, 2000.0, tick)
	var path := ShotPlanner.path(spitter.get_world_2d().direct_space_state, spitter.weapon.shot_shape, spitter.weapon.shot_mask, spitter.global_position, velocity, ticks, 2000.0, tick)
	check(not ShotPlanner.arrives(path, target), "the default arc runs into the ledge")
	if plan.is_empty():
		await finish()
		return
	spitter.weapon.fire(plan.target, plan.arc)
	var closest := await closest_approach(80)
	check(closest <= HIT_PX, "the lob reaches the player (%.1f px)" % closest)
	metric("ledge_closest_px", snappedf(closest, 0.1))
	await finish()


func test_a_low_ceiling_gets_a_flatter_arc() -> void:
	await stage(OPEN)
	var spitter: Enemy = await shooter(SPITTER, "S")
	await put_player("P")
	var slab := _block(spitter.global_position + Vector2(80, -26), Vector2(400, 20))
	await physics_frames(2)
	check(spitter.weapon.can_fire(), "staging: the spitter sees the player")
	var plan := spitter.weapon.plan_shot()
	check(not plan.is_empty(), "a plan exists")
	check(plan.arc < spitter.weapon.base_arc, "a flatter arc is chosen (arc %s)" % plan.get("arc", -1))
	var at := await run_until_shot(spitter, 120)
	check(at >= 0, "the spitter fires")
	var closest := await closest_approach(60)
	check(closest <= HIT_PX, "the flat shot reaches the player (%.1f px)" % closest)
	metric("ceiling_closest_px", snappedf(closest, 0.1))
	slab.queue_free()
	await finish()


func test_an_unreachable_player_draws_no_shot_and_no_windup() -> void:
	await stage(OPEN)
	var spitter: Enemy = await shooter(SPITTER, "S")
	await put_player("P")
	var wall := _block(spitter.global_position + Vector2(60, 0), Vector2(8, 800))
	await physics_frames(2)
	check(spitter.weapon.plan_shot().is_empty(), "no arc gets past the wall")
	var winding := false
	var before := shots.size()
	for i in 90:
		spitter.velocity = Vector2.ZERO
		spitter.weapon.try_fire()
		winding = winding or spitter.weapon.is_winding_up()
		await get_tree().physics_frame
	check(not winding, "no wind-up while no arc exists")
	check(shots.size() == before, "no projectile while no arc exists")
	wall.queue_free()
	await physics_frames(2)
	var at := await run_until_shot(spitter, 120)
	check(at >= wind_up_ticks(spitter) - 1, "once the wall is gone it winds up fully and fires (tick %d)" % at)
	await finish()


func test_a_wall_that_rises_during_the_windup_cancels_the_shot() -> void:
	await stage(OPEN)
	var spitter: Enemy = await shooter(SPITTER, "S")
	await put_player("P")
	var before := shots.size()
	for i in 8:
		spitter.weapon.try_fire()
		await get_tree().physics_frame
	check(spitter.weapon.is_winding_up(), "staging: winding up")
	var wall := _block(spitter.global_position + Vector2(60, 0), Vector2(8, 800))
	await physics_frames(wind_up_ticks(spitter) + 6)
	check(shots.size() == before, "the shot is dropped when the arc is blocked during the wind-up")
	check(not spitter.weapon.is_winding_up(), "the wind-up has ended")
	wall.queue_free()
	await finish()


func test_a_standing_player_is_hit_at_every_distance() -> void:
	await stage(OPEN)
	var spitter: Enemy = await shooter(SPITTER, "S")
	var hits := 0
	var trials := 0
	for cells in [2, 4, 6, 8, 10, 12, 15, 18]:
		GameManager.place_player_in_level(spitter.global_position + Vector2(cells * 16, 0), true)
		await physics_frames(20)
		rearm(spitter)
		var before := shots.size()
		await run_until_shot(spitter, 100)
		if shots.size() > before:
			trials += 1
			if await closest_approach(80) <= HIT_PX:
				hits += 1
		await physics_frames(10)
	metric("standing_hits_of_shots", "%d/%d" % [hits, trials])
	check(trials >= 5 and hits == trials, "every shot at a standing player lands (%d of %d)" % [hits, trials])
	await finish()


func test_the_lead_helps_against_a_running_player() -> void:
	await stage(OPEN)
	var spitter: Enemy = await shooter(SPITTER, "S")
	var results := {}
	for lead in [0.0, 0.75]:
		spitter.aim_lead = lead
		var total := 0.0
		var count := 0
		for i in 3:
			GameManager.place_player_in_level(spitter.global_position + Vector2(48, 0), true)
			await physics_frames(20)
			press(&"move_right")
			await physics_frames(25 + i * 10)
			rearm(spitter)
			var plan := spitter.weapon.plan_shot()
			spitter.weapon.fire(plan.get("target", player().global_position), plan.get("arc", 10.0))
			total += await closest_approach(60)
			count += 1
			await release_inputs()
		results[lead] = total / count
		metric("run_closest_px_lead_%s" % lead, snappedf(results[lead], 0.1))
	check(results[0.75] < results[0.0], "leading brings the shot closer to a running player (%.1f vs %.1f px)" % [results[0.75], results[0.0]])
	await finish()


func test_the_lead_follows_a_jumping_player() -> void:
	await stage(OPEN)
	var spitter: Enemy = await shooter(SPITTER, "S")
	var results := {}
	for lead in [0.0, 0.75]:
		spitter.aim_lead = lead
		var total := 0.0
		var count := 0
		for i in 3:
			GameManager.place_player_in_level(spitter.global_position + Vector2(112, 0), true)
			await physics_frames(20)
			press(&"move_up")
			await physics_frames(4 + i * 3)
			rearm(spitter)
			var plan := spitter.weapon.plan_shot()
			if plan.is_empty():
				await release_inputs()
				continue
			spitter.weapon.fire(plan.target, plan.arc)
			total += await closest_approach(60)
			count += 1
			await release_inputs()
			await physics_frames(40)
		results[lead] = total / maxf(count, 1)
		metric("jump_closest_px_lead_%s" % lead, snappedf(results[lead], 0.1))
	check(results[0.75] <= results[0.0] + 1.0, "leading does not make jump shots worse (%.1f vs %.1f px)" % [results[0.75], results[0.0]])
	await finish()


func test_a_lurker_fires_from_the_ceiling() -> void:
	await stage(LURK)
	var lurker: Enemy = await shooter(LURKER, "L")
	await put_player("P")
	check(lurker.is_hanging(), "staging: the lurker counts as on the ceiling")
	check(lurker.weapon.can_fire(), "staging: the lurker sees the player")
	var plan := lurker.weapon.plan_shot()
	check(not plan.is_empty(), "a plan exists from the ceiling")
	check(is_equal_approx(plan.get("arc", 0.0), 1.0), "the ceiling shooter keeps its fixed arc")
	var at := await run_until_shot(lurker, 120)
	check(at >= wind_up_ticks(lurker) - 1, "the full wind-up precedes the shot (tick %d)" % at)
	var closest := await closest_approach(60)
	check(closest <= HIT_PX, "the ceiling shot reaches the player (%.1f px)" % closest)
	metric("lurker_closest_px", snappedf(closest, 0.1))
	await finish()
