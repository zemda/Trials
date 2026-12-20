extends TrialsTest

const Background := preload("res://levels/background/background.gd")
const LEVEL := "res://levels/level01/Level01.tscn"
const PAN_TICKS := 120


func _drawn_center(viewport: Viewport) -> Vector2:
	return viewport.get_canvas_transform().affine_inverse() * (viewport.get_visible_rect().size * 0.5)


func _pan_gaps() -> Array[float]:
	var level := await load_level(LEVEL)
	var viewport := level.get_viewport()
	var camera := viewport.get_camera_2d()
	var theme: BackgroundTheme = Background.theme_of(level.get_node("Background").scenery)
	var rates: Array[Vector2] = []
	for layer in theme.layers:
		rates.append(layer.scroll)
	var gaps: Array[float] = []
	press(&"right")
	for i in PAN_TICKS:
		await get_tree().process_frame
		var behind := _drawn_center(viewport) - camera.get_screen_center_position()
		for rate in rates:
			gaps.append((behind * rate).length())
	release_inputs()
	return gaps


func test_backdrop_offsets_follow_the_drawn_camera_at_any_tick_rate() -> void:
	var original := Engine.physics_ticks_per_second
	for ticks in [60, 144]:
		Engine.physics_ticks_per_second = ticks
		var gaps := await _pan_gaps()
		check(not gaps.is_empty(), "level 1 has backdrop layers")
		check(gaps.max() < 0.5, "a layer lags the drawn camera by %.2f px at %d Hz" % [gaps.max(), ticks])
	Engine.physics_ticks_per_second = original


func test_every_theme_deepens_from_sky_to_near_layers() -> void:
	for scenery in Background.Scenery.values():
		var theme: BackgroundTheme = Background.theme_of(scenery)
		var sky := 1.0 - float(theme.params.get(&"parallax_strength", 0.85))
		var name := str(Background.Scenery.keys()[scenery])
		var previous := Vector2.ONE * sky
		for layer in theme.layers:
			var rate: Vector2 = Vector2.ONE * sky if layer.pinned_to_sky else layer.scroll
			check(rate.x >= sky - 0.0001 and rate.y >= sky - 0.0001, "%s: a layer is slower than the sky" % name)
			check(rate.y <= rate.x + 0.0001, "%s: vertical scroll is stronger than horizontal" % name)
			check(rate.x >= previous.x - 0.0001 or name == "SUNSET_COAST", "%s: a nearer layer is slower than the one behind it" % name)
			previous = rate
