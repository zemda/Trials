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
	check_near(rock._body.position.y, 0.0, 0.001, "it has not moved yet")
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


func test_it_does_not_trigger_when_the_player_is_outside_the_zone() -> void:
	await arena_begin()
	var rock := _arena()
	hold_at(Vector2(40.0, 150.0))
	await step(120)
	check(rock.state == Stalactite.State.HANGING, "it keeps hanging")
	hold_at(Vector2(0.0, 150.0 + rock.trigger_depth))
	await step(60)
	check(rock.state == Stalactite.State.HANGING, "it ignores a player deeper than trigger_depth")
	await arena_end()


func test_it_does_not_trigger_through_a_wall() -> void:
	await arena_begin()
	var rock := _arena()
	box(Rect2(-30.0, 60.0, 60.0, 8.0))
	await physics_frames(2)
	hold_at(Vector2(0.0, 150.0))
	await step(90)
	check(rock.state == Stalactite.State.HANGING, "a ledge in between blocks the view")
	await arena_end()


func test_a_player_beside_the_falling_rock_survives() -> void:
	await arena_begin()
	var rock := _arena(160.0, {"trigger_width": 60.0})
	hold_at(Vector2(30.0, 150.0))
	var seen := [false]
	await step_until(func() -> bool:
		seen[0] = seen[0] or rock.state == Stalactite.State.FALLING
		return rock.state == Stalactite.State.BROKEN, 150)
	check(seen[0], "it fell")
	check(rock.state == Stalactite.State.BROKEN, "it broke on the floor")
	check(deaths == 0, "the player beside it lived")
	await arena_end()


func test_touching_the_hanging_rock_is_safe_unless_enabled() -> void:
	await arena_begin()
	var rock := _arena(160.0, {"trigger_width": 1.0})
	hold_at(Vector2(8.0, 28.0))
	await step(60)
	check(deaths == 0, "touching a hanging stalactite is harmless by default")
	rock.queue_free()
	await step(2)
	add_trap(SCENE, Vector2.ZERO, {"trigger_width": 1.0, "deadly_when_hanging": true})
	await step(10)
	check(deaths >= 1, "deadly_when_hanging kills (%d)" % deaths)
	await arena_end()


func test_it_shatters_into_debris_on_the_floor() -> void:
	await arena_begin()
	var rock := _arena(160.0, {"trigger_width": 60.0})
	var before := get_tree().get_nodes_in_group("debris").size()
	hold_at(Vector2(30.0, 150.0))
	await step_until(func() -> bool: return rock.state == Stalactite.State.BROKEN, 150)
	await step(2)
	check(get_tree().get_nodes_in_group("debris").size() > before, "debris was spawned")
	check(not rock._sprite.visible, "the stalactite itself is gone")
	await arena_end()


func test_the_debris_frees_itself() -> void:
	await arena_begin()
	var rock := _arena(160.0, {"trigger_width": 60.0})
	var before := get_tree().get_nodes_in_group("debris").size()
	hold_at(Vector2(30.0, 150.0))
	await step_until(func() -> bool: return rock.state == Stalactite.State.BROKEN, 150)
	await step(150)
	check(get_tree().get_nodes_in_group("debris").size() == before, "the debris is gone again")
	await arena_end()


func test_it_hangs_again_after_the_player_dies() -> void:
	await arena_begin()
	var rock := _arena()
	hold_at(Vector2(0.0, 150.0))
	await step_until(func() -> bool: return deaths > 0, 120)
	release_hold()
	await wait_for_respawn()
	await place_player(Vector2(180.0, 150.0))
	check(rock.state == Stalactite.State.HANGING, "hanging again (state %d)" % rock.state)
	check_near(rock._body.position.y, 0.0, 0.001, "back at the ceiling")
	check(rock._sprite.visible, "visible again")
	await arena_end()


func test_it_stays_broken_without_regrow_and_regrows_with_it() -> void:
	await arena_begin()
	var rock := _arena(160.0, {"trigger_width": 60.0})
	hold_at(Vector2(100.0, 150.0))
	rock.trigger_width = 200.0
	await step_until(func() -> bool: return rock.state == Stalactite.State.BROKEN, 200)
	hold_at(Vector2(190.0, 150.0))
	rock.trigger_width = 1.0
	await step(240)
	check(rock.state == Stalactite.State.BROKEN, "with regrow_time 0 it stays broken")
	rock.regrow_time = 1.0
	rock._state_tick = 0
	var states := {}
	for i in 120:
		await step(1)
		states[rock.state] = true
	check(states.has(Stalactite.State.GROWING), "it grows back")
	check(rock.state == Stalactite.State.HANGING, "and hangs again")
	check(rock._sprite.visible, "visible")
	await arena_end()


func test_a_regrown_stalactite_hangs_at_the_ceiling() -> void:
	await arena_begin()
	var rock := _arena(160.0, {"trigger_width": 60.0, "regrow_time": 1.0})
	hold_at(Vector2(30.0, 150.0))
	await step_until(func() -> bool: return rock.state == Stalactite.State.BROKEN, 200)
	hold_at(Vector2(190.0, 150.0))
	rock.trigger_width = 1.0
	await step_until(func() -> bool: return rock.state == Stalactite.State.GROWING, 120)
	check_near(rock.tip().y, ORIGIN.y + Stalactite.SPRITE_SIZE.y, 0.001, "it grows back at the ceiling and not on the floor")
	await arena_end()


func test_a_moving_platform_blocks_the_view() -> void:
	await arena_begin()
	var rock := _arena()
	var platform := box(Rect2(-30.0, 60.0, 60.0, 8.0))
	platform.collision_layer = 1024
	await physics_frames(2)
	hold_at(Vector2(0.0, 150.0))
	await step(90)
	check(rock.state == Stalactite.State.HANGING, "a platform in between blocks the view")
	await arena_end()


func test_inactive_stalactite_does_nothing() -> void:
	await arena_begin()
	var rock := _arena()
	rock.set_active(false)
	hold_at(Vector2(0.0, 150.0))
	await step(150)
	check(rock.state == Stalactite.State.HANGING, "it did not wake up")
	check(deaths == 0, "harmless")
	rock.set_active(true)
	await step_until(func() -> bool: return deaths > 0, 150)
	check(deaths == 1, "active again, it kills")
	await arena_end()


func test_fall_times_for_five_and_ten_tiles() -> void:
	for tiles in [5, 10]:
		await arena_begin()
		var rock := _arena(32.0 + tiles * 16.0)
		hold_at(Vector2(180.0, 20.0))
		rock.trigger_width = 400.0
		await step_until(func() -> bool: return rock.state == Stalactite.State.BROKEN, 200)
		check(rock.state == Stalactite.State.BROKEN, "fell %d tiles" % tiles)
		metric("stalactite_fall_ticks_%d_tiles" % tiles, rock.fall_ticks)
		await arena_end()
