extends TrapTest

const SCENE := preload("res://nodes/environment/traps/stalactite/stalactite.tscn")


func _arena(floor_y: float = 160.0, props: Dictionary = {}) -> Stalactite:
	box(Rect2(-200.0, -20.0, 400.0, 20.0))
	box(Rect2(-200.0, floor_y, 400.0, 20.0))
	return add_trap(SCENE, Vector2.ZERO, props) as Stalactite


func test_it_waits_out_the_warning_before_falling() -> void:
	await arena_begin()
	var rock := _arena()
	hold_at(Vector2(0.0, 150.0))
	await step(4)
	check(rock.state == Stalactite.State.WARNING, "it warns as soon as the player is below (state %d)" % rock.state)
	var warn_ticks := int(round(rock.warn_time * 60.0))
	await step(warn_ticks - 8)
	check(rock.state == Stalactite.State.WARNING, "still warning just before the end")
	check_near(rock.body.position.y, 0.0, 0.001, "it has not moved yet")
	await step(12)
	check(rock.state == Stalactite.State.FALLING or deaths > 0, "it lets go after the warning")
	await arena_end()


func test_it_kills_the_player_it_falls_on() -> void:
	await arena_begin()
	_arena()
	hold_at(Vector2(0.0, 150.0))
	var frames := await step_until(func() -> bool: return deaths > 0, 120)
	check(frames > 0, "the player died")
	check(deaths == 1, "one death (%d)" % deaths)
	await arena_end()
