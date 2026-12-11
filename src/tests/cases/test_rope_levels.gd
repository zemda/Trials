extends "res://tests/cases/rope_test.gd"
## The ropes in the shipped levels: every rope loads with its level, swings on
## its own without errors, and can be grabbed, pumped and jumped off in place;
## the Chain and Seesaw obstacles, still rigid-body chains, still settle.
##
## Enemies are paused and areas that react to the player (hazards, checkpoints,
## level end, teleports) are switched off, so only the rope is exercised.

const LEVELS := {
	"level01": {"path": "res://levels/level01/Level01.tscn", "ropes": 4},
	"level02": {"path": "res://levels/level02/Level02.tscn", "ropes": 5},
	"level04": {"path": "res://levels/level04/Level04.tscn", "ropes": 16},
}
const CHAIN_SCRIPT := "res://nodes/environment/world/chain/chain.gd"
const SEESAW_SCRIPT := "res://nodes/environment/world/seesaw/seesaw.gd"
## After this long untouched, chain and seesaw bodies should be (nearly) still, px/s.
const SETTLED_SPEED := 2.0


func test_level01_ropes() -> void:
	await _check_level("level01")


func test_level02_ropes() -> void:
	await _check_level("level02")


func test_level04_ropes() -> void:
	await _check_level("level04")


func _check_level(key: String) -> void:
	var level := await load_level(LEVELS[key].path)
	_quiet_level(level)
	var ropes: Array[Rope] = []
	for node in level.find_children("*", "Node2D", true, false):
		if node is Rope:
			ropes.append(node)
	check(ropes.size() == LEVELS[key].ropes, "%s has %d ropes, expected %d" % [key, ropes.size(), LEVELS[key].ropes])

	# Every rope swings on its own for 5 s after a push.
	for each in ropes:
		_push(each, Vector2(4.0, 0.0))
	var worst_link := 0.0
	var broken := false
	for frame in 300:
		await physics_frames(1)
		for each in ropes:
			for point in each.point_positions():
				broken = broken or not point.is_finite()
			worst_link = maxf(worst_link, each.max_link_error())
	metric("free_swing_max_link_error_pct", snappedf(worst_link * 100.0, 0.001))
	check(not broken, "a rope point became infinite or NaN")
	check(worst_link <= 0.05, "a free rope link changed length by %.1f %%" % (worst_link * 100.0))

	_check_chains_and_seesaws(level)

	# Every rope can be grabbed at its lowest point, pumped and jumped off.
	var blocked: Array[String] = []
	var worst_overlap := 0.0
	for each in ropes:
		var result := await _swing_in_place(each)
		worst_overlap = maxf(worst_overlap, result.overlap)
		check(result.grabbed, "%s: the player could not grab %s" % [key, each.name])
		check(not result.held_after, "%s: %s did not let go" % [key, each.name])
		if result.blocked != "":
			blocked.append("%s(%s)" % [each.name, result.blocked])
	metric("ropes_whose_swing_touches_tiles", ", ".join(blocked) if blocked else "none")
	metric("deepest_player_overlap_with_tiles_px", snappedf(worst_overlap, 0.001))
	check(worst_overlap < 0.5, "%s: the player went %.1f px or more into a tile" % [key, worst_overlap])


func _quiet_level(level: Node) -> void:
	for enemy in get_tree().get_nodes_in_group("Enemies"):
		enemy.process_mode = Node.PROCESS_MODE_DISABLED
	for node in level.find_children("*", "Area2D", true, false):
		var area := node as Area2D
		if area.collision_mask & 2:
			area.set_deferred("monitoring", false)
	player().get_node("HazardDetector").set_deferred("monitoring", false)


func _push(target: Rope, velocity_per_frame: Vector2) -> void:
	target._asleep = false
	target._still_frames = 0
	for i in target._previous.size():
		target._previous[i] -= velocity_per_frame * float(i) / target._previous.size()


func _check_chains_and_seesaws(level: Node) -> void:
	var counts := {CHAIN_SCRIPT: 0, SEESAW_SCRIPT: 0}
	var fastest := 0.0
	for node in level.find_children("*", "Node2D", true, false):
		var script: Script = node.get_script()
		if script == null or not counts.has(script.resource_path):
			continue
		counts[script.resource_path] += 1
		check(node.segments.size() > 0, "%s has no segments" % node.name)
		for body in node.find_children("*", "RigidBody2D", true, false):
			fastest = maxf(fastest, (body as RigidBody2D).linear_velocity.length())
	metric("chains", counts[CHAIN_SCRIPT])
	metric("seesaws", counts[SEESAW_SCRIPT])
	metric("fastest_chain_or_seesaw_body_px_s", snappedf(fastest, 0.001))
	check(counts[CHAIN_SCRIPT] > 0, "no Chain in the level")
	check(fastest <= SETTLED_SPEED, "a chain or seesaw body still moves at %.2f px/s" % fastest)


## Grabs the rope at its lowest point, pumps right then left, jumps off and
## falls for a second. Reports whether the swing ran into tiles and how deep the
## player ever got into one.
func _swing_in_place(target: Rope) -> Dictionary:
	var hero := player()
	hero.velocity = Vector2.ZERO
	hero.global_position = target.global_position + Vector2(0.0, target.max_held_length() + Rope.GRIP_HEIGHT)
	await physics_frames(1)
	await press_for_one_frame("attach_rope")
	await physics_frames(1)
	var result := {"grabbed": target.is_held(), "held_after": false, "blocked": "", "overlap": 0.0}
	var sides := {}
	swinger = hero
	rope = target
	for frame in 240:
		if frame < 120:
			_hold_direction(1 if frame < 60 else -1)
		else:
			pump()
		await physics_frames(1)
		result.overlap = maxf(result.overlap, _tile_overlap(hero))
		if target.is_held():
			if hero.is_on_wall():
				sides["wall"] = true
			if hero.is_on_ceiling():
				sides["ceiling"] = true
			if hero.is_on_floor():
				sides["floor"] = true
	stop_pumping()
	await press_for_one_frame("jump_off_rope")
	for frame in 60:
		await physics_frames(1)
		result.overlap = maxf(result.overlap, _tile_overlap(hero))
	result.held_after = target.is_held()
	result.blocked = "+".join(sides.keys())
	swinger = null
	rope = null
	return result


## How far the player's box reaches into solid tiles (layer 1), px; 0 when free.
func _tile_overlap(hero: Player) -> float:
	var body := hero.get_node("CollisionShape2D") as CollisionShape2D
	var box := body.shape as RectangleShape2D
	var query := PhysicsShapeQueryParameters2D.new()
	query.collision_mask = 1
	query.transform = body.global_transform
	# Probe with shrinking boxes; the largest shrink that still hits is the depth.
	for depth in [2.0, 1.0, 0.5]:
		var probe := RectangleShape2D.new()
		probe.size = box.size - Vector2(depth, depth) * 2.0
		query.shape = probe
		if not hero.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
			return depth
	return 0.0
