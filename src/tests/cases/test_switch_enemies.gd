extends HoundTest

const PLATE := preload("res://nodes/environment/world/switch/SwitchPlate.tscn")
const TARGET := preload("res://nodes/environment/world/switch/SwitchTarget.tscn")
const WISP_SCENE := preload("res://nodes/enemy/wisp/Wisp.tscn")
const ASSASSIN := "res://nodes/enemy/assassin/Assassin.tscn"
const SPITTER := "res://nodes/enemy/spitter/Spitter.tscn"
const LEVEL := "res://levels/level01/Level01.tscn"
const SKY := Vector2(0.0, -6000.0)
const CHEST := Vector2(0.0, -14.0)

const RUN := [
	"##########################",
	"#........................#",
	"#........................#",
	"#.S....................P.#",
	"##########################",
]

var _yard: Node
var _extras: Array[Node] = []
var _chest := Vector2.ZERO
var _fired := 0


func _end() -> void:
	await release_inputs()
	for node in _extras:
		if is_instance_valid(node):
			node.queue_free()
	_extras.clear()
	await physics_frames(2)


func _add(node: Node, at: Vector2) -> Node:
	_yard.add_child(node)
	node.global_position = at
	_extras.append(node)
	return node


func _yard_begin() -> void:
	_yard = await load_level(LEVEL)
	for enemy in get_tree().get_nodes_in_group("Enemies"):
		enemy.queue_free()
	SwitchLink.bump()
	_chest = SKY + Vector2(100.0, 0.0)
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(2000.0, 32.0)
	shape.shape = rectangle
	body.add_child(shape)
	_add(body, SKY + Vector2(0.0, 16.0))
	await physics_frames(2)


func _hold(frames: int) -> void:
	for i in frames:
		player().global_position = _chest - CHEST
		player().velocity = Vector2.ZERO
		await get_tree().physics_frame


func _target(at: Vector2, props := {}) -> SwitchTarget:
	var target: SwitchTarget = TARGET.instantiate()
	target.set("channel", &"k")
	target.set("mode", 1)
	for key in props:
		target.set(key, props[key])
	return _add(target, at) as SwitchTarget


func _plate_at(made: NavArena, cell: Vector2i, props := {}) -> SwitchPlate:
	var plate: SwitchPlate = PLATE.instantiate()
	plate.set("channel", &"k")
	for key in props:
		plate.set(key, props[key])
	made.add_child(plate)
	plate.global_position = made.center(cell) + Vector2(0.0, 8.0)
	return plate


func _run_over_plate(props: Dictionary) -> Dictionary:
	await host_level()
	SwitchLink.bump()
	var made := arena(RUN)
	var plate := _plate_at(made, made.cell("S") + Vector2i(10, 0), props)
	await physics_frames(3)
	made.manager.update_pathfinder()
	await place_player(made, made.cell("P"))
	var hound := spawn(made, made.cell("S"), {"lunge_range": 0.0})
	hound.wake()
	var seen := {"on_while_over": false, "on_before": false, "on_after_past": false, "end_on": false}
	var plate_x := plate.global_position.x
	for tick in ticks_for(8.0):
		await get_tree().physics_frame
		var over := absf(hound.global_position.x - plate_x) < 6.0
		if hound.global_position.x < plate_x - 24.0 and plate.is_on():
			seen.on_before = true
		if over and plate.is_on():
			seen.on_while_over = true
		if hound.global_position.x > plate_x + 24.0 and plate.is_on():
			seen.on_after_past = true
	seen.end_on = plate.is_on()
	seen.hound_x = hound.global_position.x
	seen.plate_x = plate_x
	await finish(made)
	return seen


func test_a_hound_chasing_the_player_holds_a_plate_only_while_on_it() -> void:
	var seen := await _run_over_plate({})
	check(seen.hound_x > seen.plate_x + 24.0, "the hound ran past the plate %s" % str(seen))
	check(seen.on_while_over, "the plate was pressed while the hound stood on it")
	check(not seen.on_before, "not pressed before the hound arrives")
	check(not seen.on_after_past, "released once the hound left")


func test_a_latched_plate_keeps_what_the_hound_started() -> void:
	var seen := await _run_over_plate({"latch": true})
	check(seen.on_while_over and seen.end_on, "latched by the hound")


func test_a_plate_that_ignores_enemies_is_not_pressed_by_the_hound() -> void:
	var seen := await _run_over_plate({"by_enemies": false})
	check(seen.hound_x > seen.plate_x + 24.0, "the hound ran past the plate")
	check(not seen.on_while_over, "an enemy immune plate stays off")


func _wisp() -> Wisp:
	var wisp: Wisp = WISP_SCENE.instantiate()
	_add(wisp, SKY + Vector2(0.0, -30.0))
	wisp.sight_range = 600.0
	await _hold(2)
	return wisp


func _dash_through(wisp: Wisp) -> void:
	for i in 120:
		if wisp.fsm.current_state.state_name == &"AIM":
			break
		await _hold(1)
	for i in 120:
		if wisp.aim_locked:
			break
		await _hold(1)
	_chest = SKY + Vector2(0.0, 150.0)
	for i in 180:
		await _hold(1)
		if wisp.fsm.current_state.state_name == &"RECOVER":
			break
	await _hold(3)


func test_a_wisp_dash_trips_a_target_on_its_line() -> void:
	await _yard_begin()
	var target := _target(SKY + Vector2(60.0, -33.0))
	var wisp := await _wisp()
	await _dash_through(wisp)
	check(target.is_on(), "the dash struck the target %s %s %s" % [wisp.global_position, wisp.aim_direction, target.global_position])
	await _end()


func test_a_wisp_dash_does_not_trip_a_target_that_ignores_dashes() -> void:
	await _yard_begin()
	var target := _target(SKY + Vector2(60.0, -33.0), {"by_dash": false})
	var wisp := await _wisp()
	await _dash_through(wisp)
	check(wisp.global_position.x < 60.0, "the dash did happen and stopped at the target")
	check(not target.is_on(), "a dash immune target stays off")
	await _end()


func _blast(offsets: Array, props: Array) -> Array:
	await _yard_begin()
	var assassin: Assasin = load(ASSASSIN).instantiate()
	assassin._gravity_enabled = false
	_add(assassin, SKY + Vector2(0.0, -200.0))
	assassin.init_references(null, player(), null)
	assassin.fsm.process_mode = Node.PROCESS_MODE_DISABLED
	var targets: Array = []
	for i in offsets.size():
		targets.append(_target(assassin.global_position + offsets[i], props[i]))
	await physics_frames(5)
	assassin.fuse_time = 0.0
	assassin.fsm.process_mode = Node.PROCESS_MODE_INHERIT
	assassin.fsm.change_state_to(assassin.fsm.states.EXPLODE)
	await physics_frames(4)
	return [assassin, targets]


func test_a_blast_trips_targets_inside_the_radius_only() -> void:
	var sample: Assasin = load(ASSASSIN).instantiate()
	var radius := sample.blast_radius
	sample.free()
	var result := await _blast([Vector2(radius * 0.5, 0.0), Vector2(-radius * 0.5, 0.0), Vector2(radius + 40.0, 0.0), Vector2(0.0, -radius * 0.5)], [{}, {"by_blast": false}, {}, {}])
	var targets: Array = result[1]
	check(targets[0].is_on(), "a target inside the radius trips")
	check(not targets[1].is_on(), "a blast immune target inside the radius stays off")
	check(not targets[2].is_on(), "a target outside the radius stays off")
	check(targets[3].is_on(), "the blast reaches above as well")
	await _end()


func _on_child(child: Node) -> void:
	if child.has_method("get_flight_time"):
		_fired += 1


func _spitter() -> Enemy:
	_fired = 0
	_yard.child_entered_tree.connect(_on_child)
	var spitter: Enemy = load(SPITTER).instantiate()
	spitter._gravity_enabled = false
	_add(spitter, SKY + Vector2(150.0, -14.0))
	spitter.init_references(null, player(), null)
	spitter.fsm.process_mode = Node.PROCESS_MODE_DISABLED
	spitter.shoot_windup = 0.0
	_chest = SKY
	await _hold(25)
	return spitter


func _shoot_and_dodge(spitter: Enemy) -> void:
	for i in 60:
		spitter.velocity = Vector2.ZERO
		spitter.handle_shooting()
		await _hold(1)
		if _fired > 0:
			break
	_chest = SKY + Vector2(0.0, -120.0)
	await _hold(90)


func test_a_spitter_shot_that_misses_the_player_trips_a_target_behind_them() -> void:
	await _yard_begin()
	var target := _target(SKY + Vector2(-45.0, -2.0))
	var spitter := await _spitter()
	check(spitter.can_shoot_at_player(), "staging: the spitter sees the player")
	await _shoot_and_dodge(spitter)
	check(_fired >= 1, "the spitter fired")
	check(target.is_on(), "the shot that missed the player struck the target")
	_yard.child_entered_tree.disconnect(_on_child)
	await _end()


func test_a_spitter_shot_is_absorbed_by_a_target_that_ignores_projectiles() -> void:
	await _yard_begin()
	var target := _target(SKY + Vector2(-45.0, -2.0), {"by_projectile": false})
	var spitter := await _spitter()
	await _shoot_and_dodge(spitter)
	check(_fired >= 1, "the spitter fired")
	check(not target.is_on(), "a projectile immune target stays off")
	_yard.child_entered_tree.disconnect(_on_child)
	await _end()
