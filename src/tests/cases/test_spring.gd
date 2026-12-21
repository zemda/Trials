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
