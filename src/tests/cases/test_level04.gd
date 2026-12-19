extends "res://tests/routes/level04_route.gd"
## Level 4: each leg alone from its checkpoint and the whole run.


func test_leg0_lower_climb() -> void:
	await check_leg_alone(0)


func test_leg1_mid_ascent() -> void:
	await check_leg_alone(1)


func test_leg2_top_crossing() -> void:
	await check_leg_alone(2)


func test_route_clears_the_level() -> void:
	await begin()
	await check_play()
