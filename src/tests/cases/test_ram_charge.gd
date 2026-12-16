extends RamTest

const LANE := [
	"#......................................................................#",
	"#......................................................................#",
	"#......................................................................#",
	"#......................................................................#",
	"#......................................................................#",
	"#......................................................................#",
	"#....R.................................................................#",
	"########################################################################",
]
const SHORT := [
	"#.....................#",
	"#.....................#",
	"#.....................#",
	"#.....................#",
	"#.....................#",
	"#.....................#",
	"#....R................#",
	"#######################",
]
const LEDGE := [
	"#..............................................#",
	"#..............................................#",
	"#..............................................#",
	"#..............................................#",
	"#..............................................#",
	"#..............................................#",
	"#....R.........................................#",
	"###########################....................#",
	"#..............................................#",
	"#..............................................#",
	"#..............................................#",
	"################################################",
]
const STEP_DOWN := [
	"#..............................................#",
	"#..............................................#",
	"#..............................................#",
	"#..............................................#",
	"#..............................................#",
	"#..............................................#",
	"#....R.........................................#",
	"################...............................#",
	"################################################",
]


## Shows itself to the ram until it winds up, then steps behind it.
func bait(ram: Ram, ground: float, distance := 120.0) -> int:
	await stand(ram.global_position.x + ram.facing * distance, ground, 0)
	var noticed := await wait_for(state_is(ram, &"WINDUP"), 1.0)
	await stand(ram.global_position.x - ram.charge_direction * 60.0, ground - 64.0, 0)
	return noticed


func test_windup_is_always_the_same_length() -> void:
	await host_level()
	var made := arena(LANE)
	var ground := floor_y(made, 7)
	var lengths: Array[int] = []
	for distance in [40.0, 200.0, 120.0]:
		var ram := spawn(made, made.cell("R"))
		await physics_frames(2)
		await stand(ram.global_position.x + distance, ground, 0)
		check(await wait_for(state_is(ram, &"WINDUP"), 1.0) >= 0, "it winds up at a player %d px away" % distance)
		await stand(ram.global_position.x + 420.0, ground, 0)
		lengths.append(await wait_for(state_is(ram, &"CHARGE"), 3.0))
		ram.queue_free()
		await physics_frames(2)
	var slow := spawn(made, made.cell("R"), {"windup_time": 1.0})
	await physics_frames(2)
	await stand(slow.global_position.x + 100.0, ground, 0)
	await wait_for(state_is(slow, &"WINDUP"), 1.0)
	var slow_length := await wait_for(state_is(slow, &"CHARGE"), 3.0)
	metric("windup_ticks", lengths)
	metric("windup_ticks_at_1s", slow_length)
	for length in lengths:
		check(length == 36, "the wind-up lasts 36 ticks whatever the player does (got %d)" % length)
	check(slow_length == 60, "a 1 s wind-up lasts 60 ticks (got %d)" % slow_length)
	await finish(made)


func test_charge_is_fast_straight_and_committed() -> void:
	await host_level()
	var made := arena(LANE)
	var ground := floor_y(made, 7)
	var ram := spawn(made, made.cell("R"))
	await physics_frames(2)
	var start := ram.global_position
	await bait(ram, ground)
	await wait_for(state_is(ram, &"CHARGE"), 1.0)
	var top := 0.0
	var drift := 0.0
	var backwards := false
	var last_x := ram.global_position.x
	var ticks := 0
	while ram.is_charging() and ticks < 300:
		await get_tree().physics_frame
		ticks += 1
		top = maxf(top, absf(ram.velocity.x))
		drift = maxf(drift, absf(ram.global_position.y - start.y))
		backwards = backwards or ram.global_position.x < last_x - 0.01
		last_x = ram.global_position.x
	await wait_for(state_is(ram, &"IDLE"), 2.0)
	var travelled := ram.global_position.x - start.x
	metric("top_speed", snappedf(top, 0.1))
	metric("charge_px", snappedf(travelled, 0.1))
	check_near(top, ram.charge_speed, 1.0, "it reaches its top speed")
	check(top > player().movement_data.speed * 1.8, "it is much faster than the player runs")
	check(drift < 0.5, "it keeps its lane (drift %.2f px)" % drift)
	check(not backwards, "it never turns back toward the player behind it")
	check_near(travelled, ram.charge_distance + ram.stopping_distance(ram.charge_speed), 16.0, "a charge in the open ends after charge_distance and a skid")
	await finish(made)


func test_a_wall_stuns_it_for_stun_time() -> void:
	await host_level()
	var made := arena(SHORT)
	var ground := floor_y(made, 7)
	var ram := spawn(made, made.cell("R"))
	await physics_frames(2)
	var walls := [0]
	ram.hit_wall.connect(func() -> void: walls[0] += 1)
	await bait(ram, ground)
	check(await wait_for(state_is(ram, &"STUN"), 3.0) >= 0, "it ends dazed at the wall")
	var shake: float = player().get_node("Camera2D").get("_shake_left")
	var wall_face := made.center(made.cell("R") + Vector2i(16, 0)).x + 8.0
	check_near(ram.global_position.x + Ram.HALF_WIDTH, wall_face, 1.0, "its head is against the wall")
	check(walls[0] == 1 and ram.walls == 1, "one wall hit")
	metric("camera_shake_left_s", snappedf(shake, 0.001))
	if GameOptions.screen_shake_enabled():
		check(shake > 0.0, "the camera shakes on impact")
	var shown: Array[int] = []
	while ram.is_stunned() and shown.size() < 400:
		shown.append(_stars_shown(ram))
		await get_tree().physics_frame
	var third := ram.stun_ticks() / 3.0
	var early := shown.slice(2, floori(third) - 1)
	var middle := shown.slice(ceili(third) + 1, floori(third * 2.0) - 1)
	var late := shown.slice(ceili(third * 2.0) + 1)
	var half := floori(late.size() / 2.0)
	metric("stun_ticks", shown.size())
	metric("blinks_late_first_half", _toggles(late.slice(0, half)))
	metric("blinks_late_second_half", _toggles(late.slice(half)))
	check(shown.size() == ram.stun_ticks(), "it stays dazed for stun_time (got %d ticks)" % shown.size())
	check(early.min() == 3 and middle.min() == 2 and middle.max() == 2, "three stars, then two")
	check(late.max() == 1 and late.min() == 0, "the last star blinks")
	check(_toggles(late.slice(half)) > _toggles(late.slice(0, half)), "and blinks faster toward the end")
	check(ram.state_name() == &"WAKE", "it shakes itself awake (state %s)" % ram.state_name())
	check(await wait_for(state_is(ram, &"IDLE"), 1.0) >= 0, "and is ready again")
	await finish(made)


func _toggles(values: Array) -> int:
	var count := 0
	for i in range(1, values.size()):
		count += 1 if values[i] != values[i - 1] else 0
	return count


func _stars_shown(ram: Ram) -> int:
	var shown := 0
	for star in ram.rig.stars.get_children():
		shown += 1 if (star as Sprite2D).visible else 0
	return shown


func test_brakes_at_a_ledge() -> void:
	await host_level()
	var made := arena(LEDGE)
	var ground := floor_y(made, 7)
	var ram := spawn(made, made.cell("R"))
	await physics_frames(2)
	await bait(ram, ground)
	check(await wait_for(state_is(ram, &"SKID"), 3.0) >= 0, "it brakes")
	await wait_for(state_is(ram, &"IDLE"), 2.0)
	var ledge := made.center(made.cell("R") + Vector2i(21, 0)).x + 8.0
	var front := ram.global_position.x + Ram.HALF_WIDTH
	metric("front_past_ledge_px", snappedf(front - ledge, 0.01))
	check(ram.is_on_floor() and absf(ram.global_position.y - ground) < 0.5, "it stays on its floor")
	check(front - ledge <= Ram.EDGE_OVERHANG + 0.5 and front - ledge >= -6.0, "its front hooves stop at the ledge (%.2f px past)" % (front - ledge))
	await finish(made)


func test_fly_off_runs_off_and_falls() -> void:
	await host_level()
	var made := arena(LEDGE)
	var ground := floor_y(made, 7)
	var ram := spawn(made, made.cell("R"), {"fly_off": true})
	await physics_frames(2)
	await bait(ram, ground)
	await wait_for(state_is(ram, &"CHARGE"), 1.0)
	await wait_for(func() -> bool: return not ram.is_charging(), 3.0)
	var lower := floor_y(made, 11)
	check(ram.state_name() == &"SKID", "it brakes once it lands (state %s)" % ram.state_name())
	check(absf(ram.global_position.y - lower) < 1.0, "it fell to the floor below")
	await wait_for(state_is(ram, &"IDLE"), 2.0)
	check(not ram.is_dead(), "the fall does not kill it")
	await finish(made)


func test_a_one_tile_step_down_does_not_stop_it() -> void:
	await host_level()
	var made := arena(STEP_DOWN)
	var ground := floor_y(made, 7)
	var ram := spawn(made, made.cell("R"))
	await physics_frames(2)
	await bait(ram, ground)
	await wait_for(state_is(ram, &"CHARGE"), 1.0)
	var states := {}
	while ram.state_name() != &"STUN" and states.size() < 4:
		await get_tree().physics_frame
		states[ram.state_name()] = true
		if not ram.is_charging() and not ram.is_stunned():
			break
	check(ram.is_stunned(), "it charges on down the step into the far wall (state %s)" % ram.state_name())
	check(absf(ram.global_position.y - floor_y(made, 8)) < 0.5, "it is on the lower floor")
	await finish(made)
