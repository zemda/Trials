extends "res://tests/routes/level03_route.gd"
## Level 3: the route clears the level, plus each leg alone from its checkpoint.


func test_route_clears_the_level() -> void:
	await begin()
	await check_play()


func test_ascent() -> void:
	await check_leg_alone(0)


func test_rail() -> void:
	await check_leg_alone(1)


func test_summit() -> void:
	await check_leg_alone(2)
