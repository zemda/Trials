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


func test_the_chain_and_the_space_beside_the_ball_do_not_kill() -> void:
	await arena_begin()
	var pendulum := add_trap(SCENE, Vector2.ZERO, {"max_angle": 60.0}) as Pendulum
	_hold_chest_at(Vector2(0.0, 36.0))
	await step(300)
	check(deaths == 0, "standing under the chain while it sweeps over is harmless")
	_hold_chest_at(Vector2(0.0, pendulum.length + 40.0))
	await step(300)
	check(deaths == 0, "standing 40 px below the ball is harmless")
	await arena_end()


func test_the_ball_hit_shape_is_smaller_than_the_drawing() -> void:
	await arena_begin()
	var pendulum := add_trap(SCENE, Vector2.ZERO, {"ball_radius": 12.0}) as Pendulum
	var shape: CircleShape2D = pendulum.get_node("Ball/HazardArea/CollisionShape2D").shape
	check(shape.radius < 12.0, "hit radius %.1f is under the drawn radius 12" % shape.radius)
	await arena_end()


func test_the_position_depends_only_on_the_tick() -> void:
	await arena_begin()
	var pendulum := add_trap(SCENE, Vector2.ZERO, {"phase": 0.3}) as Pendulum
	_park_player()
	await step(2)
	var first := {}
	for i in 150:
		await step(1)
		first[pendulum.tick_count()] = _local(pendulum)
	release_hold()
	player().die()
	await wait_for_respawn()
	_park_player()
	var second := {}
	for i in 150:
		await step(1)
		second[pendulum.tick_count()] = _local(pendulum)
	var compared := 0
	var same := true
	for tick: int in first:
		if second.has(tick):
			compared += 1
			same = same and first[tick].is_equal_approx(second[tick])
	check(compared > 50 and same, "two runs hold identical positions on identical ticks (%d compared)" % compared)
	await arena_end()


func test_it_does_not_drift_after_ten_minutes() -> void:
	await arena_begin()
	var pendulum := add_trap(SCENE, Vector2.ZERO, {"length": 120.0, "max_angle": 50.0, "phase": 0.25}) as Pendulum
	_park_player()
	await step(2)
	pendulum.seek_tick(35999)
	await step(1)
	var seconds := float(pendulum.tick_count()) / 60.0
	var period := TAU * sqrt(120.0 / 980.0)
	var angle := deg_to_rad(50.0) * sin(TAU * (seconds / period + 0.25))
	var expected := Vector2(sin(angle), cos(angle)) * 120.0
	var got := _local(pendulum)
	check(got.distance_to(expected) < 0.01, "at tick %d it is %s, expected %s" % [pendulum.tick_count(), got, expected])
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


func test_a_deactivated_pendulum_is_harmless_and_still() -> void:
	await arena_begin()
	var pendulum := add_trap(SCENE, Vector2.ZERO, {}) as Pendulum
	_hold_chest_at(Vector2(0.0, pendulum.length))
	await step_until(func() -> bool: return deaths > 0, 60)
	await wait_for_respawn()
	deaths = 0
	pendulum.set_active(false)
	await step(2)
	var at := _local(pendulum)
	_hold_chest_at(at)
	await step(200)
	check(deaths == 0, "an inactive pendulum never hurt")
	check(_local(pendulum).is_equal_approx(at), "and did not move")
	pendulum.set_active(true)
	await step(200)
	check(deaths > 0, "it works again when switched back on")
	await arena_end()


func test_the_full_circle_goes_all_the_way_round() -> void:
	await arena_begin()
	var pendulum := add_trap(SCENE, Vector2.ZERO, {"full_circle": true}) as Pendulum
	_park_player()
	var highest := 1000.0
	for i in int(pendulum.period() * 60.0) + 2:
		await step(1)
		highest = minf(highest, _local(pendulum).y)
	check(highest < -pendulum.length + 1.0, "it reached the top (y %.1f)" % highest)
	await arena_end()


func _measure_period(length: float) -> int:
	var pendulum := add_trap(SCENE, Vector2.ZERO, {"length": length}) as Pendulum
	_park_player()
	var crossings := 0
	var last_sign := 1.0
	var ticks := 0
	for i in 600:
		await step(1)
		var x := _local(pendulum).x
		if x != 0.0 and signf(x) != last_sign:
			crossings += 1
			last_sign = signf(x)
			if crossings == 2:
				ticks = pendulum.tick_count()
				break
	var expected := pendulum.period() * 60.0
	check(absf(float(ticks) - expected) <= 1.5, "length %d swings in %d ticks, expected %.1f" % [int(length), ticks, expected])
	metric("pendulum_period_ticks_%dpx" % int(length), ticks)
	pendulum.queue_free()
	await step(2)
	return ticks


func test_the_period_follows_the_length() -> void:
	await arena_begin()
	var short := await _measure_period(48.0)
	var middle := await _measure_period(96.0)
	var long := await _measure_period(160.0)
	check(short < middle and middle < long, "longer chains swing slower (%d, %d, %d)" % [short, middle, long])
	await arena_end()


func test_a_pendulum_stopped_mid_swing_stops_redrawing() -> void:
	await arena_begin()
	var pendulum := add_trap(SCENE, Vector2.ZERO, {}) as Pendulum
	_park_player()
	await step(70)
	pendulum.set_active(false)
	await step(3)
	check(not pendulum.is_processing(), "an inactive pendulum does not redraw every frame")
	check(pendulum.drawn_tip().is_equal_approx(_local(pendulum)), "and it is drawn where it hangs, not between two old poses")
	pendulum.set_active(true)
	await step(1)
	check(pendulum.is_processing(), "it redraws again once switched back on")
	await arena_end()


func test_a_pendulum_that_starts_inactive_looks_inactive() -> void:
	await arena_begin()
	var pendulum := add_trap(SCENE, Vector2.ZERO, {"active": false}) as Pendulum
	_hold_chest_at(Vector2(0.0, pendulum.length))
	await step(60)
	check(pendulum.modulate.a < 1.0, "it is drawn faded from the first frame")
	check(not pendulum.is_processing() and deaths == 0, "and is harmless and idle")
	await arena_end()
