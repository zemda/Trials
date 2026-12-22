extends TrialsTest

const LEVEL := "res://levels/level01/Level01.tscn"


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
	# the camera of a ride before still looks ahead
	GameManager.delete_player()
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
