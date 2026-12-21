extends AbilityTest

const CRYSTAL := Vector2(600.0, -104.0)
const START := Vector2(40.0, -32.0)


func _hud() -> AbilityHud:
	return player().get_node("AbilityHud")


func test_the_level_sets_what_the_player_starts_with() -> void:
	level = await load_level(DEMO)
	var abilities := player().abilities
	check(abilities.has(PlayerAbilities.DASH) and not abilities.has(PlayerAbilities.GLIDE) and not abilities.has(PlayerAbilities.SLAM), "the demo starts with dash only")
	check(_hud().visible, "the HUD shows the abilities")
	await load_level("res://levels/level01/Level01.tscn")
	check(not player().abilities.has_any(), "the next level starts without them")
	check(not _hud().visible, "the HUD hides without abilities")


func test_the_crystal_recharges_a_spent_dash_and_grows_back() -> void:
	level = await load_level(DEMO)
	var crystal: DashCrystal = level.get_node("DashCrystal")
	await place(CRYSTAL + Vector2(-60.0, 0.0), 1)
	await tap(AbilityInputs.DASH)
	var refilled := await ticks_until(func() -> bool: return player().abilities.is_dash_charged(), 30)
	check(refilled > 0, "dashing through the crystal recharges the dash")
	check(not crystal.is_ready(), "the crystal is used up")
	await place(START)
	var regrown := await ticks_until(crystal.is_ready, roundi(crystal.respawn_time * Engine.physics_ticks_per_second) + 2)
	check(regrown > 0, "it grows back after respawn_time")

	await place(CRYSTAL + Vector2(-60.0, 0.0), 1)
	await tap(AbilityInputs.DASH)
	await ticks_until(func() -> bool: return not crystal.is_ready(), 30)
	player().die()
	await physics_frames(5)
	check(crystal.is_ready(), "a death restores the crystal")
	await physics_frames(60)
	check(player().abilities.is_dash_charged(), "a death restores the dash")
	await clear()
