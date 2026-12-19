extends TrialsTest

const LEVEL := "res://levels/level02/Level02.tscn"


func test_looping_platform_returns_to_start_on_death() -> void:
	var level := await load_level(LEVEL)
	var platform: MovingPlatform = null
	for node in level.find_children("*", "Path2D", true, false):
		if node is MovingPlatform and node.loop:
			platform = node
			break
	if not check(platform != null, "no looping platform in " + LEVEL):
		return
	await physics_frames(30)
	check(platform.get_progress() > 1.0, "platform did not move")
	player().player_death.emit()
	check_near(platform.get_progress(), 0.0, 0.001, "platform kept its progress after death")
