extends TrapTest

const SCENE := preload("res://nodes/environment/traps/crusher/crusher.tscn")


func _stand_y(floor_y: float) -> float:
	return floor_y - 3.0


func _cycle(props: Dictionary = {}) -> Crusher:
	var all := {"mode": Crusher.Mode.CYCLE, "period": 3.0}
	all.merge(props, true)
	return add_trap(SCENE, Vector2.ZERO, all) as Crusher


func test_it_crushes_a_player_under_it() -> void:
	await arena_begin()
	box(Rect2(-100.0, 100.0, 200.0, 20.0))
	add_trap(SCENE, Vector2.ZERO, {})
	player().global_position = ORIGIN + Vector2(0.0, _stand_y(100.0))
	player().velocity = Vector2.ZERO
	var frames := await step_until(func() -> bool: return deaths > 0, 200)
	check(frames > 0, "the slam killed the player under it")
	await arena_end()


func test_it_does_not_kill_a_player_standing_on_top() -> void:
	await arena_begin()
	box(Rect2(-100.0, 140.0, 200.0, 20.0))
	var crusher := _cycle({"period": 4.0, "max_travel": 80.0})
	player().global_position = ORIGIN + Vector2(0.0, -16.0 - 3.0)
	player().velocity = Vector2.ZERO
	await step(60 * 14)
	check(crusher.slam_count >= 3, "it slammed under the player (%d)" % crusher.slam_count)
	check(deaths == 0, "standing on top is safe (%d deaths)" % deaths)
	await arena_end()
