extends TrapTest

const PLATE := preload("res://nodes/environment/world/switch/SwitchPlate.tscn")
const TARGET := preload("res://nodes/environment/world/switch/SwitchTarget.tscn")
const GATE := preload("res://nodes/environment/world/switch/SwitchGate.tscn")
const ROCK := preload("res://nodes/environment/traps/stalactite/stalactite.tscn")
const TIDE := preload("res://nodes/environment/hazards/tide/Tide.tscn")


class Lamp:
	extends Node2D
	var lit := false

	func set_active(value: bool) -> void:
		lit = value


func _arena() -> void:
	await arena_begin()
	box(Rect2(-300.0, 0.0, 800.0, 32.0))
	SwitchLink.bump()


func _target(at: Vector2, props := {}) -> SwitchTarget:
	return add_trap(TARGET, at, props) as SwitchTarget


func _gate(at: Vector2, props := {}) -> SwitchBarrier:
	return add_trap(GATE, at, props) as SwitchBarrier


func _adapter(props: Dictionary, driven: Node) -> SwitchAdapter:
	var adapter := SwitchAdapter.new()
	for key: String in props:
		adapter.set(key, props[key])
	level.add_child(adapter)
	adapter.global_position = ORIGIN + Vector2(0.0, -80.0)
	adapter.target = adapter.get_path_to(driven)
	_nodes.append(adapter)
	return adapter


func test_a_falling_stalactite_trips_a_target_and_the_flag_can_refuse_it() -> void:
	await arena_begin()
	box(Rect2(-200.0, -20.0, 400.0, 20.0))
	box(Rect2(-200.0, 160.0, 400.0, 20.0))
	SwitchLink.bump()
	var accepting := _target(Vector2(0.0, 150.0), {channel = &"r", mode = 1})
	add_trap(ROCK, Vector2.ZERO)
	hold_at(Vector2(22.0, 150.0))
	await step(150)
	check(accepting.is_on(), "the shattering stalactite tripped the target")
	await arena_end()

	await arena_begin()
	box(Rect2(-200.0, -20.0, 400.0, 20.0))
	box(Rect2(-200.0, 160.0, 400.0, 20.0))
	SwitchLink.bump()
	var refusing := _target(Vector2(0.0, 150.0), {channel = &"r", mode = 1, by_stalactite = false})
	add_trap(ROCK, Vector2.ZERO)
	hold_at(Vector2(22.0, 150.0))
	await step(150)
	check(not refusing.is_on(), "a target that ignores stalactites stays off")
	await arena_end()


func test_a_trap_is_driven_through_set_active() -> void:
	await _arena()
	var lamp := Lamp.new()
	level.add_child(lamp)
	_nodes.append(lamp)
	var target := _target(Vector2(0.0, -60.0), {channel = &"t", mode = 0})
	_adapter({channel = "t"}, lamp)
	await step(3)
	check(not lamp.lit, "off at the start")
	target.hit(&"dash")
	await step(2)
	check(lamp.lit, "on while the channel is on")
	await step(20)
	target.hit(&"dash")
	await step(2)
	check(not lamp.lit, "off again after the toggle")
	await arena_end()


func test_an_inverted_adapter_is_lit_while_the_channel_is_off() -> void:
	await _arena()
	var lamp := Lamp.new()
	level.add_child(lamp)
	_nodes.append(lamp)
	var target := _target(Vector2(0.0, -60.0), {channel = &"t", mode = 1})
	_adapter({channel = "t", invert = true}, lamp)
	await step(3)
	check(lamp.lit, "inverted adapter starts lit")
	target.hit(&"dash")
	await step(2)
	check(not lamp.lit, "and goes dark when the channel turns on")
	await arena_end()


func test_a_switch_starts_stops_and_pauses_the_tide() -> void:
	await _arena()
	var tide: Tide = TIDE.instantiate()
	tide.position = ORIGIN + Vector2(0.0, 400.0)
	tide.start_height = ORIGIN.y - 5000.0
	tide.speed = 60.0
	level.add_child(tide)
	_nodes.append(tide)
	var run := _target(Vector2(0.0, -60.0), {channel = &"run", mode = 0})
	var hold := _target(Vector2(30.0, -60.0), {channel = &"hold", mode = 0})
	_adapter({channel = "run", mode = SwitchAdapter.Mode.TIDE_RUN}, tide)
	_adapter({channel = "hold", mode = SwitchAdapter.Mode.TIDE_PAUSE}, tide)
	await step(5)
	check(not tide.is_running(), "the tide waits for its switch")
	run.hit(&"hook")
	await step(3)
	check(tide.is_running(), "the switch started the tide")
	var before := tide.surface_y()
	await step(30)
	check(tide.surface_y() < before - 10.0, "it rises while running")
	hold.hit(&"hook")
	await step(3)
	var frozen := tide.surface_y()
	await step(30)
	check(is_equal_approx(tide.surface_y(), frozen), "the pause switch holds it still")
	hold.hit(&"hook")
	await step(20)
	check(tide.surface_y() < frozen, "it rises again when the pause is released")
	run.hit(&"hook")
	await step(3)
	check(not tide.is_running(), "switching the run channel off stops it")
	await arena_end()


func test_a_checkpoint_taken_with_the_gate_open_keeps_it_open_after_death() -> void:
	await _arena()
	var latch := _target(Vector2(0.0, -60.0), {channel = &"a", mode = 1})
	var timed := _target(Vector2(30.0, -60.0), {channel = &"b", mode = 2, duration = 10.0})
	var gate := _gate(Vector2(200.0, -48.0), {channel = &"a", tiles = 3, step_ticks = 8})
	var timed_gate := _gate(Vector2(240.0, -48.0), {channel = &"b", tiles = 3, step_ticks = 8})
	await step(3)
	latch.hit(&"dash")
	timed.hit(&"dash")
	await step(40)
	check(gate.is_open() and timed_gate.is_open(), "both open")
	SwitchLink.take_snapshot(get_tree())
	player().die()
	await wait_for_respawn()
	await step(2)
	check(latch.is_on(), "the latch keeps the checkpoint state")
	check(gate.is_open() and not gate.is_moving(), "its gate is fully open")
	check(not timed.is_on(), "the countdown is reset")
	check(not timed_gate.is_open() and not timed_gate.is_moving(), "the timed gate is fully closed")
	await arena_end()


func test_death_mid_countdown_never_leaves_a_gate_half_open() -> void:
	await _arena()
	var timed := _target(Vector2(0.0, -60.0), {channel = &"b", mode = 2, duration = 10.0})
	var gate := _gate(Vector2(200.0, -48.0), {channel = &"b", tiles = 3, step_ticks = 8})
	await step(3)
	timed.hit(&"dash")
	await step(10)
	check(gate.is_moving(), "the gate is mid-motion")
	player().die()
	await wait_for_respawn()
	await step(2)
	check(not gate.is_moving() and not gate.is_open(), "snapped closed")
	check(is_equal_approx(gate.length_px(), 48.0), "full length")
	await arena_end()


func _open_tick() -> int:
	await _arena()
	var target := _target(Vector2(0.0, -60.0), {channel = &"a", mode = 2, duration = 2.0})
	var gate := _gate(Vector2(200.0, -48.0), {channel = &"a", tiles = 3, step_ticks = 8})
	await step(3)
	target.hit(&"dash")
	var opened := await step_until(func() -> bool: return gate.is_open(), 100)
	var closed := await step_until(func() -> bool: return not gate.is_open() and not gate.is_moving() and not target.is_on(), 400)
	await arena_end()
	return opened * 1000 + closed


func test_the_same_run_gives_the_same_ticks() -> void:
	var first := await _open_tick()
	var second := await _open_tick()
	check(first == second, "identical runs agree (%d vs %d)" % [first, second])
	check(first / 1000 > 0, "the gate did open")


func _usec_per_tick(ticks: int) -> float:
	var start := Time.get_ticks_usec()
	await step(ticks)
	return float(Time.get_ticks_usec() - start) / ticks


func test_ten_triggers_and_ten_gates_are_cheap() -> void:
	await _arena()
	await step(30)
	var base := await _usec_per_tick(120)
	var targets: Array[SwitchTarget] = []
	for i in 10:
		targets.append(_target(Vector2(-250.0 + i * 20.0, -90.0), {channel = "c%d" % i, mode = 1}))
		_gate(Vector2(-250.0 + i * 20.0, -48.0), {channel = "c%d" % i, tiles = 3, step_ticks = 8})
	await step(30)
	var idle := await _usec_per_tick(120)
	for target in targets:
		target.hit(&"dash")
	var moving := await _usec_per_tick(48)
	var open := await _usec_per_tick(120)
	metric("base_us_per_tick", base)
	metric("idle_us_per_tick", idle)
	metric("moving_us_per_tick", moving)
	metric("open_us_per_tick", open)
	check(idle - base < 1000.0, "ten idle pairs add under 1 ms per tick (%.1f us)" % (idle - base))
	check(moving - base < 4000.0, "ten moving gates add under 4 ms (one shared pathfinder rebuild included) per tick (%.1f us)" % (moving - base))
	check(open - base < 1000.0, "ten open pairs add under 1 ms per tick (%.1f us)" % (open - base))
	await arena_end()
