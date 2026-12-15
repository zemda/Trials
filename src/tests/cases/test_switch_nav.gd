extends HoundTest

const GATE := preload("res://nodes/environment/world/switch/SwitchGate.tscn")
const TARGET := preload("res://nodes/environment/world/switch/SwitchTarget.tscn")
const PLATE := preload("res://nodes/environment/world/switch/SwitchPlate.tscn")

const HALL := [
	"##########################",
	"#.........G..............#",
	"#........................#",
	"#.S.....................P#",
	"##########################",
]


func _gate_at(made: NavArena, props := {}) -> SwitchBarrier:
	var gate: SwitchBarrier = GATE.instantiate()
	gate.set("channel", &"hall")
	for key in props:
		gate.set(key, props[key])
	made.add_child(gate)
	gate.global_position = made.center(made.cell("G")) - Vector2(8.0, 8.0)
	return gate


func _key(made: NavArena) -> SwitchTarget:
	var target: SwitchTarget = TARGET.instantiate()
	target.set("channel", &"hall")
	target.set("mode", 1)
	made.add_child(target)
	target.global_position = made.center(made.cell("S")) + Vector2(0.0, -32.0)
	return target


func _blocked(made: NavArena, hound: Hound) -> bool:
	var space := hound.get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(hound.global_position + Vector2(0.0, -8.0), player().global_position + Vector2(0.0, -8.0), 1)
	return not space.intersect_ray(query).is_empty()


func test_a_closed_gate_blocks_the_hound_and_an_open_one_does_not() -> void:
	await host_level()
	SwitchLink.bump()
	var made := arena(HALL)
	var gate := _gate_at(made)
	var key := _key(made)
	await physics_frames(3)
	made.manager.update_pathfinder()
	await place_player(made, made.cell("P"))
	var hound := spawn(made, made.cell("S"), {"lunge_range": 0.0})
	hound.wake()
	var gate_x := gate.global_position.x
	check(gate.nav_cells(made.tile_map).size() == 3, "a closed three tile gate blocks three cells")
	check(_blocked(made, hound), "the closed gate blocks the line of sight")
	await physics_frames(ticks_for(6.0))
	check(hound.global_position.x < gate_x, "the hound stays on its side of a closed gate")
	key.hit(&"dash")
	await physics_frames(30)
	check(gate.is_open(), "the key opened the gate")
	check(gate.nav_cells(made.tile_map).is_empty(), "an open gate blocks no cells")
	check(not _blocked(made, hound), "the open gate no longer blocks sight")
	var reached := await wait_for(func() -> bool: return hound.global_position.x > gate_x + 16.0, 10.0)
	check(reached > 0.0, "the hound hunts through the opened gate")
	await finish(made)


func test_a_gate_that_closes_again_stops_the_hound_again() -> void:
	await host_level()
	SwitchLink.bump()
	var made := arena(HALL)
	var gate := _gate_at(made)
	var key := _key(made)
	key.set("mode", 0)
	await physics_frames(3)
	made.manager.update_pathfinder()
	await place_player(made, made.cell("P"))
	key.hit(&"dash")
	await physics_frames(30)
	check(gate.is_open(), "open")
	await physics_frames(20)
	key.hit(&"dash")
	await physics_frames(40)
	check(not gate.is_open() and not gate.is_moving(), "closed")
	var hound := spawn(made, made.cell("S"), {"lunge_range": 0.0})
	hound.wake()
	await physics_frames(ticks_for(5.0))
	check(hound.global_position.x < gate.global_position.x, "the closed gate holds the hound")
	await finish(made)
