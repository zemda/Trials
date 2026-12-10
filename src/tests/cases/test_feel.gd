extends TrialsTest
## Visual-only game feel: camera shake, the player effects node, and the
## settings that control them.

const LEVEL := "res://levels/level01/Level01.tscn"


func test_settings_round_trip() -> void:
	GameOptions.set_ghost_enabled(false)
	GameOptions.set_screen_shake_enabled(false)
	check(not GameOptions.ghost_enabled() and not GameOptions.screen_shake_enabled(), "helper did not read what it wrote")
	# The settings screen must carry the values through its own save.
	var screen: Node = load("res://ui/settings_screen/SettingsScreen.tscn").instantiate()
	add_child(screen)
	await physics_frames(2)
	screen._save_settings()
	check(not GameOptions.ghost_enabled() and not GameOptions.screen_shake_enabled(), "settings screen save lost the gameplay options")
	GameOptions.set_ghost_enabled(true)
	GameOptions.set_screen_shake_enabled(true)
	check(GameOptions.ghost_enabled() and GameOptions.screen_shake_enabled(), "re-enabling failed")
	screen.queue_free()


func test_camera_shake() -> void:
	GameOptions.set_screen_shake_enabled(true)
	await load_level(LEVEL)
	var camera: Camera2D = player().get_node("Camera2D")
	check(camera.offset == Vector2.ZERO, "camera offset not zero at rest")
	camera.shake(6.0, 0.3)
	await physics_frames(5)
	check(camera.offset != Vector2.ZERO, "camera did not shake")
	check(camera.offset.length() <= 6.0 * 1.5, "shake exceeded its strength")
	await physics_frames(40) # 0.67 s > 0.3 s
	check(camera.offset == Vector2.ZERO, "camera offset not exactly zero after the shake")

	GameOptions.set_screen_shake_enabled(false)
	camera.shake(6.0, 0.3)
	await physics_frames(5)
	check(camera.offset == Vector2.ZERO, "camera shook although the setting is off")
	GameOptions.set_screen_shake_enabled(true)


func test_effects_emit_on_landing() -> void:
	await load_level(LEVEL)
	var fx := player().get_node_or_null("PlayerEffects") as PlayerEffects
	if not check(fx != null, "player has no PlayerEffects node"):
		return
	await physics_frames(30)
	var landings := fx.landing_count
	var jumps := fx.jump_count
	press(&"move_up")
	await physics_frames(6)
	release(&"move_up")
	await physics_frames(150)
	check(fx.jump_count > jumps, "jump puff did not trigger")
	check(fx.landing_count > landings, "landing dust did not trigger")


func test_death_burst_and_light_shake() -> void:
	GameOptions.set_screen_shake_enabled(true)
	await load_level(LEVEL)
	var fx := player().get_node("PlayerEffects") as PlayerEffects
	var camera: Camera2D = player().get_node("Camera2D")
	var deaths := fx.death_count
	player().player_death.emit()
	await physics_frames(3)
	check(fx.death_count == deaths + 1, "death burst did not fire")
	check(camera.offset != Vector2.ZERO, "no light shake on death")
	await physics_frames(60)
	check(camera.offset == Vector2.ZERO, "death shake left an offset")
