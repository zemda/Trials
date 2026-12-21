extends AbilityTest

const BLOCK := Vector2(64.0, 16.0)


func _body() -> RigBody:
	return (player().get_node("Rig") as PlayerRig).body


func _hips_lift() -> float:
	var body := _body()
	return player().global_position.y - (body.hips[0].y + body.hips[1].y) * 0.5


func test_a_foot_over_a_ledge_hangs_and_the_other_stays_planted() -> void:
	await arena(0)
	var block := ORIGIN + Vector2(300.0, -BLOCK.y * 0.5)
	solid(block, BLOCK)
	for side: float in [-1.0, 1.0]:
		await place(block + Vector2(side * (BLOCK.x * 0.5 + 2.0), -BLOCK.y))
		var feet := _body().legs.stepper.feet
		var lowest := -INF
		for tick in 30:
			await get_tree().physics_frame
			if feet[0].planted != feet[1].planted:
				var hanging := feet[1] if feet[0].planted else feet[0]
				var planted := feet[0] if feet[0].planted else feet[1]
				lowest = maxf(lowest, hanging.position.y - planted.position.y)
		check(player().is_on_floor(), "the player stands on the edge")
		check(lowest > -INF, "one foot planted on the block, one over the drop (side %+.0f)" % side)
		check(lowest <= RigPose.PIXEL * 1.5, "the hanging foot reached %.1f px below the planted one (side %+.0f)" % [lowest, side])
	await clear()


func test_flying_keeps_the_airborne_pose_near_the_ground() -> void:
	await arena(0)
	await tap_key(KEY_Z)
	press("move_up")
	await physics_frames(4)
	release("move_up")
	await physics_frames(30)
	check(player().get_node("Rig/Modes").current_state.state_name == &"FLY", "a flying figure holds the fly pose")
	check(not _body().legs.grounded, "a flying figure has no feet on the ground")
	await tap_key(KEY_Z)
	await clear()


func test_a_ledge_above_a_slope_does_not_sink_the_figure() -> void:
	await arena(0)
	await physics_frames(20)
	var standing := _hips_lift()
	var ramp := StaticBody2D.new()
	var shape := CollisionPolygon2D.new()
	shape.polygon = PackedVector2Array([Vector2(0, 0), Vector2(520, -300), Vector2(520, 0)])
	ramp.add_child(shape)
	add(ramp, ORIGIN + Vector2(100.0, 0.0))
	var block := ORIGIN + Vector2(268.0, -140.0)
	solid(block, BLOCK)
	await place(block + Vector2(BLOCK.x * 0.5 + 2.0, -BLOCK.y))
	var sunk := 0.0
	for tick in 30:
		await get_tree().physics_frame
		sunk = maxf(sunk, standing - _hips_lift())
	check(player().is_on_floor(), "the player stands on the ledge")
	check(sunk < 2.5, "the figure sank %.1f px into the ledge it stands on" % sunk)
	await clear()


func test_falling_hands_hang_below_the_shoulders() -> void:
	await arena(0)
	await place(ORIGIN + Vector2(0.0, -400.0), 1)
	var body := _body()
	var highest := -INF
	for tick in 30:
		await get_tree().physics_frame
		if tick > 12:
			for i in 2:
				highest = maxf(highest, body.shoulders[i].y - body.arms.hands[i].y)
	check(player().velocity.y > 300.0, "the player is in a fast fall")
	check(highest < 0.0, "a falling hand rose %.1f px above its shoulder" % highest)
	await clear()


func tap_key(keycode: Key) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = keycode
	key.pressed = true
	Input.parse_input_event(key)
	await between_ticks()
	var up := key.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event(up)
	await between_ticks()
