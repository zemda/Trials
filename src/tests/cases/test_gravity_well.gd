extends AbilityTest

const WELL := preload("res://nodes/environment/world/gravity_well/gravity_well.tscn")

var deaths: int = 0


func add_well(at: Vector2, props: Dictionary = {}) -> GravityWell:
	var well: GravityWell = WELL.instantiate()
	for key: String in props:
		well.set(key, props[key])
	add(well, at)
	return well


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
