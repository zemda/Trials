extends WindTest

const CRUSHER := preload("res://nodes/environment/traps/crusher/crusher.tscn")
const SAW := preload("res://nodes/environment/traps/rail_saw/rail_saw.tscn")


func test_flying_passes_through_a_wall_and_unranks_the_run() -> void:
	await load_level(LevelCatalog.first())
	var start := player().global_position
	await tap_z()
	await physics_frames(2)
	check(player().collision_mask == 0, "the player still collides while flying")
	check(GameManager.session.unranked_reason() == FlyMode.REASON, "the run is %s" % GameManager.session)

	press("move_left")
	await physics_frames(120)
	release("move_left")
	check(player().global_position.x < start.x - 300.0, "flying only got to %s from %s" % [player().global_position, start])
	check(is_zero_approx(player().velocity.length()), "flying built up velocity %s" % player().velocity)

	await tap_z()
	await physics_frames(2)
	check(player().collision_mask != 0, "the collision did not come back")


func test_nothing_kills_or_pushes_a_flying_player() -> void:
	await arena_begin()
	floor_box()
	add_trap(CRUSHER, Vector2.ZERO, {})
	big_zone(Vector2.RIGHT, 1.5)
	await place_player(Vector2(0.0, -3.0))
	await tap_key(KEY_Z)
	await physics_frames(2)
	var at := player().global_position
	await step(200)
	check(deaths == 0, "the crusher killed a flying player")
	player().die()
	player().knockback(Vector2.RIGHT, 300.0)
	await step(30)
	check(deaths == 0 and not player().is_dead, "die() got through while flying")
	check(player().global_position.is_equal_approx(at) and player().velocity == Vector2.ZERO, "something moved the flying player to %s" % player().global_position)
	check(is_zero_approx(player().animated_sprite_2d.rotation), "the wind leans a flying player")
	await arena_end()


func test_a_blade_does_not_kill_a_flying_player() -> void:
	await arena_begin()
	var saw := add_trap(SAW, Vector2.ZERO, {}) as RailSaw
	await place_player(Vector2.ZERO)
	await tap_key(KEY_Z)
	for i in 120:
		held = saw.blade_position() + Vector2(0.0, -16.0)
		await step(1)
	check(deaths == 0, "the blade killed a flying player")
	await arena_end()


func test_leaving_fly_inside_a_wall_puts_the_player_on_a_free_spot() -> void:
	await arena_begin()
	box(Rect2(-200.0, 0.0, 400.0, 100.0))
	await place_player(Vector2(0.0, -3.0))
	await tap_key(KEY_Z)
	await physics_frames(2)
	player().global_position = ORIGIN + Vector2(0.0, 50.0)
	await tap_key(KEY_Z)
	await physics_frames(2)
	check(not player().untouchable and player().collision_mask != 0, "the player stayed untouchable")
	check(not player().test_move(player().global_transform, Vector2.ZERO, null, 0.0), "the player is stuck in the wall at %s" % player().global_position)
	await physics_frames(60)
	check(player().is_on_floor() and deaths == 0, "the player did not settle on the floor")
	await arena_end()


func test_escape_skips_the_level_in_a_debug_build() -> void:
	await load_level(LevelCatalog.first())
	await tap_key(KEY_ESCAPE)
	await physics_frames(2)
	check(not get_tree().paused, "escape paused instead of skipping")
	check(GameManager.session.unranked_reason() == DebugTools.LEVEL_SKIP, "escape did not skip the level")


func tap_z() -> void:
	await tap_key(KEY_Z)


func tap_key(keycode: Key) -> void:
	var key := InputEventKey.new()
	key.keycode = keycode
	key.physical_keycode = keycode
	key.pressed = true
	Input.parse_input_event(key)
	await between_ticks()
