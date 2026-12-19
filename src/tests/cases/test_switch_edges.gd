extends TrapTest

const PLATE := preload("res://nodes/environment/world/switch/SwitchPlate.tscn")
const TARGET := preload("res://nodes/environment/world/switch/SwitchTarget.tscn")
const GATE := preload("res://nodes/environment/world/switch/SwitchGate.tscn")


func _arena() -> void:
	await arena_begin()
	box(Rect2(-300.0, 0.0, 900.0, 32.0))
	SwitchLink.bump()


func _plate(x: float, props := {}) -> SwitchPlate:
	return add_trap(PLATE, Vector2(x, 0.0), props) as SwitchPlate


func _gate(x: float, props := {}) -> SwitchBarrier:
	return add_trap(GATE, Vector2(x, -48.0), props) as SwitchBarrier


func _body(kind, at: Vector2, layer := 8) -> CollisionObject2D:
	var body: CollisionObject2D = kind.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(12.0, 12.0)
	shape.shape = rect
	body.add_child(shape)
	body.collision_layer = layer
	body.collision_mask = 0
	level.add_child(body)
	body.global_position = ORIGIN + at + Vector2(0.0, -6.0)
	return body


func test_a_plate_lets_go_when_its_presser_is_freed_and_ignores_it_recreated_elsewhere() -> void:
	await _arena()
	var plate := _plate(100.0, {channel = "m"})
	var gate := _gate(300.0, {channel = "m"})
	var presser := _body(CharacterBody2D, Vector2(100.0, 0.0))
	await step(30)
	check(plate.is_on() and gate.is_open(), "the body holds the gate open")
	presser.queue_free()
	await step(2)
	check(not plate.is_on(), "freed, it lets go at once")
	await step(30)
	check(not gate.is_open() and not gate.is_moving(), "and the gate shuts")
	var again := _body(CharacterBody2D, Vector2(0.0, 0.0))
	await step(10)
	check(not plate.is_on(), "a new body somewhere else does not press it")
	again.global_position = ORIGIN + Vector2(100.0, -6.0)
	await step(2)
	check(plate.is_on(), "until it walks onto it")
	again.queue_free()
	await arena_end()


func test_a_timed_target_hit_again_restarts_its_countdown_without_a_flicker() -> void:
	await _arena()
	var target: SwitchTarget = add_trap(TARGET, Vector2(0.0, -60.0), {channel = "t", mode = 2, duration = 1.0})
	var gate := _gate(200.0, {channel = "t", step_ticks = 2})
	var flips := [0]
	target.changed.connect(func(_on: bool) -> void: flips[0] += 1)
	await step(2)
	target.hit(&"hook")
	await step(40)
	check(target.hit(&"hook"), "a second hit is taken")
	var open_ticks := 0
	var off_at := -1
	for i in 90:
		await step(1)
		if gate.is_open():
			open_ticks += 1
		if off_at < 0 and not target.is_on():
			off_at = i
	check(flips[0] == 2, "one on and one off, no blink at the second hit (%d changes)" % flips[0])
	check(absi(off_at - 60) <= 2, "it runs a whole second from the second hit, off at %d" % off_at)
	check(open_ticks >= 59, "the gate stays open through the refresh (%d ticks)" % open_ticks)
	await arena_end()


func test_two_gates_on_one_channel_need_every_plate_with_all() -> void:
	await _arena()
	var left := _plate(0.0, {channel = "x"})
	var right := _plate(100.0, {channel = "x"})
	var first := _gate(300.0, {channel = "x", logic = 1, step_ticks = 2})
	var second := _gate(340.0, {channel = "x", logic = 1, step_ticks = 2})
	var any := _gate(380.0, {channel = "x", step_ticks = 2})
	var one := _body(CharacterBody2D, Vector2(0.0, 0.0))
	await step(20)
	check(left.is_on() and not right.is_on(), "one plate held")
	check(not first.is_open() and not second.is_open(), "both ALL gates stay shut")
	check(any.is_open(), "the ANY gate on the same channel opens")
	var two := _body(CharacterBody2D, Vector2(100.0, 0.0))
	await step(20)
	check(first.is_open() and second.is_open(), "both plates open both ALL gates")
	two.queue_free()
	await step(20)
	check(not first.is_open() and not second.is_open() and any.is_open(), "one plate let go shuts both ALL gates again")
	check(SwitchLink.index(first, -1, "x") == SwitchLink.index(left, -1, "x"), "one look for the whole channel")
	one.queue_free()
	await arena_end()


func test_any_body_on_the_enemy_layer_presses_a_plate_whatever_its_class() -> void:
	await _arena()
	var plates: Array[SwitchPlate] = []
	for i in 5:
		plates.append(_plate(i * 60.0, {channel = "e%d" % i}))
	plates[3].by_enemies = false
	plates[4].extra_mask = 64
	var bodies: Array[Node] = [
		_body(CharacterBody2D, Vector2(0.0, 0.0)),
		_body(StaticBody2D, Vector2(60.0, 0.0)),
		_body(Area2D, Vector2(120.0, 0.0)),
		_body(CharacterBody2D, Vector2(180.0, 0.0)),
		_body(AnimatableBody2D, Vector2(240.0, 0.0), 64),
	]
	await step(3)
	check(plates[0].is_on(), "a plain CharacterBody2D on the Enemies layer, like the Ram, presses it")
	check(plates[1].is_on(), "any physics body on that layer does")
	check(not plates[2].is_on(), "an Area2D does not, so a walker must be a body")
	check(not plates[3].is_on(), "by_enemies off ignores the layer")
	check(plates[4].is_on(), "extra_mask adds another layer, here the plank")
	for body in bodies:
		body.queue_free()
	await arena_end()


func test_a_symbol_set_on_one_end_is_used_by_the_whole_channel() -> void:
	await _arena()
	var plate := _plate(0.0, {channel = "s", symbol = 2})
	var gate := _gate(200.0, {channel = "s"})
	var other := _plate(100.0, {channel = "o"})
	var other_gate := _gate(240.0, {channel = "o"})
	await step(2)
	check(SwitchLink.index(gate, gate.symbol, gate.channel) == 2, "the gate takes the plate's symbol")
	check(gate.glyph_texture() == plate.glyph_texture(), "same glyph at both ends")
	check(SwitchLink.index(other, -1, "o") != 2 and SwitchLink.index(other_gate, -1, "o") == SwitchLink.index(other, -1, "o"), "an unset channel avoids the taken look")
	await arena_end()


func test_a_gate_that_opens_keeps_its_collider_size() -> void:
	await _arena()
	var plate := _plate(100.0, {channel = "c"})
	var gate := _gate(300.0, {channel = "c"})
	var presser := _body(CharacterBody2D, Vector2(100.0, 0.0))
	await step(30)
	var shape: CollisionShape2D = gate.get_children().filter(func(child: Node) -> bool: return child is CollisionShape2D)[0]
	check(plate.is_on() and gate.is_open(), "set up: the gate is open")
	check(shape.shape.size.x > 1.0 and shape.shape.size.y > 1.0, "an open gate turns its collider into a %s stub" % shape.shape.size)
	presser.queue_free()
	await arena_end()


func test_plates_and_gates_wait_while_the_player_is_dead() -> void:
	await _arena()
	var plate := _plate(100.0, {channel = "d"})
	var gate := _gate(300.0, {channel = "d", step_ticks = 2})
	await step(3)
	player().is_dead = true
	var weight := _body(StaticBody2D, Vector2(100.0, 0.0))
	await step(15)
	check(not plate.is_on() and not gate.is_open(), "a plate pressed by an enemy opened a gate while the player was dead")
	player().is_dead = false
	await step(15)
	check(plate.is_on() and gate.is_open(), "the plate and the gate did not carry on after the respawn")
	weight.queue_free()
	await arena_end()


func test_looks_are_numbered_per_world() -> void:
	await _arena()
	var other := SubViewport.new()
	other.world_2d = World2D.new()
	add_child(other)
	var elsewhere: SwitchPlate = PLATE.instantiate()
	elsewhere.channel = "w0"
	elsewhere.position = Vector2(-5000.0, 0.0)
	other.add_child(elsewhere)
	var elsewhere_target: SwitchTarget = TARGET.instantiate()
	elsewhere_target.channel = "wt"
	other.add_child(elsewhere_target)
	var here := _plate(-100.0, {channel = "w1"})
	var here_target: SwitchTarget = add_trap(TARGET, Vector2(140.0, -40.0), {channel = "wt"})
	await step(2)
	check(SwitchLink.index(here, -1, "w1") == 0, "a switch in another world took the first look")
	var scoped := SwitchTarget.see_through_bodies(get_tree(), here_target.get_world_2d())
	check(scoped.has(here_target.get_rid()) and not scoped.has(elsewhere_target.get_rid()), "see_through_bodies mixed worlds")
	other.queue_free()
	await arena_end()
