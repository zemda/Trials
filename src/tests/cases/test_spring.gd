extends TrialsTest

const ORIGIN := Vector2(0.0, -7000.0)
const SpringScene := preload("res://nodes/environment/world/spring/Spring.tscn")

var _solids: Array[Node] = []


func _solid(level: Node, centre: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = size
	shape.shape = rectangle
	body.add_child(shape)
	level.add_child(body)
	body.global_position = centre
	_solids.append(body)


func _floor(level: Node) -> void:
	_solid(level, ORIGIN + Vector2(0.0, 16.0), Vector2(2000.0, 32.0))


func _spring(level: Node, at: Vector2, rot := 0.0, speed := 620.0) -> Spring:
	var spring: Spring = SpringScene.instantiate()
	spring.launch_speed = speed
	spring.rotation = rot
	level.add_child(spring)
	spring.global_position = at
	_solids.append(spring)
	return spring


func _clear() -> void:
	await release_inputs()
	for node in _solids:
		if is_instance_valid(node):
			node.queue_free()
	_solids.clear()
	await physics_frames(2)


func _place(at: Vector2, velocity := Vector2.ZERO) -> void:
	player().global_position = at
	player().velocity = velocity
	await physics_frames(10)


func _wait_launch(frames := 120) -> bool:
	for tick in frames:
		await get_tree().physics_frame
		if player().velocity.y < -380.0:
			return true
	return false


func _apex_after_launch(jump := "", frames := 200) -> float:
	var launched: bool = await _wait_launch()
	check(launched, "spring launched the player")
	if jump != "":
		press("move_up")
		if jump == "tap":
			await get_tree().physics_frame
			release("move_up")
	var top := player().global_position.y
	for tick in frames:
		top = minf(top, player().global_position.y)
		if player().velocity.y >= 0.0:
			break
		await get_tree().physics_frame
	return ORIGIN.y - top


func test_apex_height_per_speed() -> void:
	var level: Node = await load_level("res://levels/level01/Level01.tscn")
	_floor(level)
	for speed in [400.0, 620.0, 800.0]:
		var spring := _spring(level, ORIGIN, 0.0, speed)
		await _place(ORIGIN + Vector2(-60.0, 0.0))
		player().global_position = ORIGIN + Vector2(0.0, -40.0)
		player().velocity = Vector2.ZERO
		var apex := await _apex_after_launch()
		metric("spring_apex_%d" % int(speed), apex)
		check(apex > speed * speed / 2000.0 * 0.9 + 1.0, "speed %d gives a sensible apex (%.1f px)" % [speed, apex])
		spring.queue_free()
		await physics_frames(2)
		await _place(ORIGIN + Vector2(-300.0, 0.0))
	await _clear()


func test_launch_height_is_the_same_for_every_arrival() -> void:
	var level: Node = await load_level("res://levels/level01/Level01.tscn")
	_floor(level)
	_spring(level, ORIGIN)
	var apexes: Array[float] = []
	for drop in [40.0, 120.0, 400.0]:
		await _place(ORIGIN + Vector2(-100.0, 0.0))
		player().global_position = ORIGIN + Vector2(0.0, -drop)
		player().velocity = Vector2.ZERO
		apexes.append(await _apex_after_launch())
	await _place(ORIGIN + Vector2(-60.0, 0.0))
	press("move_right")
	apexes.append(await _apex_after_launch())
	await release_inputs()
	await _place(ORIGIN + Vector2(-60.0, 0.0))
	press("move_right")
	apexes.append(await _apex_after_launch())
	await release_inputs()
	await _place(ORIGIN + Vector2(-60.0, 0.0))
	press("move_right")
	apexes.append(await _apex_after_launch("hold"))
	await release_inputs()
	await _place(ORIGIN + Vector2(-60.0, 0.0))
	press("move_right")
	apexes.append(await _apex_after_launch("tap"))
	await release_inputs()
	for apex in apexes:
		check_near(apex, apexes[0], 1.0, "apex %.1f matches %.1f" % [apex, apexes[0]])
	metric("spring_apex_spread", apexes.max() - apexes.min())
	await _clear()


func test_sideways_speed_is_kept_or_dropped() -> void:
	var level: Node = await load_level("res://levels/level01/Level01.tscn")
	_floor(level)
	var spring := _spring(level, ORIGIN)
	player().global_position = ORIGIN + Vector2(-10.0, -10.0)
	player().velocity = Vector2(200.0, 0.0)
	await _wait_launch()
	check(player().velocity.x > 150.0, "sideways speed kept (%.0f)" % player().velocity.x)
	await _place(ORIGIN + Vector2(-300.0, 0.0))
	await get_tree().physics_frame
	spring.keep_sideways_speed = false
	player().global_position = ORIGIN + Vector2(-10.0, -10.0)
	player().velocity = Vector2(200.0, 0.0)
	await _wait_launch()
	check_near(player().velocity.x, 0.0, 1.0, "sideways speed dropped")
	await _clear()


func test_wall_spring_throws_sideways() -> void:
	var level: Node = await load_level("res://levels/level01/Level01.tscn")
	_floor(level)
	_solid(level, ORIGIN + Vector2(-60.0, -200.0), Vector2(32.0, 600.0))
	_spring(level, ORIGIN + Vector2(-44.0, -12.0), PI / 2.0)
	await _place(ORIGIN + Vector2(-20.0, 0.0))
	press("move_left")
	var start_x: float = player().global_position.x
	var far := 0.0
	for tick in 90:
		await get_tree().physics_frame
		far = maxf(far, player().global_position.x - start_x)
	await release_inputs()
	check(far > 100.0, "wall spring pushes the player away from the wall (%.0f px)" % far)
	await _clear()


func test_chain_of_springs_both_fire() -> void:
	var level: Node = await load_level("res://levels/level01/Level01.tscn")
	_floor(level)
	_spring(level, ORIGIN + Vector2(0.0, -150.0), PI, 200.0)
	_spring(level, ORIGIN)
	await _place(ORIGIN + Vector2(-300.0, 0.0))
	player().global_position = ORIGIN + Vector2(0.0, -40.0)
	player().velocity = Vector2.ZERO
	var flips := 0
	var previous := 0.0
	for tick in 45:
		await get_tree().physics_frame
		var vy: float = player().velocity.y
		if previous < -200.0 and vy > 150.0 and vy < 215.0:
			flips += 1
		previous = vy
	check(flips == 1, "ceiling spring fired exactly once after the floor spring (%d)" % flips)
	await _clear()


func test_no_extra_coyote_jump_after_launch() -> void:
	var level: Node = await load_level("res://levels/level01/Level01.tscn")
	_floor(level)
	_spring(level, ORIGIN)
	await _place(ORIGIN + Vector2(-40.0, 0.0))
	press("move_right")
	await _wait_launch()
	await release_inputs()
	press("move_up")
	for i in 3:
		await get_tree().physics_frame
	var vy: float = player().velocity.y
	check(vy < -480.0, "jump right after a launch is ignored (vy %.0f)" % vy)
	await _clear()


func test_run_speed_carries_the_player_past_the_spring() -> void:
	var level: Node = await load_level("res://levels/level01/Level01.tscn")
	_floor(level)
	_spring(level, ORIGIN)
	await _place(ORIGIN + Vector2(-160.0, 0.0))
	press("move_right")
	await _wait_launch(240)
	var start_x := player().global_position.x
	var landed := false
	for tick in 300:
		await get_tree().physics_frame
		if player().is_on_floor() and player().velocity.y >= 0.0:
			landed = true
			break
	release("move_right")
	check(landed, "player lands again after the spring")
	var distance := player().global_position.x - start_x
	metric("spring_run_distance_px", distance)
	check(distance > 100.0, "running into a spring carries the player forward (%.0f)" % distance)
	await _clear()


func test_a_second_hit_replaces_the_squash_tween() -> void:
	var level: Node = await load_level("res://levels/level01/Level01.tscn")
	var spring := _spring(level, ORIGIN)
	player().global_position = ORIGIN + Vector2(0.0, -20.0)
	spring.body_entered.emit(player())
	var tweens := get_tree().get_processed_tweens().size()
	await physics_frames(2)
	spring.body_entered.emit(player())
	await physics_frames(1)
	check(get_tree().get_processed_tweens().size() == tweens, "squash tweens piled up")
	await _clear()
