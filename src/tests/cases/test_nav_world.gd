extends HoundTest
## Enemies against the solid things that are not tiles: cracked blocks while intact and switch bridges while out. 'B' in a row is a cracked block.

const CRACKED := "res://nodes/environment/world/cracked_block/CrackedBlock.tscn"
const BRIDGE := preload("res://nodes/environment/world/switch/SwitchBridge.tscn")
const TARGET := preload("res://nodes/environment/world/switch/SwitchTarget.tscn")
const TESTER := "res://nodes/enemy/test_for_pf/test_for_pf.tscn"
const RAM := "res://nodes/enemy/ram/Ram.tscn"
const CALM := {"lunge_range": 0.0, "lethal": false, "wake_range": 0.0}
const THROUGH_TICKS := 45

const TUNNEL := [
	"##############################################",
	"#.........................B..................#",
	"#.........................B..................#",
	"#.........................B..................#",
	"#.........................B..................#",
	"#.S.S.S...................B.............P....#",
	"#########.....###############.....############",
	"#########.....###############.....############",
	"#########.....###############.....############",
	"#########.......................##############",
	"#########.........................############",
	"#########.........................############",
	"##############################################",
]
const CORRIDOR := [
	"################################",
	"#...............B..............#",
	"#...............B..............#",
	"#.S.S.S.........B.........P....#",
	"################################",
]
const SPAN := [
	"........................................",
	"........................................",
	"..S..............................P......",
	"########...............#################",
	"........................................",
	"........................................",
	"....................##..................",
	"........................................",
	"........................................",
	"########################################",
]
const OPEN_FLOOR := [
	"..............................",
	"..............................",
	"..............................",
	"..............................",
	"S............................G",
	"##############################",
]
const RAM_WALL := [
	"#........................................#",
	"#........................................#",
	"#........................................#",
	"#.................####...................#",
	"#.................BBBB...................#",
	"#.................BBBB...................#",
	"#....R............BBBB...................#",
	"##########################################",
]


func _with_blocks(rows: Array) -> NavArena:
	var made := arena(rows)
	add_blocks(made, rows)
	return made


func add_blocks(made: NavArena, rows: Array) -> Array[CrackedBlock]:
	var added: Array[CrackedBlock] = []
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if row[x] == "B":
				var block: CrackedBlock = load(CRACKED).instantiate()
				made.add_child(block)
				block.remove_from_group("storable")
				block.global_position = made.center(ARENA_ORIGIN + Vector2i(x, y))
				added.append(block)
	return added


func blocks_of(made: NavArena) -> Array[CrackedBlock]:
	var found: Array[CrackedBlock] = []
	for node in made.get_children():
		if node is CrackedBlock and not node.is_queued_for_deletion():
			found.append(node)
	return found


func settle(made: NavArena) -> void:
	for i in 120:
		await get_tree().physics_frame
		if made.pathfinder().is_settled():
			return


func pack(made: NavArena, rows: Array, count: int) -> Array[Hound]:
	var hounds: Array[Hound] = []
	var y := 0
	while not rows[y].contains("S"):
		y += 1
	var row: String = rows[y]
	var x := row.find("S")
	while x >= 0 and hounds.size() < count:
		var props := CALM.duplicate()
		props["pack"] = &"walled"
		hounds.append(spawn(made, ARENA_ORIGIN + Vector2i(x, y), props))
		x = row.find("S", x + 1)
	for hound in hounds:
		hound.wake()
	return hounds


func pushing(body: CharacterBody2D) -> bool:
	for i in body.get_slide_collision_count():
		if body.get_slide_collision(i).get_collider() is CrackedBlock:
			return true
	return false


func test_a_pack_takes_the_tunnel_around_an_intact_cracked_wall() -> void:
	await host_level()
	var made := _with_blocks(TUNNEL)
	await place_player(made, made.cell("P"))
	await settle(made)
	var hounds := pack(made, TUNNEL, 3)
	var top_row := ARENA_ORIGIN.y + 5
	var dead_end := Rect2i(ARENA_ORIGIN.x + 14, top_row, 12, 1)
	var dived := {}
	var on_dead_end := 0
	var arrived := {}
	for tick in ticks_for(14.0):
		await get_tree().physics_frame
		for hound in hounds:
			var cell := cell_of(made, hound)
			if cell.y > ARENA_ORIGIN.y + 8:
				dived[hound] = true
			if hound.is_on_floor() and dead_end.has_point(cell):
				on_dead_end += 1
			if hound.is_on_floor() and cell.y == top_row and cell.x >= ARENA_ORIGIN.x + 34 and not arrived.has(hound):
				arrived[hound] = tick
		if arrived.size() == hounds.size():
			break
	metric("arrival_ticks", str(arrived.values()))
	metric("ticks_on_the_dead_end", on_dead_end)
	check(on_dead_end == 0, "no hound runs onto the top that the intact wall closes (%d hound ticks)" % on_dead_end)
	check(dived.size() == hounds.size(), "every hound goes down through the tunnel (%d of %d)" % [dived.size(), hounds.size()])
	check(arrived.size() == hounds.size(), "the whole pack reaches the player's side (%d of %d)" % [arrived.size(), hounds.size()])
	check(blocks_of(made).size() == 5, "the wall is still whole")
	await finish(made)


func test_a_pack_waits_at_a_cracked_wall_comes_through_when_it_breaks_and_waits_again_after_a_respawn() -> void:
	await host_level()
	var made := _with_blocks(CORRIDOR)
	await place_player(made, made.cell("P"))
	await settle(made)
	var wall_x := made.center(ARENA_ORIGIN + Vector2i(16, 3)).x - 8.0
	var hounds := pack(made, CORRIDOR, 3)
	var held := await _hold_at_wall(hounds, wall_x, 4.0)
	metric("intact_push_ticks", held.push)
	metric("intact_closest_px", snappedf(held.closest, 0.1))
	check(held.passed == 0, "no hound gets past the intact wall")
	check(held.push == 0, "no hound pushes against the intact wall (%d hound ticks)" % held.push)
	check(held.closest < 40.0, "the pack still comes up to the wall (%.1f px)" % held.closest)
	for block in blocks_of(made):
		block.break_block()
	var through := -1
	for tick in THROUGH_TICKS * 2:
		await get_tree().physics_frame
		if hounds.any(func(hound: Hound) -> bool: return hound.global_position.x > wall_x + 16.0):
			through = tick + 1
			break
	metric("ticks_to_come_through", through)
	check(through > 0 and through <= THROUGH_TICKS, "the first hound is through the broken wall within %d ticks (%d)" % [THROUGH_TICKS, through])
	for hound in hounds:
		hound.queue_free()
	await physics_frames(2)
	add_blocks(made, CORRIDOR)
	var again := pack(made, CORRIDOR, 3)
	held = await _hold_at_wall(again, wall_x, 4.0)
	metric("respawned_push_ticks", held.push)
	check(held.passed == 0, "the wall that came back stops the pack again")
	check(held.push == 0, "and nobody pushes against it (%d hound ticks)" % held.push)
	await finish(made)


func _hold_at_wall(hounds: Array[Hound], wall_x: float, seconds: float) -> Dictionary:
	var result := {"passed": 0, "push": 0, "closest": INF}
	for tick in ticks_for(seconds):
		await get_tree().physics_frame
		for hound in hounds:
			if hound.global_position.x > wall_x:
				result.passed += 1
			if pushing(hound):
				result.push += 1
			result.closest = minf(result.closest, wall_x - hound.global_position.x - hound.radius())
	return result


func _bridge(made: NavArena) -> Array:
	var bridge: SwitchBarrier = BRIDGE.instantiate()
	bridge.set("channel", "span")
	bridge.set("tiles", 15)
	bridge.set("step_ticks", 1)
	made.add_child(bridge)
	bridge.global_position = made.center(ARENA_ORIGIN + Vector2i(8, 3)) - Vector2(8.0, 8.0)
	var key: SwitchTarget = TARGET.instantiate()
	key.set("channel", "span")
	key.set("mode", 0)
	key.set("cable", false)
	made.add_child(key)
	key.global_position = made.center(ARENA_ORIGIN + Vector2i(38, 0))
	return [bridge, key]


func test_a_hound_crosses_an_extended_bridge_falls_when_it_retracts_and_climbs_out() -> void:
	await host_level()
	SwitchLink.bump()
	var made := arena(SPAN)
	var staged := _bridge(made)
	var bridge: SwitchBarrier = staged[0]
	var key: SwitchTarget = staged[1]
	await physics_frames(3)
	await place_player(made, made.cell("P"))
	key.hit(&"dash")
	check(await wait_for(func() -> bool: return bridge.is_open(), 2.0) > 0.0, "staging: the bridge is out")
	check(bridge.nav_cells(made.tile_map).size() == 15, "an extended bridge is fifteen solid cells")
	await settle(made)
	var deck_row := ARENA_ORIGIN.y + 2
	var hound := spawn(made, made.cell("S"), CALM)
	hound.wake()
	var crossed := -1
	var left_deck := false
	for tick in ticks_for(6.0):
		await get_tree().physics_frame
		var cell := cell_of(made, hound)
		if hound.is_on_floor() and cell.y != deck_row:
			left_deck = true
		if hound.is_on_floor() and cell.y == deck_row and cell.x >= ARENA_ORIGIN.x + 23:
			crossed = tick
			break
	metric("ticks_to_cross", crossed)
	check(crossed > 0 and not left_deck, "the hound runs across the bridge to the player (%d ticks, left the deck %s)" % [crossed, left_deck])
	hound.queue_free()
	await physics_frames(2)
	hound = spawn(made, made.cell("S"), CALM)
	hound.wake()
	var middle := made.center(ARENA_ORIGIN + Vector2i(14, 3)).x
	check(await wait_for(func() -> bool: return hound.global_position.x > middle, 4.0) > 0.0, "staging: the hound is halfway over")
	key.hit(&"dash")
	var pit_row := ARENA_ORIGIN.y + 8
	var fell := await wait_for(func() -> bool: return hound.is_on_floor() and cell_of(made, hound).y == pit_row, 3.0)
	metric("seconds_to_fall", fell)
	check(fell > 0.0, "the hound falls into the pit when the bridge goes")
	check(bridge.nav_cells(made.tile_map).is_empty(), "a retracted bridge is no floor")
	var still := 0
	var longest_still := 0
	var out := -1
	for tick in ticks_for(8.0):
		await get_tree().physics_frame
		if hound.is_on_floor() and absf(hound.velocity.x) < 1.0:
			still += 1
			longest_still = maxi(longest_still, still)
		else:
			still = 0
		var cell := cell_of(made, hound)
		if hound.is_on_floor() and cell.y == deck_row and cell.x >= ARENA_ORIGIN.x + 23:
			out = tick
			break
	metric("ticks_to_climb_out", out)
	metric("longest_standstill_ticks", longest_still)
	check(out > 0, "it climbs out of the pit on the player's side")
	check(longest_still < ticks_for(0.5), "it never stands frozen in the pit (%d ticks)" % longest_still)
	await finish(made)


func test_a_follower_whose_route_is_cut_replans_instead_of_pushing() -> void:
	await host_level()
	var made := arena(OPEN_FLOOR)
	var enemy := made.spawn(TESTER, made.cell("S"))
	await physics_frames(5)
	var state: EnemyMove = enemy.fsm.current_state
	var events := {"finished": false, "failed": false}
	state.navigation_finished.connect(func() -> void: events.finished = true)
	state.navigation_failed.connect(func() -> void: events.failed = true)
	check(state.move_to(made.center(made.cell("G"))), "staging: a route along the floor")
	await physics_frames(10)
	var low := add_blocks(made, ["", "", "", "...............B", "...............B"])
	var push := 0
	for tick in ticks_for(8.0):
		await get_tree().physics_frame
		if pushing(enemy):
			push += 1
		if events.finished or events.failed:
			break
	metric("low_wall_cuts", state.cut_count)
	metric("low_wall_push_ticks", push)
	check(state.cut_count >= 1, "the new wall cuts the route and the follower notices")
	check(state.replan_count == 0, "it never gets stuck against the wall (%d stuck replans, %s)" % [state.replan_count, state.last_failure])
	check(events.finished and made.pathfinder().standing_cell(enemy.get_movement_profile(), enemy.global_position) == made.cell("G"),
			"it jumps the low wall and gets to the goal (%s)" % state.last_failure)
	for block in low:
		block.queue_free()
	enemy.global_position = made.pathfinder().standing_position(enemy.get_movement_profile(), made.cell("S"))
	enemy.velocity = Vector2.ZERO
	await settle(made)
	events.finished = false
	events.failed = false
	state.cut_count = 0
	check(state.move_to(made.center(made.cell("G"))), "staging: a route along the floor again")
	await physics_frames(10)
	add_blocks(made, ["...............B", "...............B", "...............B", "...............B", "...............B"])
	push = 0
	for tick in ticks_for(8.0):
		await get_tree().physics_frame
		if pushing(enemy):
			push += 1
		if events.finished or events.failed:
			break
	await physics_frames(10)
	metric("tall_wall_push_ticks", push)
	check(events.failed and state.last_failure == "unreachable", "a wall it cannot jump ends the route (%s)" % state.last_failure)
	check(state.replan_count == 0 and push == 0, "without pushing against it (%d stuck replans, %d push ticks)" % [state.replan_count, push])
	check(enemy.is_on_floor() and enemy.velocity.x == 0.0, "and the follower stands still")
	await finish(made)


func test_a_ram_smashing_four_columns_updates_each_graph_once() -> void:
	await host_level()
	var made := _with_blocks(RAM_WALL)
	var ram: Ram = load(RAM).instantiate()
	made.add_child(ram)
	ram.remove_from_group("storable")
	ram.global_position = made.center(made.cell("R")) + Vector2(0.0, 8.0)
	ram.reset_physics_interpolation()
	made.manager.register_character(ram)
	var hound := spawn(made, ARENA_ORIGIN + Vector2i(19, 2), CALM)
	await settle(made)
	var finder := made.pathfinder()
	check(finder.graphs().size() == 2, "staging: a ram graph and a hound graph (%d)" % finder.graphs().size())
	var updates_before := finder.update_count
	var breaks: Array[int] = []
	ram.smashed_block.connect(func(_block: CrackedBlock) -> void: breaks.append(Engine.get_physics_frames()))
	ram.charge_direction = 1
	ram.facing = 1
	ram.fsm.change_state(ram.fsm.get_node("state_charge"))
	await wait_for(func() -> bool: return not ram.is_charging(), 4.0)
	await settle(made)
	metric("blocks_smashed", breaks.size())
	metric("smash_span_ticks", breaks[-1] - breaks[0] if not breaks.is_empty() else -1)
	metric("graph_updates", finder.update_count - updates_before)
	check(breaks.size() == 12, "the ram smashes all twelve blocks (%d)" % breaks.size())
	check(finder.update_count - updates_before == finder.graphs().size(),
			"each graph is updated once for the whole smash (%d updates, %d graphs)" % [finder.update_count - updates_before, finder.graphs().size()])
	hound.queue_free()
	await finish(made)
