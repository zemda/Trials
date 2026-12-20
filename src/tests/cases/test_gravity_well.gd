extends AbilityTest

const WELL := preload("res://nodes/environment/world/gravity_well/gravity_well.tscn")

var deaths: int = 0


func add_well(at: Vector2, props: Dictionary = {}) -> GravityWell:
	var well: GravityWell = WELL.instantiate()
	for key: String in props:
		well.set(key, props[key])
	add(well, at)
	return well


func test_pull_points_at_the_core_and_grows_closer_in() -> void:
	await arena(GLIDE)
	var well := add_well(ORIGIN + Vector2(0.0, -200.0))
	var origin := well.global_position
	var far := well.force_at(origin + Vector2(80.0, 0.0), 0)
	var near := well.force_at(origin + Vector2(0.0, -30.0), 0)
	check(far.x < 0.0 and is_zero_approx(far.y), "pulls toward the core (%s)" % far)
	check(near.y > 0.0 and near.length() > far.length(), "stronger closer in (%s vs %s)" % [near, far])
	check(well.force_at(origin + Vector2(97.0, 0.0), 0) == Vector2.ZERO, "nothing beyond the radius")
	await clear()


func test_a_player_is_bent_toward_the_well_and_the_core_kills() -> void:
	await arena(GLIDE)
	deaths = 0
	player().get_node("HazardDetector").monitoring = true
	var count := func() -> void: deaths += 1
	player().player_death.connect(count)
	add_well(ORIGIN + Vector2(0.0, -100.0), {"strength": 6000.0})
	await place(ORIGIN + Vector2(50.0, -100.0), 1)
	var start_x := player().global_position.x
	await physics_frames(12)
	check(player().global_position.x < start_x - 2.0, "drifts toward the well (%.1f)" % (player().global_position.x - start_x))
	await physics_frames(60)
	check(deaths >= 1, "the core kills")
	player().player_death.disconnect(count)
	await clear()


func test_dash_ignores_the_pull() -> void:
	await arena(DASH)
	add_well(ORIGIN + Vector2(0.0, 0.0), {"strength": 2000.0})
	await place(ORIGIN + Vector2(-90.0, 0.0))
	await jump_to_apex()
	var start := player().global_position
	await tap(AbilityInputs.DASH)
	await ticks_until(func() -> bool: return state() != &"DASH", 60)
	check_near(player().global_position.y - start.y, 0.0, 1.0, "a dash flies straight through the field")
	await clear()
