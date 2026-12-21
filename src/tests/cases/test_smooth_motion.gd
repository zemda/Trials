extends "res://tests/cases/rope_test.gd"


func test_option_switches_interpolation() -> void:
	check(GameOptions.DEFAULTS["smooth_motion_enabled"] == true, "smooth motion is not on by default")
	GameOptions.set_smooth_motion_enabled(false)
	check(not GameOptions.smooth_motion_enabled(), "option was not saved")
	check(not get_tree().physics_interpolation, "interpolation stayed on")
	check(Engine.physics_jitter_fix == ProjectSettings.get_setting("physics/common/physics_jitter_fix"), "jitter fix was not restored")
	GameOptions.set_smooth_motion_enabled(true)
	check(get_tree().physics_interpolation, "interpolation did not come back on")
	check(Engine.physics_jitter_fix == 0.0, "jitter fix stays on with interpolation")

	var screen: Node = load("res://ui/settings_screen/SettingsScreen.tscn").instantiate()
	add_child(screen)
	await physics_frames(2)
	var smooth: CheckButton = screen.get_node("VBoxContainer/TabContainer/Video/Video/SmoothButton")
	check(smooth.button_pressed, "checkbox does not show the option")
	smooth.button_pressed = false
	screen._on_apply_pressed()
	check(not GameOptions.smooth_motion_enabled() and not get_tree().physics_interpolation, "settings screen did not turn smooth motion off")
	smooth.button_pressed = true
	screen._on_apply_pressed()
	check(GameOptions.smooth_motion_enabled(), "checkbox is not read back")
	screen.queue_free()
	GameOptions.set_smooth_motion_enabled(true)
