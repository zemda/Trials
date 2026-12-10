extends TrialsTest
## The grapple pipeline in a real level: hold the grapple button, the anchor
## flies, hooks a HookPoint and the player is pulled toward it. Guards the wiring
## around the rope wrapping code.

const LEVEL := "res://levels/level03/Level03.tscn"


func test_player_hooks_a_point_and_is_pulled() -> void:
	var level := await load_level(LEVEL)
	var tile_map: TileMapLayer = level.get_node("Pathfinder").tile_map

	var hook_point: HookPoint = null
	var target := Vector2.ZERO
	var start := Vector2.ZERO
	for node in level.find_children("*", "Area2D", true, false):
		if not node is HookPoint:
			continue
		# A hook point is a thin strip on a tile face; its local +y points away from
		# the face. Stand off along that direction, slightly to the side.
		var shape: CollisionShape2D = node.get_node("CollisionShape2D")
		var away: Vector2 = node.global_transform.basis_xform(Vector2.DOWN).normalized()
		var candidate: Vector2 = shape.global_position + away * 90.0 + away.orthogonal() * 24.0
		if _is_free(tile_map, candidate) and _line_is_free(candidate, shape.global_position + away * 3.0):
			hook_point = node
			target = shape.global_position
			start = candidate
			break
	if not check(hook_point != null, "no hook point with free space below it in " + LEVEL):
		return

	var hook := player().get_node("GrapplingHook")
	player().global_position = start
	player().velocity = Vector2.ZERO
	await physics_frames(2)

	# A headless run has no mouse to aim with: holding the button fires at wherever
	# the pointer is reported, so that shot is replaced by one aimed at the point.
	# The button stays held, which is what keeps the hook attached afterwards.
	press("grapple")
	await physics_frames(2)
	hook.cleanup_current_hook()
	hook.create_hook(hook.global_position, target)

	var hooked_after := -1
	for frame in 60:
		await get_tree().physics_frame
		if hook.is_hooked():
			hooked_after = frame
			break
	if not check(hooked_after >= 0, "the anchor did not hook the point within a second"):
		return

	# The pull is a soft acceleration (see apply_grapple_physics): a player who was
	# falling when the hook landed keeps sinking for a moment before being drawn in.
	var distance_when_hooked := player().global_position.distance_to(target)
	await physics_frames(90)
	check(player().fsm.current_state.state_name == &"GRAPPLING", "player is not in the GRAPPLING state while hooked")
	check(hook.get_rope_points().size() >= 2, "no rope is drawn while hooked")
	var distance_after := player().global_position.distance_to(target)
	check(distance_after < distance_when_hooked - 20.0,
			"player was not pulled toward the hook point (%.0f px -> %.0f px)" % [distance_when_hooked, distance_after])
	metric("frames_until_hooked", hooked_after)
	metric("pulled_px_in_90_frames", snappedf(distance_when_hooked - distance_after, 0.1))

	release("grapple")
	await physics_frames(3)
	check(not hook.is_hooked(), "releasing the button did not release the hook")
	check(hook.get_bend_count() == 0 and hook.get_rope_points().is_empty(), "rope data left behind after release")


func _is_free(tile_map: TileMapLayer, world_position: Vector2) -> bool:
	for offset in [Vector2.ZERO, Vector2(0, -16), Vector2(0, -32), Vector2(-8, 0), Vector2(8, 0)]:
		var cell := tile_map.local_to_map(tile_map.to_local(world_position + offset))
		if tile_map.get_cell_source_id(cell) != -1:
			return false
	return true


func _line_is_free(from: Vector2, to: Vector2) -> bool:
	var query := PhysicsRayQueryParameters2D.create(from, to, 1)
	return get_viewport().world_2d.direct_space_state.intersect_ray(query).is_empty()
