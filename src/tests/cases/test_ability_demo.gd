extends AbilityTest

const SETTINGS_SCENE := preload("res://ui/settings_screen/SettingsScreen.tscn")
const CONFIG_PATH := "user://settings.cfg"
const GLIDE_SHRINE := Vector2(808.0, -32.0)
const CRYSTAL := Vector2(600.0, -104.0)
const WIDE_PIT := Vector2(448.0, 768.0)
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


func test_a_shrine_grant_lasts_until_the_level_is_reloaded() -> void:
	level = await load_level(DEMO)
	var card: Control = _hud().get_node("Card")
	await place(GLIDE_SHRINE)
	check(player().abilities.has(PlayerAbilities.GLIDE), "the shrine grants glide")
	check(card.modulate.a > 0.9, "a card names what was gained")
	check(_hud().get_node("Card/Title").text == "GLIDE", "the card says glide")
	player().die()
	await physics_frames(90)
	check(player().abilities.has(PlayerAbilities.GLIDE) and player().abilities.has(PlayerAbilities.DASH), "glide is kept after a death")
	level = await load_level(DEMO)
	check(not player().abilities.has(PlayerAbilities.GLIDE), "reloading the level takes it away again")
	await clear()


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


func test_a_run_crosses_the_wide_pit_with_the_crystal() -> void:
	level = await load_level(DEMO)
	await place(Vector2(WIDE_PIT.x - 48.0, -32.0))
	press("move_right")
	await ticks_until(func() -> bool: return player().global_position.x > WIDE_PIT.x - 10.0, 60)
	await jump_to_apex()
	await tap(AbilityInputs.DASH)
	var refilled := await ticks_until(func() -> bool: return player().abilities.is_dash_charged(), 15)
	check(refilled > 0, "a dash from the jump's apex passes through the crystal")
	await tap(AbilityInputs.DASH)
	var landed := await ticks_until(func() -> bool: return player().is_on_floor(), 120)
	var at := player().global_position
	check(landed > 0 and at.x > WIDE_PIT.y and at.y < 0.0, "jump, dash, crystal, dash clears the pit (landed at %s)" % at)
	await clear()


func test_the_crystal_ignores_a_charged_dash() -> void:
	level = await load_level(DEMO)
	var crystal: DashCrystal = level.get_node("DashCrystal")
	await place(CRYSTAL, 5)
	check(crystal.is_ready(), "a charged player passes the crystal without using it")
	await clear()


func test_dash_and_slam_can_be_rebound_and_the_binding_is_kept() -> void:
	var saved_before := FileAccess.get_file_as_string(CONFIG_PATH) if FileAccess.file_exists(CONFIG_PATH) else ""
	var menu: Control = SETTINGS_SCENE.instantiate()
	add_child(menu)
	await get_tree().process_frame
	var keys: KeybindPanel = menu.get_node("VBoxContainer/TabContainer/Controls")
	check(KeybindPanel.action_names().has("dash") and KeybindPanel.action_names().has("slam"), "the controls list has dash and slam")
	check(keys._default_bindings["dash"][0] == {"type": "key", "keycode": KEY_Q}, "dash defaults to Q")
	check(keys._default_bindings["slam"][0] == {"type": "key", "keycode": KEY_C}, "slam defaults to C")

	var key := InputEventKey.new()
	key.physical_keycode = KEY_Z
	keys.rebind("dash", key, 0)
	menu._on_apply_pressed()
	menu.queue_free()
	InputMap.erase_action(AbilityInputs.DASH)
	var reopened: Control = SETTINGS_SCENE.instantiate()
	add_child(reopened)
	await get_tree().process_frame
	check(AbilityInputs.label(AbilityInputs.DASH) == "Z", "the saved binding is applied on the next start (got %s)" % AbilityInputs.label(AbilityInputs.DASH))
	reopened.queue_free()

	if saved_before == "":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CONFIG_PATH))
	else:
		var file := FileAccess.open(CONFIG_PATH, FileAccess.WRITE)
		file.store_string(saved_before)
		file.close()
	GameOptions.reload()
	InputMap.erase_action(AbilityInputs.DASH)
	AbilityInputs.register()


func test_ability_names_parse_to_flags() -> void:
	check(AbilityCatalog.flags_from("dash, slam") == DASH | SLAM, "dash, slam parses")
	check(AbilityCatalog.flags_from("Glide") == GLIDE, "names ignore case")
	check(AbilityCatalog.flags_from("dash, fly") == -1, "an unknown name is rejected")
