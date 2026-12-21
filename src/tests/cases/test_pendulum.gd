extends TrapTest

const SCENE := preload("res://nodes/environment/traps/pendulum/pendulum.tscn")
const AWAY := Vector2(900.0, -500.0)
const CHEST := Vector2(0.0, 13.0)


func _park_player() -> void:
	held = ORIGIN + AWAY


func _hold_chest_at(point: Vector2) -> void:
	held = ORIGIN + point + CHEST


func _local(pendulum: Pendulum) -> Vector2:
	return pendulum.ball_position() - pendulum.global_position


func test_the_ball_kills() -> void:
	await arena_begin()
	var pendulum := add_trap(SCENE, Vector2.ZERO, {}) as Pendulum
	_hold_chest_at(Vector2(0.0, pendulum.length))
	var frames := await step_until(func() -> bool: return deaths > 0, 60)
	check(frames >= 0, "the player on the ball died")
	await arena_end()


func test_a_respawn_restarts_the_swing() -> void:
	await arena_begin()
	var pendulum := add_trap(SCENE, Vector2.ZERO, {"phase": 0.2}) as Pendulum
	_park_player()
	await step(100)
	var early := _local(pendulum)
	check(pendulum.tick_count() >= 100, "it ran")
	release_hold()
	player().die()
	await wait_for_respawn()
	check(pendulum.tick_count() < 100, "the counter started over (%d)" % pendulum.tick_count())
	var angle := pendulum.angle_at(float(pendulum.tick_count()))
	var expected := Vector2(sin(angle), cos(angle)) * pendulum.length
	check(_local(pendulum).distance_to(expected) < 0.01, "and the ball is where its tick says")
	check(early.distance_to(_local(pendulum)) > 1.0, "not where it was before dying")
	await arena_end()
