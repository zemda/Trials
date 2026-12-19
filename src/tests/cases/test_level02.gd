extends "res://tests/routes/level02_route.gd"


func test_route_clears_the_level() -> void:
	await begin()
	await check_play()


func test_spawn_to_checkpoint_one() -> void:
	await check_leg_alone(0)


func test_checkpoint_one_to_the_tower() -> void:
	await check_leg_alone(1)


func test_tower_to_the_exit() -> void:
	await check_leg_alone(2)
