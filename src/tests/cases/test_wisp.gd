extends TrialsTest

const WISP_SCENE := preload("res://nodes/enemy/wisp/Wisp.tscn")
const LEVEL := "res://levels/level01/Level01.tscn"
const ORIGIN := Vector2(0.0, -6000.0)
const CHEST := Vector2(0.0, -14.0)

var _level: Node
var _wisp: Wisp
var _walls: Array[StaticBody2D] = []
var _chest := Vector2.ZERO


func _begin() -> void:
	_level = await load_level(LEVEL)
	_wisp = WISP_SCENE.instantiate()
	_level.add_child(_wisp)
	_wisp.global_position = ORIGIN
	_chest = ORIGIN + Vector2(100.0, 0.0)
	await _hold(2)


func _end() -> void:
	player().is_dead = false
	_wisp.queue_free()
	for wall in _walls:
		wall.queue_free()
	_walls.clear()
	await physics_frames(2)


func _hold(frames: int) -> void:
	for i in frames:
		player().global_position = _chest - CHEST
		player().velocity = Vector2.ZERO
		await get_tree().physics_frame


func _until(state: StringName, max_frames: int) -> int:
	for i in max_frames:
		if _wisp.fsm.current_state.state_name == state:
			return i
		await _hold(1)
	return -1


func _state() -> StringName:
	return _wisp.fsm.current_state.state_name


func test_seeing_the_player_starts_the_aim_and_nothing_happens_before_it_ends() -> void:
	await _begin()
	var frames := await _until(&"AIM", 10)
	check(frames >= 0, "the aim started (state %s)" % _state())
	var start := _wisp.global_position
	var aim_frames := int(_wisp.telegraph_time * 60.0) - 4
	for i in aim_frames:
		await _hold(1)
		check(_state() == &"AIM", "still aiming at frame %d (state %s)" % [i, _state()])
		if _state() != &"AIM":
			break
	check_near(_wisp.global_position.distance_to(start), 0.0, 0.01, "the Wisp stands still while aiming")
	check(not _wisp.hit_player and player()._knockback_velocity == Vector2.ZERO, "no knockback during the telegraph")
	check(not _wisp.aim_locked or _wisp.aim_time_left <= _wisp.lock_time + 0.001, "it locks only in the last lock_time")
	await _end()


func test_dash_goes_where_the_player_was_at_the_lock() -> void:
	await _begin()
	await _until(&"AIM", 10)
	for i in 60:
		if _wisp.aim_locked:
			break
		await _hold(1)
	check(_wisp.aim_locked, "the aim locked")
	var locked: Vector2 = _wisp.aim_direction
	check(locked.dot(Vector2.RIGHT) > 0.99, "it aimed at the player (%s)" % locked)
	_chest = ORIGIN + Vector2(0.0, 150.0)
	await _until(&"DASH", 20)
	check(_state() == &"DASH", "the dash started (state %s)" % _state())
	var start := _wisp.global_position
	await _hold(6)
	var travelled := _wisp.global_position - start
	check(travelled.length() > 20.0, "it moved (%.1f px)" % travelled.length())
	check(travelled.normalized().dot(locked) > 0.99, "it flew along the locked direction (%s)" % travelled.normalized())
	check(not _wisp.hit_player, "it did not hit the moved player")
	await _end()
