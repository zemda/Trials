extends TrialsTest

const LEVELS := [
	"res://levels/level01/Level01.tscn",
	"res://levels/level02/Level02.tscn",
	"res://levels/level03/Level03.tscn",
	"res://levels/level04/Level04.tscn",
]
const WORLD_MASK := 1
var _step := 8.0
const SETTLE_FRAMES := 4
const TRIAL_FRAMES := 40
const FLIGHT_FRAMES := 240
const FAR_MISS := 30.0

var _level: Node
var _fired := 0
var _flying: Node


func _on_level_child(child: Node) -> void:
	if child.has_method("get_flight_time"):
		_fired += 1
		_flying = child


func _shooters() -> Array[Enemy]:
	var found: Array[Enemy] = []
	for node in get_tree().get_nodes_in_group("Enemies"):
		if node is Enemy and node._projectile_scene != null:
			found.append(node)
	return found


func _floor_points(shooter: Enemy) -> Array[Vector2]:
	var space := shooter.get_world_2d().direct_space_state
	var points: Array[Vector2] = []
	var x := -192.0
	while x <= 192.0:
		var from := Vector2(shooter.global_position.x + x, shooter.global_position.y - 120.0)
		var guard := 0
		while guard < 6:
			guard += 1
			var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 360), WORLD_MASK)
			var hit := space.intersect_ray(query)
			if hit.is_empty():
				break
			var at: Vector2 = hit.position
			var above := PhysicsRayQueryParameters2D.create(at + Vector2(0, -2), at + Vector2(0, -34), WORLD_MASK)
			var probe := PhysicsShapeQueryParameters2D.new()
			var circle := CircleShape2D.new()
			circle.radius = 28.0
			probe.shape = circle
			probe.collide_with_areas = true
			probe.transform = Transform2D(0.0, at + Vector2(0, -16))
			probe.collision_mask = 0xFFFFFFFF & ~(WORLD_MASK | 2 | 128)
			if space.intersect_ray(above).is_empty() and space.intersect_shape(probe, 1).is_empty() and shooter.global_position.distance_to(at) < 200.0:
				points.append(at)
			from = at + Vector2(0, 8)
		x += _step
	return points


func _stage(path: String) -> void:
	_level = await load_level(path)
	_fired = 0
	_flying = null
	_level.child_entered_tree.connect(_on_level_child)
	for node in get_tree().get_nodes_in_group("Enemies"):
		if node is Enemy and node._projectile_scene == null:
			node.queue_free()
	for shooter in _shooters():
		shooter._gravity_enabled = false
		shooter.init_references(null, player(), null)
		shooter.fsm.process_mode = Node.PROCESS_MODE_DISABLED
		shooter.velocity = Vector2.ZERO
	await physics_frames(4)


func _place(at: Vector2) -> void:
	await release_inputs()
	var p := player()
	p._is_in_knockback = false
	p.velocity = Vector2.ZERO
	p.teleport(at + Vector2(0, -1))
	await physics_frames(SETTLE_FRAMES)


# 0 = no shot, 1 = hit, 2 = world, 3 = timeout
func _trial(shooter: Enemy, mode: String) -> Array:
	var p := player()
	shooter._can_shoot = true
	_fired = 0
	_flying = null
	p._is_in_knockback = false
	var direction := 1.0 if p.global_position.x < shooter.global_position.x else -1.0
	if mode == "run":
		press("move_right" if direction > 0.0 else "move_left")
	var jumped := false
	var frames := 0
	while _fired == 0 and frames < TRIAL_FRAMES:
		if mode == "jump" and not jumped and frames >= 6:
			press("move_up")
			jumped = true
		if not is_instance_valid(shooter):
			return [-1, 0.0]
		shooter.velocity = Vector2.ZERO
		shooter.handle_shooting()
		await get_tree().physics_frame
		frames += 1
	if _fired == 0:
		await release_inputs()
		return [0, 0.0]
	var shot: Node2D = _flying
	var last: Vector2 = shot.global_position
	var age := 0
	while is_instance_valid(shot) and age < FLIGHT_FRAMES:
		last = shot.global_position
		await get_tree().physics_frame
		age += 1
	var outcome := 3
	if not is_instance_valid(shot):
		outcome = 1 if p._is_in_knockback else 2
	await release_inputs()
	return [outcome, last.distance_to(p.global_position + Vector2(0, -16))]


func _measure(path: String, tag: String) -> void:
	await _stage(path)
	var totals := {"stand": [0, 0, 0, 0, 0, 0], "run": [0, 0, 0, 0, 0, 0], "jump": [0, 0, 0, 0, 0, 0]}
	var count := _shooters().size()
	for index in count:
		var points := _floor_points(_shooters()[index])
		var next := 0
		while next < points.size():
			if index >= _shooters().size():
				break
			var shooter := _shooters()[index]
			var point := points[next]
			next += 1
			for mode in ["stand", "run", "jump"]:
				await _place(point)
				if not is_instance_valid(shooter):
					await _stage(path)
					break
				if mode != "stand" and not player().is_on_floor():
					continue
				shooter._winding_up = false
				var result: Array = await _trial(shooter, mode)
				if result[0] < 0:
					await _stage(path)
					break
				totals[mode][4] += 1
				totals[mode][result[0]] += 1
				if result[0] == 2 and result[1] > FAR_MISS:
					totals[mode][5] += 1
				await physics_frames(14)
	for mode in totals:
		var t: Array = totals[mode]
		var fired: int = t[1] + t[2] + t[3]
		metric("shots_%s_%s_trials" % [tag, mode], t[4])
		metric("shots_%s_%s_fired" % [tag, mode], fired)
		metric("shots_%s_%s_hit" % [tag, mode], t[1])
		metric("shots_%s_%s_world" % [tag, mode], t[2])
		metric("shots_%s_%s_world_far" % [tag, mode], t[5])
		metric("shots_%s_%s_timeout" % [tag, mode], t[3])
		metric("shots_%s_%s_hit_rate" % [tag, mode], snappedf(float(t[1]) / maxf(fired, 1.0), 0.001))
	check(count > 0 or tag == "l3", "%s has shooters" % tag)


func test_level1_hit_rates() -> void:
	await _measure(LEVELS[0], "l1")


func test_level2_hit_rates() -> void:
	await _measure(LEVELS[1], "l2")


func test_level3_hit_rates() -> void:
	await _measure(LEVELS[2], "l3")


func test_level4_hit_rates() -> void:
	await _measure(LEVELS[3], "l4")
