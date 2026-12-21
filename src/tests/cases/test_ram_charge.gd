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


## Shows itself to the ram until it winds up, then steps behind it.
func bait(ram: Ram, ground: float, distance := 120.0) -> int:
	await stand(ram.global_position.x + ram.facing * distance, ground, 0)
	var noticed := await wait_for(state_is(ram, &"WINDUP"), 1.0)
	await stand(ram.global_position.x - ram.charge_direction * 60.0, ground - 64.0, 0)
	return noticed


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
