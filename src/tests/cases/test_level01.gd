extends "res://tests/routes/level01_route.gd"
## Level 1: each leg alone from its checkpoint and the whole run.


func test_route_clears_the_level() -> void:
	await begin()
	await check_play()


func test_climb() -> void:
	await check_leg_alone(0)


func test_pits() -> void:
	await check_leg_alone(1)


func test_last_pit() -> void:
	await check_leg_alone(2)
