extends ShotTest

const ZONE := preload("res://nodes/environment/world/wind/wind_zone.tscn")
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
const SPOTS := [[0, 3], [0, 6], [0, 10], [0, 20], [-3, 6], [-6, 12], [-9, 14]]
const REACHABLE := [[0, 3], [0, 6], [0, 10], [-3, 6]]
const WINDS := [
	{"direction": Vector2.RIGHT, "strength": 1.0},
	{"direction": Vector2.LEFT, "strength": 1.5},
	{"direction": Vector2.UP, "strength": 0.8},
	{"direction": Vector2.RIGHT, "strength": 1.5, "pattern": WindZone.Pattern.GUST, "on_time": 0.5, "off_time": 0.5, "ramp": 0.2},
]

var _zone: WindZone


func _add_zone(props: Dictionary) -> void:
	_zone = ZONE.instantiate()
	_zone.size = Vector2i(120, 40)
	for key: String in props:
		_zone.set(key, props[key])
	_zone.position = arena.center(arena.cell("P")) + Vector2(0.0, -200.0)
	get_tree().current_scene.add_child(_zone)


func _drop_zone() -> void:
	_zone.queue_free()
	await physics_frames(2)


func _path_error(spitter: Enemy, spot: Array) -> float:
	var base := arena.center(arena.cell("S"))
	spitter.global_position = base + Vector2(0, spot[0] * 16)
	GameManager.place_player_in_level(base + Vector2(spot[1] * 16, 0), true)
	await physics_frames(20)
	rearm(spitter)
	var plan := spitter.weapon.plan_shot()
	if not check(not plan.is_empty(), "spot %s has a plan" % [spot]):
		return 0.0
	var tick := 1.0 / Engine.physics_ticks_per_second
	var from := spitter.global_position
	var frame := Engine.get_physics_frames()
	var ticks := Projectile.flight_ticks(from, plan.target, plan.arc, 2000.0, tick)
	var launch := Projectile.launch_velocity(from, plan.target, plan.arc, 2000.0, tick, frame)
	var predicted := ShotPlanner.path(spitter.get_world_2d().direct_space_state, spitter.weapon.shot_shape, spitter.weapon.shot_mask, from, launch, ticks, 2000.0, tick, frame)
	spitter.weapon.fire(plan.target, plan.arc)
	var shot := shots[shots.size() - 1]
	var flown: Array[Vector2] = []
	for i in ticks:
		await get_tree().physics_frame
		if not is_instance_valid(shot):
			break
		flown.append(shot.global_position)
	var worst := 0.0
	for i in mini(flown.size() - 1, predicted.size()):
		worst = maxf(worst, flown[i].distance_to(predicted[i]))
	return worst


func test_the_planned_path_is_the_flown_path_in_wind() -> void:
	await stage(FLAT)
	var spitter: Enemy = await shooter(SPITTER, "S")
	await put_player("P")
	var worst := 0.0
	for props: Dictionary in WINDS:
		_add_zone(props)
		await physics_frames(3)
		for spot: Array in SPOTS:
			worst = maxf(worst, await _path_error(spitter, spot))
		await _drop_zone()
	metric("wind_path_worst_error_px", snappedf(worst, 0.001))
	check(worst <= 0.01, "the flown path matches the predicted one in wind (%.3f px)" % worst)
	await finish()


func test_a_shot_aimed_through_wind_still_reaches_a_standing_player() -> void:
	await stage(FLAT)
	var spitter: Enemy = await shooter(SPITTER, "S")
	await put_player("P")
	var worst := 0.0
	for props: Dictionary in [{"strength": 0.0}] + WINDS:
		_add_zone(props)
		await physics_frames(3)
		for spot: Array in REACHABLE:
			var base := arena.center(arena.cell("S"))
			spitter.global_position = base + Vector2(0, spot[0] * 16)
			GameManager.place_player_in_level(base + Vector2(spot[1] * 16, 0), true)
			await physics_frames(20)
			rearm(spitter)
			var fired := await run_until_shot(spitter, 120)
			if not check(fired >= 0, "spot %s fires in %s" % [spot, props.get("direction", Vector2.ZERO)]):
				continue
			var near := await closest_approach(200)
			worst = maxf(worst, near)
			check(near < 26.0, "spot %s passes the player in wind %s (%.1f px)" % [spot, props.get("direction", Vector2.ZERO), near])
		await _drop_zone()
	metric("wind_closest_approach_worst_px", snappedf(worst, 0.1))
	await finish()
