extends ShotTest

const FLAT := [
	"............................................................",
	"............................................................",
	"............................................................",
	"............................................................",
	"............................................................",
	"............................................................",
	"..S.P.......................................................",
	"############################################################",
]
const SPOTS := [[0, 1], [0, 3], [0, 6], [0, 10], [0, 20], [-3, 6], [-6, 12], [-9, 14]]


func test_the_planned_path_is_the_flown_path() -> void:
	await stage(FLAT)
	var spitter: Enemy = await shooter(SPITTER, "S")
	await put_player("P")
	var worst := 0.0
	var compared := 0
	for spot in SPOTS:
		var base := arena.center(arena.cell("S"))
		spitter.global_position = base + Vector2(0, spot[0] * 16)
		GameManager.place_player_in_level(base + Vector2(spot[1] * 16, 0), true)
		await physics_frames(20)
		rearm(spitter)
		var plan := spitter.weapon.plan_shot()
		if not check(not plan.is_empty(), "spot %s has a plan" % [spot]):
			continue
		var tick := 1.0 / Engine.physics_ticks_per_second
		var from := spitter.global_position
		var ticks := Projectile.flight_ticks(from, plan.target, plan.arc, 2000.0, tick)
		var velocity := Projectile.launch_velocity(from, plan.target, plan.arc, 2000.0, tick)
		var predicted := ShotPlanner.path(spitter.get_world_2d().direct_space_state, spitter.weapon.shot_shape, spitter.weapon.shot_mask, from, velocity, ticks, 2000.0, tick)
		spitter.weapon.fire(plan.target, plan.arc)
		var shot := shots[shots.size() - 1]
		var flown: Array[Vector2] = []
		for i in ticks:
			await get_tree().physics_frame
			if not is_instance_valid(shot):
				break
			flown.append(shot.global_position)
		var least := 0.0
		for i in mini(flown.size() - 1, predicted.size()):
			least = maxf(least, flown[i].distance_to(predicted[i]))
		worst = maxf(worst, least)
		compared += flown.size()
	metric("path_worst_error_px", snappedf(worst, 0.001))
	metric("path_points_compared", compared)
	check(worst <= 0.01, "the flown path matches the predicted one (%.3f px)" % worst)
	await finish()
