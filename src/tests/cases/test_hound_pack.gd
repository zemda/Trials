extends HoundTest

const PLATFORM := [
	"..................................................",
	"..................................................",
	"..................................................",
	"..................................................",
	"..................................................",
	"........................P.........................",
	"................###################...............",
	"..................................................",
	"S.S.S.............................................",
	"##################################################",
]
const SETTLE_SECONDS := 10.0


func test_a_pack_spreads_and_comes_from_both_sides() -> void:
	await host_level()
	var made := arena(PLATFORM)
	await place_player(made, made.cell("P"))
	var hounds: Array[Hound] = []
	var start := made.cell("S")
	for i in 3:
		hounds.append(spawn(made, start + Vector2i(i * 2, 0), {"lunge_range": 0.0, "pack": &"wolves"}))
	hounds[0].wake()
	var woke := await wait_for(func() -> bool:
		return hounds.all(func(hound: Hound) -> bool: return hound.state_name() != &"SLEEP"), 2.0)
	check(woke >= 0.0, "waking one wakes the pack")
	metric("pack_wake_seconds", snappedf(woke, 0.01))
	var player_x := player().global_position.x
	var arrival_side := {}
	var player_cell := made.cell("P")
	for frame in ticks_for(SETTLE_SECONDS):
		await get_tree().physics_frame
		for hound in hounds:
			var cell := cell_of(made, hound)
			if not arrival_side.has(hound) and hound.is_on_floor() and cell.y == player_cell.y:
				arrival_side[hound] = signi(roundi(hound.global_position.x - player_x))
	var cells := {}
	for hound in hounds:
		cells[cell_of(made, hound)] = true
	check(cells.size() == 3, "three hounds stand on three tiles (%s)" % [cells.keys()])
	var sides := {}
	for side in arrival_side.values():
		sides[side] = true
	check(sides.has(-1) and sides.has(1), "they arrive on the player's platform from both ends (%s)" % [arrival_side.values()])
	var leads := 0
	for hound in hounds:
		if hound.pack_rank == 0:
			leads += 1
	check(leads == 1, "one presses and the others flank (%d leads)" % leads)
	metric("arrival_sides", str(arrival_side.values()))
	metric("cells", str(cells.keys()))
	await finish(made)


func test_a_recreated_member_rejoins_its_pack() -> void:
	await host_level()
	var made := arena(PLATFORM)
	await place_player(made, made.cell("P"))
	var start := made.cell("S")
	var first := spawn(made, start, {"lunge_range": 0.0, "pack": &"wolves"})
	var second := spawn(made, start + Vector2i(2, 0), {"lunge_range": 0.0, "pack": &"wolves"})
	await physics_frames(2)
	second.free()
	var third := spawn(made, start + Vector2i(4, 0), {"lunge_range": 0.0, "pack": &"wolves"})
	first.wake()
	var woke := await wait_for(func() -> bool: return third.state_name() != &"SLEEP", 2.0)
	check(woke >= 0.0, "a member created later still wakes with the pack")
	await physics_frames(ticks_for(SETTLE_SECONDS))
	check(cell_of(made, first) != cell_of(made, third), "the two still split the tiles")
	await finish(made)


func test_the_demo_pack_splits_around_its_platform() -> void:
	await load_level("res://tests/fixtures/hound_demo.tscn")
	var hounds: Array[Hound] = []
	for node in get_tree().get_nodes_in_group(Hound.GROUP):
		hounds.append(node)
		node.lethal = false
		node.lunge_range = 0.0
	check(hounds.size() == 3, "the demo has a pack of three (got %d)" % hounds.size())
	if hounds.is_empty():
		return
	check(hounds.all(func(hound: Hound) -> bool: return hound.state_name() == &"SLEEP"), "the pack sleeps until woken")
	hounds[0].wake()
	await physics_frames(ticks_for(SETTLE_SECONDS))
	var player_x := player().global_position.x
	var left := 0
	var right := 0
	for hound in hounds:
		if hound.global_position.x < player_x - 1.0:
			left += 1
		elif hound.global_position.x > player_x + 1.0:
			right += 1
	check(right >= 1, "a flanker ends on the far side of the player (%d left, %d right)" % [left, right])
	var cells := {}
	for hound in hounds:
		cells[Vector2i((hound.global_position / 16.0).floor())] = true
	check(cells.size() == 3, "no two share a tile (%s)" % [cells.keys()])
