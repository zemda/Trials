extends RamTest

const DEMO := "res://tests/fixtures/ram_demo.tscn"


func rams() -> Array[Ram]:
	var found: Array[Ram] = []
	for node in get_tree().get_nodes_in_group(Ram.GROUP):
		if not node.is_queued_for_deletion():
			found.append(node)
	found.sort_custom(func(a: Ram, b: Ram) -> bool: return a.home.x < b.home.x)
	return found


func room_a_blocks() -> int:
	var count := 0
	for node in get_tree().get_nodes_in_group("cracked_blocks"):
		if not node.is_queued_for_deletion() and (node as Node2D).global_position.x < 38 * TILE_SIZE:
			count += 1
	return count


func test_a_death_mid_charge_puts_every_ram_back_home() -> void:
	await load_level(DEMO)
	await physics_frames(30)
	var before := rams()
	check(before.size() == 4, "four rams in the demo (got %d)" % before.size())
	if before.size() != 4:
		return
	var homes: Array[Vector2] = []
	for ram in before:
		homes.append(ram.home)
	var first := before[0]
	var first_id := first.get_instance_id()
	check(room_a_blocks() == 9, "room A starts with nine cracked blocks")
	await stand(25 * TILE_SIZE + 4.0, 12 * TILE_SIZE, 0)
	check(await wait_for(func() -> bool: return first.blocks_smashed >= 3, 3.0) >= 0, "ram A charges into the cracked wall")
	check(first.is_charging(), "and is mid-charge (state %s)" % first.state_name())
	player().die()
	await physics_frames(90)
	var after := rams()
	check(after.size() == 4, "four rams after the respawn (got %d)" % after.size())
	if after.size() != 4:
		return
	check(after[0].get_instance_id() != first_id, "ram A is a new instance")
	for i in after.size():
		check(after[i].global_position.distance_to(homes[i]) < 1.0, "ram %d is at its home (%s, home %s)" % [i, after[i].global_position, homes[i]])
		check(after[i].state_name() == &"IDLE", "ram %d is idle (state %s)" % [i, after[i].state_name()])
		check(after[i].get_collision_exceptions().is_empty(), "ram %d carries no collision exceptions" % i)
	check(after[0].start_facing == 1, "ram A keeps its start facing")
	check(not after[1].sees_behind and not after[2].sees_behind, "rams B and C stay blind behind")
	check(after[3].lethal and after[3].start_facing == -1, "ram D stays lethal and faces left")
	check(after[3].rig.horn.texture == RamRig.HORN_LETHAL, "and still looks lethal")
	check(room_a_blocks() == 9, "the cracked wall is whole again (%d blocks)" % room_a_blocks())
