extends TrapTest

const PLATE := preload("res://nodes/environment/world/switch/SwitchPlate.tscn")
const TARGET := preload("res://nodes/environment/world/switch/SwitchTarget.tscn")
const GATE := preload("res://nodes/environment/world/switch/SwitchGate.tscn")
const BRIDGE := preload("res://nodes/environment/world/switch/SwitchBridge.tscn")


func _arena() -> void:
	await arena_begin()
	box(Rect2(-300.0, 0.0, 800.0, 32.0))
	SwitchLink.bump()


func _plate(x: float, props := {}) -> SwitchPlate:
	return add_trap(PLATE, Vector2(x, 0.0), props) as SwitchPlate


func _target(at: Vector2, props := {}) -> SwitchTarget:
	return add_trap(TARGET, at, props) as SwitchTarget


func _gate(at: Vector2, props := {}) -> SwitchBarrier:
	return add_trap(GATE, at, props) as SwitchBarrier


func test_a_plate_is_pressed_only_while_the_player_stands_on_it() -> void:
	await _arena()
	var plate := _plate(100.0, {channel = &"a"})
	await step(3)
	check(not plate.is_on(), "idle plate is off")
	hold_at(Vector2(100.0, 15.0))
	await step(2)
	check(plate.is_on(), "the player presses it")
	release_hold()
	await place_player(Vector2(200.0, 15.0))
	await step(2)
	check(not plate.is_on(), "it releases when the player steps off")
	await arena_end()


func test_a_plate_can_ignore_the_player() -> void:
	await _arena()
	var plate := _plate(100.0, {channel = &"a", by_player = false})
	hold_at(Vector2(100.0, 15.0))
	await step(5)
	check(not plate.is_on(), "a player-immune plate stays off")
	await arena_end()


func test_a_latching_plate_stays_on() -> void:
	await _arena()
	var plate := _plate(100.0, {channel = &"a", latch = true})
	hold_at(Vector2(100.0, 15.0))
	await step(2)
	release_hold()
	await place_player(Vector2(200.0, 15.0))
	await step(5)
	check(plate.is_on(), "latched plate keeps its state")
	await arena_end()


func test_a_target_rejects_sources_it_ignores() -> void:
	await _arena()
	var target := _target(Vector2(0.0, -40.0), {channel = &"a", mode = 1, by_projectile = false})
	check(not target.hit(&"projectile"), "projectile ignored")
	check(not target.is_on(), "still off")
	check(target.hit(&"dash"), "dash accepted")
	check(target.is_on(), "latched on")
	await step(30)
	check(target.is_on(), "latch holds")
	await arena_end()


func test_a_toggle_target_flips_and_debounces() -> void:
	await _arena()
	var target := _target(Vector2(0.0, -40.0), {channel = &"a", mode = 0})
	target.hit(&"hook")
	check(target.is_on(), "first hit turns it on")
	target.hit(&"hook")
	check(target.is_on(), "a hit in the debounce window is ignored")
	await step(20)
	target.hit(&"hook")
	check(not target.is_on(), "a later hit turns it off")
	await arena_end()


func test_a_timed_target_winds_back_after_exact_ticks() -> void:
	await _arena()
	var target := _target(Vector2(0.0, -40.0), {channel = &"a", mode = 2, duration = 2.0})
	await step(2)
	target.hit(&"blast")
	var ticks := 0
	while target.is_on() and ticks < 400:
		await step(1)
		ticks += 1
	check(ticks == 120, "stays on for 120 ticks (got %d)" % ticks)
	target.hit(&"blast")
	await step(60)
	target.hit(&"blast")
	await step(100)
	check(target.is_on(), "a second hit restarts the countdown")
	await arena_end()


func test_a_gate_follows_its_plate_with_motion_and_stays_solid() -> void:
	await _arena()
	_plate(100.0, {channel = &"a"})
	var gate := _gate(Vector2(200.0, -48.0), {channel = &"a", tiles = 3, step_ticks = 8})
	await step(3)
	check(not gate.is_open(), "closed at the start")
	check(is_equal_approx(gate.length_px(), 48.0), "full height")
	hold_at(Vector2(100.0, 15.0))
	await step(4)
	check(gate.is_moving(), "opening takes time")
	await step(30)
	check(gate.is_open(), "open after 24 ticks")
	release_hold()
	await place_player(Vector2(150.0, 15.0))
	await step(40)
	check(not gate.is_open() and not gate.is_moving(), "closed again")
	await arena_end()


func test_a_gate_never_closes_on_a_body() -> void:
	await _arena()
	var target := _target(Vector2(0.0, -40.0), {channel = "a", mode = 0})
	var gate := _gate(Vector2(200.0, -48.0), {channel = "a", tiles = 3, step_ticks = 8})
	await step(3)
	target.hit(&"hook")
	await step(40)
	check(gate.is_open(), "the gate opened")
	hold_at(Vector2(208.0, 15.0))
	await step(20)
	target.hit(&"hook")
	await step(60)
	check(gate.length_px() < 24.0 and gate.length_px() > 0.0, "the gate stops above the body (%.1f px)" % gate.length_px())
	check(not player().is_dead, "the player was not crushed")
	release_hold()
	await place_player(Vector2(300.0, 15.0))
	await step(40)
	check(is_equal_approx(gate.length_px(), 48.0), "the gate closes once the body leaves")
	await arena_end()


func test_and_or_links() -> void:
	await _arena()
	var one := _target(Vector2(0.0, -60.0), {channel = &"k", mode = 1})
	var two := _target(Vector2(30.0, -60.0), {channel = &"k", mode = 1})
	var any := _gate(Vector2(200.0, -48.0), {channel = &"k", logic = 0})
	var every := _gate(Vector2(240.0, -48.0), {channel = &"k", logic = 1})
	await step(3)
	one.hit(&"dash")
	await step(40)
	check(any.is_open(), "ANY opens on one source")
	check(not every.is_open(), "ALL waits for the second")
	two.hit(&"dash")
	await step(40)
	check(every.is_open(), "ALL opens with both")
	await arena_end()


func test_a_bridge_extends_when_on() -> void:
	await _arena()
	var target := _target(Vector2(0.0, -60.0), {channel = &"b", mode = 1})
	var bridge := add_trap(BRIDGE, Vector2(100.0, -40.0), {channel = &"b"}) as SwitchBarrier
	await step(3)
	check(bridge.length_px() == 0.0, "retracted")
	target.hit(&"dash")
	await step(70)
	check(is_equal_approx(bridge.length_px(), 64.0), "extended 4 tiles")
	await arena_end()


func test_death_returns_everything_to_the_start_state() -> void:
	await _arena()
	var target := _target(Vector2(0.0, -60.0), {channel = &"a", mode = 2, duration = 10.0})
	var latch := _target(Vector2(30.0, -60.0), {channel = &"b", mode = 1})
	var gate := _gate(Vector2(200.0, -48.0), {channel = &"a", tiles = 3, step_ticks = 8})
	var gate_b := _gate(Vector2(240.0, -48.0), {channel = &"b", tiles = 3, step_ticks = 8})
	await step(3)
	target.hit(&"dash")
	latch.hit(&"dash")
	await step(30)
	check(gate.is_open() and gate_b.is_open(), "both open")
	player().die()
	await wait_for_respawn()
	check(not target.is_on(), "countdown reset")
	check(not latch.is_on(), "latch back to level start")
	check(not gate.is_open() and not gate.is_moving(), "gate fully closed")
	check(not gate_b.is_open() and not gate_b.is_moving(), "second gate fully closed")
	await arena_end()
