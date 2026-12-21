extends TrapTest

const SCENE := preload("res://nodes/environment/traps/rail_saw/rail_saw.tscn")
const AWAY := Vector2(900.0, -500.0)
const CHEST := Vector2(0.0, 13.0)
const L_SHAPE := [Vector2(0.0, 0.0), Vector2(200.0, 0.0), Vector2(200.0, 100.0)]


func _park_player() -> void:
	held = ORIGIN + AWAY


func _local(saw: RailSaw) -> Vector2:
	return saw.blade_position() - saw.global_position


func _saw(props: Dictionary = {}) -> RailSaw:
	var all := {"points": PackedVector2Array(L_SHAPE), "speed": 150.0}
	all.merge(props, true)
	return add_trap(SCENE, Vector2.ZERO, all) as RailSaw


func test_the_blade_kills() -> void:
	await arena_begin()
	var saw := _saw()
	var died := false
	for i in 120:
		held = saw.blade_position() + CHEST
		await step(1)
		if deaths > 0:
			died = true
			break
	check(died, "touching the blade killed the player")
	await arena_end()


func test_a_respawn_restarts_the_route() -> void:
	await arena_begin()
	var saw := _saw({"phase": 0.2})
	_park_player()
	await step(100)
	var early := _local(saw)
	release_hold()
	player().die()
	await wait_for_respawn()
	check(saw.tick_count() < 100, "the counter started over (%d)" % saw.tick_count())
	var expected := saw.point_at_distance(saw.distance_at(float(saw.tick_count())))
	check(_local(saw).distance_to(expected) < 0.01, "and the blade is where its tick says")
	check(early.distance_to(_local(saw)) > 1.0, "not where it was before dying")
	await arena_end()
