extends TrialsTest
## How far and how high the player jumps. Levels are built on these numbers and
## the thesis fixes the movement tuning, so a change here must be deliberate.

const TILE := 16.0
# Far above every level, where nothing else is in the way.
const ORIGIN := Vector2(0.0, -7000.0)


func _floor(level: Node, length: float) -> StaticBody2D:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(length, 32.0)
	shape.shape = rectangle
	body.add_child(shape)
	level.add_child(body)
	body.global_position = ORIGIN + Vector2(length * 0.5 - 100.0, 16.0)
	return body


## Runs right at full speed, jumps, and returns the flight as offsets from the
## take-off point, one per physics tick, until the player is back on the floor.
func _running_jump() -> PackedVector2Array:
	player().global_position = ORIGIN
	player().velocity = Vector2.ZERO
	await physics_frames(10)
	press("move_right")
	await physics_frames(40)
	var takeoff := player().global_position
	press("move_up")
	var arc := PackedVector2Array()
	for tick in 200:
		await get_tree().physics_frame
		arc.append(player().global_position - takeoff)
		if tick > 2 and player().is_on_floor():
			break
	await release_inputs()
	return arc


func _apex(arc: PackedVector2Array) -> float:
	var highest := 0.0
	for point in arc:
		highest = maxf(highest, -point.y)
	return highest


## Horizontal distance at which the falling player passes a floor `rise` px
## above the take-off floor. -1 if the jump never gets there.
func _reach_at(arc: PackedVector2Array, rise: float) -> float:
	var passed_apex := false
	for i in range(1, arc.size()):
		if arc[i].y > arc[i - 1].y:
			passed_apex = true
		if passed_apex and -arc[i - 1].y >= rise and -arc[i].y <= rise:
			return arc[i - 1].x
	return -1.0


func test_jump_height_and_reach_are_what_levels_are_built_on() -> void:
	var level: Node = await load_level("res://levels/level01/Level01.tscn")
	var ground := _floor(level, 1600.0)
	await physics_frames(3)

	var full := await _running_jump()
	metric("run_speed_px_s", snappedf(player().movement_data.speed, 0.1))
	metric("full_jump_apex_px", snappedf(_apex(full), 0.1))
	metric("full_jump_flat_reach_px", snappedf(full[full.size() - 1].x, 0.1))
	for rise_tiles in [4, 3, 2, 1]:
		metric("full_jump_reach_px_at_rise_%d_tiles" % rise_tiles, snappedf(_reach_at(full, rise_tiles * TILE), 0.1))

	# 370 px/s up against 980 px/s^2 at 220 px/s; the first tick of a jump has no gravity.
	check_near(_apex(full), 73.0, 2.0, "full jump height")
	check_near(full[full.size() - 1].x, 179.7, 6.0, "full running jump length on flat ground")
	check_near(_reach_at(full, 4.0 * TILE), 121.0, 8.0, "running jump length onto a floor 4 tiles up")
	check(_apex(full) > 4.0 * TILE, "a 4 tile step can be jumped")
	check(_apex(full) < 5.0 * TILE, "a 5 tile step cannot")
	ground.queue_free()
	await physics_frames(2)
