extends "res://tests/cases/rope_test.gd"

const PLATFORM_LEVEL := "res://levels/level02/Level02.tscn"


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


func test_camera_follows_the_option_and_platforms_stay_on_ticks() -> void:
	GameOptions.set_smooth_motion_enabled(true)
	var level := await load_level(PLATFORM_LEVEL)
	var camera: Camera2D = player().get_node("Camera2D")
	var animation: AnimationPlayer = null
	for node in level.find_children("*", "Path2D", true, false):
		if node is MovingPlatform and not node.loop:
			animation = node.get_node("AnimationPlayer")
			break
	if not check(animation != null, "no moving platform without a loop in " + PLATFORM_LEVEL):
		return
	await physics_frames(2)
	check(not camera.is_transform_notification_enabled(), "camera smooths twice per tick with smooth motion")
	check(animation.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS, "platform does not move on ticks with smooth motion")
	GameOptions.set_smooth_motion_enabled(false)
	await physics_frames(2)
	check(camera.is_transform_notification_enabled(), "camera lost its transform updates without smooth motion")
	check(animation.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS, "platform timing depends on the option")
	GameOptions.set_smooth_motion_enabled(true)


func test_teleport_starts_the_hook_line_at_the_new_place() -> void:
	GameOptions.set_smooth_motion_enabled(true)
	await load_level(PLATFORM_LEVEL)
	var hook: Node2D = player().get_node("GrapplingHook")
	var line: HookLine = hook.get_node("HookLine")
	GameManager.place_player_in_level(player().global_position + Vector2(300.0, -80.0))
	check(line.origin_before_tick().is_equal_approx(hook.global_position), "hook line would be drawn from the old place")
	player().teleport(player().global_position + Vector2(-300.0, 80.0))
	check(line.origin_before_tick().is_equal_approx(hook.global_position), "hook line would be drawn from the old place after a teleport")
	await physics_frames(10)


func test_rope_is_drawn_between_its_last_two_ticks() -> void:
	GameOptions.set_smooth_motion_enabled(true)
	await build_arena(6)
	await attach_at_bottom()
	await physics_frames(2)
	if not check(is_attached(), "player did not grab the rope"):
		return
	press(&"move_right")
	await get_tree().process_frame
	var previous := rope.point_positions()
	var moved := 0.0
	var worst := 0.0
	for i in 40:
		await get_tree().process_frame
		var current := rope.point_positions()
		var shown: PackedVector2Array = rope._shown_points()
		var fraction := Engine.get_physics_interpolation_fraction()
		for p in current.size():
			worst = maxf(worst, shown[p].distance_to(previous[p].lerp(current[p], fraction)))
			moved += previous[p].distance_to(current[p])
		previous = current
	release(&"move_right")
	metric("rope_drawn_error_px", snappedf(worst, 0.001))
	check(moved > 10.0, "rope did not move, so nothing was compared")
	check(worst < 0.01, "rope is not drawn between its last two ticks")

	GameOptions.set_smooth_motion_enabled(false)
	await get_tree().process_frame
	check(rope._shown_points() == rope.point_positions(), "rope is not drawn where it is without smooth motion")
	free_arena()
	GameOptions.set_smooth_motion_enabled(true)
