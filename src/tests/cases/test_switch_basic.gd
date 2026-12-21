extends TrapTest

const PLATE := preload("res://nodes/environment/world/switch/SwitchPlate.tscn")
const GATE := preload("res://nodes/environment/world/switch/SwitchGate.tscn")


func _arena() -> void:
	await arena_begin()
	box(Rect2(-300.0, 0.0, 800.0, 32.0))
	SwitchLink.bump()


func _plate(x: float, props := {}) -> SwitchPlate:
	return add_trap(PLATE, Vector2(x, 0.0), props) as SwitchPlate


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
