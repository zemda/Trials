extends HoundTest

const GATE := preload("res://nodes/environment/world/switch/SwitchGate.tscn")
const BRIDGE := preload("res://nodes/environment/world/switch/SwitchBridge.tscn")
const CRACKED := preload("res://nodes/environment/world/cracked_block/CrackedBlock.tscn")
const RAM := preload("res://nodes/enemy/ram/Ram.tscn")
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


func _blocked(hound: Hound) -> bool:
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
	check(_blocked(hound), "the closed gate blocks the line of sight")
	await physics_frames(ticks_for(6.0))
	check(hound.global_position.x < gate_x, "the hound stays on its side of a closed gate")
	key.hit(&"dash")
	await physics_frames(30)
	check(gate.is_open(), "the key opened the gate")
	check(gate.nav_cells(made.tile_map).is_empty(), "an open gate blocks no cells")
	check(not _blocked(hound), "the open gate no longer blocks sight")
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


const LEVEL5 := "res://levels/level05/Level05.tscn"
const TUNNEL := Vector2i(75, -1)
const PERCH := Vector2(5.5 * 16.0, -13.0 * 16.0)

var _worst_update := 0
var _worst_nav_tick := 0


func _hold_player() -> void:
	if not player().is_dead:
		player().global_position = PERCH
		player().velocity = Vector2.ZERO


func _graphs_ready(manager: PathfinderManager) -> bool:
	for enemy in get_tree().get_nodes_in_group("Enemies"):
		if enemy is Enemy and is_instance_valid(enemy) and not manager.is_ready_for(enemy):
			return false
	return true


func _level_five() -> Array:
	var level5 := await load_level(LEVEL5)
	var manager: PathfinderManager = level5.get_node("Pathfinder")
	for i in 3600:
		_hold_player()
		await get_tree().physics_frame
		if _graphs_ready(manager):
			break
	var key: SwitchTarget = TARGET.instantiate()
	key.set("channel", &"perf")
	level5.add_child(key)
	key.global_position = PERCH + Vector2(0.0, -48.0)
	var gate: SwitchBarrier = GATE.instantiate()
	gate.set("channel", &"perf")
	gate.set("tiles", 1)
	level5.add_child(gate)
	gate.global_position = Vector2(TUNNEL * 16)
	return [manager, key, gate]


func _times(ticks: int, manager: PathfinderManager, blind: Array[int]) -> PackedInt32Array:
	var out := PackedInt32Array()
	var last := Time.get_ticks_usec()
	for i in ticks:
		_hold_player()
		manager.get_pathfinder().update_usec = 0
		await get_tree().physics_frame
		var now := Time.get_ticks_usec()
		out.append(now - last)
		last = now
		_worst_update = maxi(_worst_update, manager.get_pathfinder().update_usec)
		if manager.get_pathfinder().update_usec > 0:
			_worst_nav_tick = maxi(_worst_nav_tick, out[-1])
		if not _graphs_ready(manager):
			blind[0] += 1
	return out


static func _worst(times: PackedInt32Array) -> int:
	var worst := 0
	for value in times:
		worst = maxi(worst, value)
	return worst


func test_a_gate_flip_on_level_five_has_no_slow_tick() -> void:
	var staged := await _level_five()
	var manager: PathfinderManager = staged[0]
	var key: SwitchTarget = staged[1]
	var gate: SwitchBarrier = staged[2]
	for hound in get_tree().get_nodes_in_group(Hound.GROUP):
		hound.wake()
	var blind: Array[int] = [0]
	await _times(240, manager, blind)
	check(not gate.is_open(), "staging: the tunnel gate is closed")
	var quiet := _worst(await _times(240, manager, blind))
	blind[0] = 0
	_worst_update = 0
	var worst := 0
	for flip in 4:
		key.hit(&"hook")
		worst = maxi(worst, _worst(await _times(150, manager, blind)))
	check(not gate.is_open(), "staging: four flips leave the gate closed")
	key.hit(&"hook")
	worst = maxi(worst, _worst(await _times(16, manager, blind)))
	key.hit(&"hook")
	worst = maxi(worst, _worst(await _times(180, manager, blind)))
	metric("quiet_worst_tick_us", quiet)
	metric("flip_worst_tick_us", worst)
	metric("worst_update_us", _worst_update)
	metric("blind_ticks", blind[0])
	check(_worst_update > 0, "staging: the flips updated the graphs")
	check(_worst_update < 4000, "updating every graph for a flip takes under 4 ms (%d us)" % _worst_update)
	check(worst - quiet < 8000, "no tick of a flip is much slower than a quiet one (quiet %d us, flip %d us)" % [quiet, worst])
	check(blind[0] == 0, "enemies always have a graph (%d blind ticks)" % blind[0])
	for enemy in get_tree().get_nodes_in_group("Enemies"):
		enemy.queue_free()
	gate.queue_free()
	key.queue_free()
	await physics_frames(2)


static func _edges_of(graph: PlatformGraph) -> Dictionary:
	var out := {}
	for node in graph.node_count:
		var cell := graph.node_cell[node]
		if graph.node_at(cell) != node:
			continue
		var list := []
		for edge in range(graph.edge_first[node], graph.edge_first[node + 1]):
			list.append([graph.node_cell[graph.edge_to[edge]], graph.edge_move[edge], graph.edge_velocity[edge], graph.edge_ticks[edge]])
		out[cell] = list
	return out


func _matches_fresh_build(manager: PathfinderManager, label: String) -> void:
	var finder := manager.get_pathfinder()
	for i in 120:
		if finder.is_settled():
			break
		await get_tree().physics_frame
	var fresh := TileSnapshot.from_tile_map(manager.tile_map)
	for node in get_tree().get_nodes_in_group("nav_blockers"):
		for cell in node.nav_cells(manager.tile_map):
			fresh.kinds[fresh.index(cell)] = TileSnapshot.Kind.SOLID
	for graph: PlatformGraph in finder.graphs():
		var rebuilt := PlatformGraph.new(graph.profile, fresh)
		rebuilt.build()
		var mine := _edges_of(graph)
		var theirs := _edges_of(rebuilt)
		check(mine.size() == theirs.size(), "%s: the updated graph has the nodes of a fresh build (%d vs %d)" % [label, mine.size(), theirs.size()])
		var wrong := 0
		for cell in theirs:
			if not mine.has(cell) or mine[cell] != theirs[cell]:
				wrong += 1
		check(wrong == 0, "%s: %d nodes have other edges than in a fresh build" % [label, wrong])


func test_an_updated_level_five_graph_equals_a_fresh_build() -> void:
	var staged := await _level_five()
	var manager: PathfinderManager = staged[0]
	var key: SwitchTarget = staged[1]
	var gate: SwitchBarrier = staged[2]
	var extra: SwitchBarrier = GATE.instantiate()
	extra.set("channel", &"perf")
	extra.set("tiles", 3)
	manager.get_parent().add_child(extra)
	extra.global_position = Vector2(55 * 16, -4 * 16)
	await physics_frames(4)
	await _matches_fresh_build(manager, "both closed")
	key.hit(&"hook")
	await physics_frames(60)
	check(gate.is_open() and extra.is_open(), "staging: both gates open")
	await _matches_fresh_build(manager, "both open")
	key.hit(&"hook")
	await physics_frames(60)
	await _matches_fresh_build(manager, "closed again")
	extra.queue_free()
	await physics_frames(3)
	await _matches_fresh_build(manager, "one gate removed")
	for block in _level_blocks([DOOR_CELLS[0]]):
		block.break_block()
	await physics_frames(2)
	await _matches_fresh_build(manager, "one door block broken")
	for block in _level_blocks(DOOR_CELLS + PLATE_CELLS.slice(0, PLATE_TOP)):
		block.break_block()
	await physics_frames(2)
	await _matches_fresh_build(manager, "the door and the top of the plate broken")
	var deck_key: SwitchTarget = TARGET.instantiate()
	deck_key.set("channel", &"deck")
	manager.get_parent().add_child(deck_key)
	deck_key.global_position = PERCH + Vector2(32.0, -48.0)
	var bridge: SwitchBarrier = BRIDGE.instantiate()
	bridge.set("channel", &"deck")
	bridge.set("step_ticks", 2)
	manager.get_parent().add_child(bridge)
	bridge.global_position = Vector2(DECK * 16)
	await physics_frames(3)
	deck_key.hit(&"hook")
	await physics_frames(30)
	check(bridge.is_open() and bridge.nav_cells(manager.tile_map).size() == 4, "staging: the bridge is out")
	await _matches_fresh_build(manager, "a bridge out over the demolition pit")
	deck_key.hit(&"hook")
	await physics_frames(30)
	check(bridge.length_px() == 0.0, "staging: the bridge is in")
	await _matches_fresh_build(manager, "the bridge back in")
	for cell: Vector2i in DOOR_CELLS + PLATE_CELLS:
		if _level_blocks([cell]).is_empty():
			var block: CrackedBlock = CRACKED.instantiate()
			_blocks_parent(manager).add_child(block)
			block.global_position = Vector2(cell * 16) + Vector2(8.0, 8.0)
	await physics_frames(2)
	await _matches_fresh_build(manager, "every block back as after a respawn")
	var spread_cells: Array[Vector2i] = []
	var spread: Array[CrackedBlock] = []
	for i in 3:
		spread_cells.append(SPREAD_FIRST + Vector2i(SPREAD * i, 0))
		var block: CrackedBlock = CRACKED.instantiate()
		_blocks_parent(manager).add_child(block)
		block.global_position = Vector2(spread_cells[i] * 16) + Vector2(8.0, 8.0)
		spread.append(block)
	for graph: PlatformGraph in manager.get_pathfinder().graphs():
		var half := _cluster_half(graph)
		check(graph.cluster_size(spread_cells) == 1 and SPREAD <= 2 * half,
				"staging: blocks %d cells apart are updated apart yet reach each other's nodes (half width %d)" % [SPREAD, half])
	await physics_frames(2)
	await _matches_fresh_build(manager, "three blocks just over a cluster apart")
	for block in spread:
		block.break_block()
	await physics_frames(2)
	await _matches_fresh_build(manager, "the three blocks broken")
	gate.queue_free()
	key.queue_free()
	bridge.queue_free()
	deck_key.queue_free()
	await physics_frames(2)


const DOOR_CELLS: Array[Vector2i] = [Vector2i(37, -14), Vector2i(37, -13)]
const PLATE_CELLS: Array[Vector2i] = [Vector2i(150, 3), Vector2i(151, 3), Vector2i(152, 3), Vector2i(153, 3),
		Vector2i(154, 3), Vector2i(155, 3), Vector2i(156, 3), Vector2i(157, 3), Vector2i(150, 4), Vector2i(151, 4),
		Vector2i(152, 4), Vector2i(153, 4), Vector2i(154, 4), Vector2i(155, 4), Vector2i(156, 4), Vector2i(157, 4)]
const PLATE_TOP := 8
const DECK := Vector2i(150, -3)
const RAM_HOME := Vector2i(120, -4)
const RAM_WALL_COLUMN := 130
const UPDATE_LIMIT_US := 6000
const SPREAD_FIRST := Vector2i(190, 15)
const SPREAD := 23


func _level_blocks(cells: Array) -> Array[CrackedBlock]:
	var found: Array[CrackedBlock] = []
	for node in get_tree().get_nodes_in_group("cracked_blocks"):
		var block := node as CrackedBlock
		if block != null and not block.is_queued_for_deletion() and Vector2i((block.global_position / 16.0).floor()) in cells:
			found.append(block)
	return found


static func _cluster_half(graph: PlatformGraph) -> int:
	for distance in range(1, 128):
		var pair: Array[Vector2i] = [Vector2i.ZERO, Vector2i(distance, 0)]
		if graph.cluster_size(pair) == 1:
			return distance - 1
	return 128


func _blocks_parent(manager: PathfinderManager) -> Node:
	return manager.get_parent().get_node("Blocks")


func _graph_updates(manager: PathfinderManager) -> int:
	return int(manager.get_pathfinder().get("update_count") if manager.get_pathfinder().get("update_count") != null else 0)


func _measure(label: String, manager: PathfinderManager, quiet: int, ticks: int, blind: Array[int]) -> void:
	_worst_update = 0
	_worst_nav_tick = 0
	var before := _graph_updates(manager)
	var worst := _worst(await _times(ticks, manager, blind))
	metric(label + "_worst_tick_us", worst)
	metric(label + "_worst_update_tick_us", _worst_nav_tick)
	metric(label + "_worst_update_us", _worst_update)
	metric(label + "_graph_updates", _graph_updates(manager) - before)
	check(_worst_update < UPDATE_LIMIT_US, "%s: no graph update takes %d us or more (%d us)" % [label, UPDATE_LIMIT_US, _worst_update])
	check(_worst_nav_tick - quiet < 8000, "%s: no tick with a graph update is much slower than a quiet one (quiet %d us, worst %d us)" % [label, quiet, _worst_nav_tick])


func test_cracked_blocks_on_level_five_have_no_slow_tick() -> void:
	var staged := await _level_five()
	var manager: PathfinderManager = staged[0]
	staged[1].queue_free()
	staged[2].queue_free()
	var level5 := manager.get_parent()
	var wall: Array[CrackedBlock] = []
	for column in 4:
		for row in 3:
			var block: CrackedBlock = CRACKED.instantiate()
			level5.add_child(block)
			block.remove_from_group("storable")
			block.global_position = Vector2(Vector2i(RAM_WALL_COLUMN + column, RAM_HOME.y - row) * 16) + Vector2(8.0, 8.0)
			wall.append(block)
	var ram: Ram = RAM.instantiate()
	level5.add_child(ram)
	ram.remove_from_group("storable")
	ram.global_position = Vector2(RAM_HOME.x * 16 + 8.0, (RAM_HOME.y + 1) * 16.0)
	ram.reset_physics_interpolation()
	manager.register_character(ram)
	for i in 3600:
		_hold_player()
		await get_tree().physics_frame
		if _graphs_ready(manager) and manager.get_pathfinder().is_settled():
			break
	var blind: Array[int] = [0]
	metric("graphs", manager.get_pathfinder().graphs().size())
	var quiet := _worst(await _times(240, manager, blind))
	metric("quiet_worst_tick_us", quiet)

	for block in _level_blocks([DOOR_CELLS[0]]):
		block.break_block()
	await _measure("one_block", manager, quiet, 90, blind)

	for block in _level_blocks(PLATE_CELLS):
		block.break_block()
	await _measure("plate_blast", manager, quiet, 90, blind)

	var breaks: Array[int] = []
	ram.smashed_block.connect(func(_block: CrackedBlock) -> void: breaks.append(Engine.get_physics_frames()))
	ram.charge_direction = 1
	ram.facing = 1
	ram.fsm.change_state(ram.fsm.get_node("state_charge"))
	await _measure("ram_smash", manager, quiet, 150, blind)
	var gap := 0
	for i in range(1, breaks.size()):
		gap = maxi(gap, breaks[i] - breaks[i - 1])
	metric("ram_smash_blocks", breaks.size())
	metric("ram_smash_span_ticks", breaks[-1] - breaks[0] if not breaks.is_empty() else -1)
	metric("ram_smash_longest_gap_ticks", gap)
	check(breaks.size() == 12, "staging: the ram smashes the whole four column wall (%d blocks)" % breaks.size())

	for block in _level_blocks(DOOR_CELLS + PLATE_CELLS):
		block.break_block()
	await _times(120, manager, blind)
	player().die()
	await _measure("respawn_all_back", manager, quiet, 240, blind)
	check(_level_blocks(DOOR_CELLS + PLATE_CELLS).size() == 18, "staging: all eighteen blocks of the level are back (%d)" % _level_blocks(DOOR_CELLS + PLATE_CELLS).size())
	await _times(60, manager, blind)
	player().die()
	await _measure("respawn_none_broken", manager, quiet, 240, blind)
	metric("blind_ticks", blind[0])
	check(blind[0] == 0, "enemies always have a graph (%d blind ticks)" % blind[0])
	ram.queue_free()
	await physics_frames(2)
