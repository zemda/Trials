extends "res://tests/cases/grapple_test.gd"

const LEVELS := ["res://levels/level03/Level03.tscn", "res://levels/level04/Level04.tscn"]
const DISTANCES := [60.0, 240.0, 470.0, 498.0, 509.0, 560.0]
const SIDEWAYS := [-110.0, 0.0, 110.0]
const BREAK_EFFECT := preload("res://nodes/environment/world/hook_point/hook_point_break.gd")
const FRAGILE_RAIL := preload("res://assets/sprites/world/hook_point/hook_point_rail_fragile.svg")
const COST_RUNS := 300
const COST_LIMIT_USEC := 200.0


class Holder extends Node:
	var player: Player
	var feet := Vector2.INF

	func _physics_process(_delta: float) -> void:
		if feet != Vector2.INF:
			player.global_position = feet
			player.velocity = Vector2.ZERO


## Lights the point the way the aim does, then shoots on the same tick from the same hand.
class AimShooter extends Node:
	var target: Vector2
	var aimed: HookPoint = null
	var blocked := false
	var caught: Node = null
	var done := false

	func _physics_process(_delta: float) -> void:
		var hook := get_parent()
		var aim: HookAim = hook.get_node("Aim")
		aim.aim_from(hook.global_position, target)
		var point := aim.get_target()
		if point != null and point.get_aim() == HookPoint.Aim.LOCKED:
			aimed = point
		blocked = not aim.predict(hook.global_position, target).is_empty()
		hook.create_hook(hook.global_position, target)
		hook._current_anchor.hit_hookable.connect(func(_at: Vector2, collider: Node) -> void: caught = collider)
		done = true
		set_physics_process(false)


func test_the_lit_point_is_the_point_the_shot_catches() -> void:
	var cases := 0
	var locked := 0
	var out_of_reach := 0
	var blocked := 0
	var deaths := [0]
	for path in LEVELS:
		await use_level(path)
		level.respawn_height = 1.0e9
		player().get_node("HazardDetector").set_deferred("monitoring", false)
		player().player_death.connect(func() -> void: deaths[0] += 1)
		hook.get_node("Aim").set_physics_process(false)
		for node in level.find_children("*", "Node2D", true, false):
			if node is RailHook:
				node.active = false
		var holder := Holder.new()
		holder.player = player()
		level.add_child(holder)
		var hand_offset: Vector2 = hook.global_position - player().global_position
		var point_paths: Array[NodePath] = []
		for node in level.find_children("*", "Area2D", true, false):
			if node is HookPoint:
				point_paths.append(level.get_path_to(node))
		for point_path in point_paths:
			for distance in DISTANCES:
				for sideways in SIDEWAYS:
					var point := level.get_node_or_null(point_path) as HookPoint
					if point == null:
						continue
					point.is_one_time_use = false
					var center: Vector2 = point.get_node("CollisionShape2D").global_position
					var away: Vector2 = point.global_transform.basis_xform(Vector2.DOWN).normalized()
					var along := away.orthogonal()
					var half: float = point.x_scale * 7.0
					var hand: Vector2 = center + away * distance + along * sideways
					if _is_solid(hand) or _is_solid(hand - hand_offset):
						continue
					var target := center + along * clampf(sideways * 0.3, -half * 0.8, half * 0.8)
					var deaths_before: int = deaths[0]
					var shot: AimShooter = await _aim_and_shoot(holder, hand - hand_offset, target)
					if deaths[0] == deaths_before:
						cases += 1
						if shot.aimed != null:
							locked += 1
						elif shot.blocked:
							blocked += 1
						else:
							out_of_reach += 1
						var caught_name := str(shot.caught.name) if is_instance_valid(shot.caught) else "nothing"
						var aimed_name := str(shot.aimed.name) if is_instance_valid(shot.aimed) else "nothing"
						check(shot.caught == shot.aimed, "%s: from %s at %s the aim lit %s but the shot caught %s"
								% [path.get_file(), hand.round(), target.round(), aimed_name, caught_name])
					shot.free()
		holder.queue_free()
	metric("aim_cases", cases)
	metric("aim_locked", locked)
	metric("aim_blocked", blocked)
	metric("aim_out_of_reach", out_of_reach)
	metric("cases_cut_by_a_death", deaths[0])
	check(locked >= 40 and blocked >= 10 and out_of_reach >= 20,
			"too few cases of a kind: %d locked, %d blocked, %d out of reach" % [locked, blocked, out_of_reach])


func test_nothing_is_lit_past_the_reach_or_behind_a_wall() -> void:
	await build_arena()
	fill(-20, 12, 20, 14)
	fill(30, -20, 31, 11)
	await physics_frames(3)
	var aim: HookAim = hook.get_node("Aim")
	aim.set_physics_process(false)
	var reach := aim.get_reach()
	var point := add_hook_point(ARENA_ORIGIN + Vector2(-16, -400), 0.0)
	var behind := add_hook_point(ARENA_ORIGIN + Vector2(560, -100), PI * 0.5)
	await physics_frames(3)
	var bite: Vector2 = point.get_node("CollisionShape2D").global_position + Vector2(0, 2.5)
	for gap in [reach - 4.0, reach + 4.0, reach + 60.0]:
		aim.aim_from(bite + Vector2(0, gap), bite)
		var lit := aim.get_target() == point and point.get_aim() == HookPoint.Aim.LOCKED
		check(lit == (gap < reach), "%.1f px below the bite face (reach %.1f): lit is %s" % [gap, reach, lit])
		if gap >= reach:
			check(point.get_aim() == HookPoint.Aim.UNREACHABLE, "a point out of reach is not marked as such")
	var wall_side: Vector2 = behind.get_node("CollisionShape2D").global_position
	aim.aim_from(ARENA_ORIGIN + Vector2(300, -100), wall_side)
	check(behind.get_aim() == HookPoint.Aim.UNREACHABLE, "a point behind a wall is not marked as out of reach")
	aim.aim_from(ARENA_ORIGIN + Vector2(300, -100), ARENA_ORIGIN + Vector2(300, -600))
	check(behind.get_aim() == HookPoint.Aim.NONE and point.get_aim() == HookPoint.Aim.NONE,
			"aiming at nothing leaves a point lit")


func test_fragile_points_look_fragile_before_use_and_after_a_respawn() -> void:
	for path in LEVELS:
		await use_level(path)
		var before := _check_points_look(path.get_file())
		var old_point: Node = null
		for node in level.find_children("*", "Area2D", true, false):
			if node is HookPoint:
				old_point = node
				break
		player().die()
		await physics_frames(60)
		check(not is_instance_valid(old_point), "%s: the hook points were not rebuilt after a death" % path.get_file())
		var after := _check_points_look(path.get_file() + " after a respawn")
		check(after == before, "%s: %s fragile and sturdy points before a death, %s after" % [path.get_file(), before, after])
		metric(path.get_file().get_basename() + "_fragile_and_sturdy", str(before))
		check(before.x >= 1 and before.y >= 8, "%s: expected fragile and sturdy points" % path.get_file())


func test_long_points_tile_and_span_their_collision() -> void:
	await build_arena()
	for x_scale in [1, 2, 3, 5, 9]:
		for rotation in [0.0, PI * 0.5, -PI * 0.5, PI]:
			var point: HookPoint = HOOK_POINT_SCENE.instantiate()
			point.x_scale = x_scale
			point.rotation = rotation
			level.add_child(point)
			point.global_position = ARENA_ORIGIN + Vector2(100, 100)
			var label := "x_scale %d at %.0f degrees" % [x_scale, rad_to_deg(rotation)]
			var art: Node2D = point.get_node("Art")
			var rail: Sprite2D = art.get_node("Rail")
			check(rail.region_enabled and rail.texture_repeat == CanvasItem.TEXTURE_REPEAT_ENABLED, label + ": the rail does not tile")
			check_near(rail.region_rect.size.x, 14.0 * x_scale, 0.001, label + ": rail width")
			check_near(art.global_transform.x.length(), 1.0, 0.001, label + ": the art is stretched")
			var shape: CollisionShape2D = point.get_node("CollisionShape2D")
			var size: Vector2 = shape.shape.size
			var collision := _bounds(shape.global_transform, Rect2(-size * 0.5, size))
			var drawn := _bounds(art.global_transform, Rect2(0, 0, point.art_width(), 5))
			check(collision.position.distance_to(drawn.position) < 0.01 and collision.end.distance_to(drawn.end) < 0.01,
					"%s: art %s, collision %s" % [label, drawn, collision])
			point.free()


func test_release_miss_and_break_leave_nothing_behind() -> void:
	await build_arena()
	fill(-20, 12, 20, 14)
	await physics_frames(3)
	var feet := ARENA_ORIGIN + Vector2(0, 189)
	var hand := feet + Vector2(0, -13)
	var line: HookLine = hook.get_node("HookLine")
	await reset_player(feet, 20)
	var orphans_before := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)

	var point := add_hook_point(hand + Vector2(-16, -150), 0.0, 1.0)
	await physics_frames(3)
	shoot_at(hand + Vector2(0, -148))
	for tick in 30:
		await get_tree().physics_frame
		if hook.is_hooked():
			break
	check(hook.is_hooked(), "the shot did not catch the fragile point")
	await physics_frames(10)
	release("grapple")
	await physics_frames(2)
	check(line.is_drawing(), "the rope vanished on release instead of reeling in")
	check(_count_break_effects() == 1, "breaking the point left no debris")
	await physics_frames(120)
	check(not is_instance_valid(point), "the fragile point is still there")
	_check_clean(line, "after a release that broke the point")

	await reset_player(feet, 10)
	shoot_at(hand + Vector2(400, -300))
	await physics_frames(50)
	release("grapple")
	await physics_frames(120)
	_check_clean(line, "after a miss")

	await reset_player(feet, 10)
	fill(-2, -2, 2, -1)
	await physics_frames(2)
	shoot_at(hand + Vector2(0, -150))
	await physics_frames(20)
	release("grapple")
	await physics_frames(120)
	_check_clean(line, "after a shot into a wall")
	var orphans_after := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	check(orphans_after <= orphans_before, "orphan nodes grew from %d to %d" % [orphans_before, orphans_after])


func test_aim_and_rope_cost_little() -> void:
	await use_level(LEVELS[0])
	var aim: HookAim = hook.get_node("Aim")
	aim.set_physics_process(false)
	var line: HookLine = hook.get_node("HookLine")
	var target := hook.global_position + Vector2(300, -400)

	var started := Time.get_ticks_usec()
	for i in COST_RUNS:
		aim.aim_from(hook.global_position, target)
	var aim_usec := float(Time.get_ticks_usec() - started) / COST_RUNS

	var anchor: Node2D = ANCHOR_SCENE.instantiate()
	get_tree().root.add_child(anchor)
	anchor.global_position = hook.global_position + Vector2(280, -400)
	line.shot(anchor, Vector2(280, -400).normalized())
	started = Time.get_ticks_usec()
	for i in COST_RUNS:
		line._time = 0.0
		line._process(1.0 / 120.0)
	var rope_usec := float(Time.get_ticks_usec() - started) / COST_RUNS
	var rope_points: int = line.get_node("Rope").points.size()
	line.clear()
	anchor.free()

	var point: HookPoint = null
	for node in level.find_children("*", "Area2D", true, false):
		if node is HookPoint:
			point = node
			break
	point.set_aim(HookPoint.Aim.LOCKED, point.global_position)
	started = Time.get_ticks_usec()
	for i in COST_RUNS:
		point._aim_time = 0.0
		point._process(1.0 / 120.0)
	var point_usec := float(Time.get_ticks_usec() - started) / COST_RUNS
	point.set_aim(HookPoint.Aim.NONE)

	var total := aim_usec + rope_usec + point_usec
	metric("aim_usec", snappedf(aim_usec, 0.1))
	metric("rope_usec", snappedf(rope_usec, 0.1))
	metric("rope_points", rope_points)
	metric("lit_point_usec", snappedf(point_usec, 0.1))
	metric("frame_usec", snappedf(total, 0.1))
	check(total < COST_LIMIT_USEC, "aim, rope and lit point take %.1f us a frame" % total)


func _aim_and_shoot(holder: Holder, feet: Vector2, target: Vector2) -> AimShooter:
	hook.cleanup_current_hook()
	holder.feet = feet
	player().teleport(feet)
	player().velocity = Vector2.ZERO
	await physics_frames(2)
	hook.fsm.current_state._is_button_held = true
	press("grapple")
	var shot := AimShooter.new()
	shot.target = target
	hook.add_child(shot)
	for tick in 60:
		await get_tree().physics_frame
		if not shot.done:
			continue
		var anchor: Node = hook._current_anchor
		if shot.caught != null or not is_instance_valid(anchor) or anchor._is_fading:
			break
	release("grapple")
	hook.cleanup_current_hook()
	hook.remove_child(shot)
	await physics_frames(1)
	return shot


func _is_solid(at: Vector2) -> bool:
	var query := PhysicsPointQueryParameters2D.new()
	query.position = at
	query.collision_mask = 1
	return not get_viewport().world_2d.direct_space_state.intersect_point(query, 1).is_empty()


func _bounds(transform: Transform2D, rect: Rect2) -> Rect2:
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	var bounds := Rect2(transform * rect.position, Vector2.ZERO)
	for corner: Vector2 in corners:
		bounds = bounds.expand(transform * corner)
	return bounds


func _count_break_effects() -> int:
	var count := 0
	for node in get_tree().current_scene.find_children("*", "Node2D", true, false):
		if node.get_script() == BREAK_EFFECT:
			count += 1
	return count


func _check_clean(line: HookLine, when: String) -> void:
	check(not line.is_drawing() and not line.is_processing(), "the hook line is still drawing " + when)
	check(not line.get_node("Rope").visible, "the rope is still shown " + when)
	check(_count_break_effects() == 0, "debris is still in the level " + when)
	check(get_tree().get_nodes_in_group("grapple_anchor").is_empty(), "an anchor is left in the tree " + when)


func _check_points_look(label: String) -> Vector2i:
	var counts := Vector2i.ZERO
	for node in level.find_children("*", "Area2D", true, false):
		if not node is HookPoint or node.is_queued_for_deletion():
			continue
		var point: HookPoint = node
		var rail: Sprite2D = point.get_node("Art/Rail")
		var glow: ShaderMaterial = rail.material
		var looks_fragile: bool = rail.texture == FRAGILE_RAIL and glow.get_shader_parameter("fragile") == 1.0
		check(looks_fragile == point.is_fragile(), "%s %s: fragile %s but looks fragile %s"
				% [label, point.name, point.is_fragile(), looks_fragile])
		check(rail.region_rect.size.x == 14.0 * point.x_scale and point.art_width() == 14 * point.x_scale,
				"%s %s: art %d px wide for x_scale %d" % [label, point.name, point.art_width(), point.x_scale])
		if point.is_fragile():
			counts.x += 1
		else:
			counts.y += 1
	return counts
