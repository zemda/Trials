extends RamTest
## Each room of the demo played with key presses only, reacting to what is on screen.

const DEMO := "res://tests/fixtures/ram_demo.tscn"
const T := 16.0


func _demo() -> void:
	await load_level(DEMO)
	deaths = 0
	if not player().player_death.is_connected(_count_death):
		player().player_death.connect(_count_death)
	await physics_frames(20)


func _ram(index: int) -> Ram:
	var found: Array[Ram] = []
	for node in get_tree().get_nodes_in_group(Ram.GROUP):
		if not node.is_queued_for_deletion():
			found.append(node)
	found.sort_custom(func(a: Ram, b: Ram) -> bool: return a.home.x < b.home.x)
	return found[index] if index < found.size() else null


func _feet() -> float:
	return player().global_position.y + Ram.PLAYER_FEET


func _x() -> float:
	return player().global_position.x


func _grounded_at(feet_y: float) -> bool:
	return player().is_on_floor() and absf(_feet() - feet_y) < 1.0


func _jump(ticks: int) -> void:
	await between_ticks()
	press(&"move_up")
	await physics_frames(ticks)
	release(&"move_up")


func _report(room: String) -> String:
	return "%s: player at (%.1f, %.1f) floor %s deaths %d" % [room, _x(), _feet(), player().is_on_floor(), deaths]


func test_room_a_demolition() -> void:
	await _demo()
	var ram := _ram(0)
	press(&"move_right")
	check(await wait_for(func() -> bool: return _grounded_at(12 * T), 3.0) >= 0, "dropped off the entry ledge")
	await wait_for(func() -> bool: return _x() >= 26 * T + 2.0, 2.0)
	release(&"move_right")
	check(await wait_for(func() -> bool: return ram.is_charging(), 2.0) >= 0, "ram A charges at the player by the cracked wall")
	await wait_for(func() -> bool: return _x() - (ram.global_position.x + Ram.HALF_WIDTH) < 110.0, 2.0)
	await _jump(30)
	check(await wait_for(func() -> bool: return ram.is_stunned(), 3.0) >= 0, "ram A smashed through and is dazed")
	check(ram.blocks_smashed == 9 and ram.hits == 0, "nine blocks broken, player not hit (%d, %d)" % [ram.blocks_smashed, ram.hits])
	press(&"move_right")
	await wait_for(func() -> bool: return _x() >= ram.global_position.x - 40.0 and player().is_on_floor(), 3.0)
	await _jump(14)
	await wait_for(func() -> bool: return ram.carries(player()) or _grounded_at(8 * T), 1.5)
	if ram.carries(player()):
		await physics_frames(2)
		await _jump(20)
	var through := await wait_for(func() -> bool: return _x() >= 42 * T + 8.0, 3.0)
	await release_inputs()
	check(through >= 0, _report("through the doorway"))
	check(await wait_for(func() -> bool: return _grounded_at(12 * T), 1.0) >= 0, _report("down on the floor of room B"))
	check(deaths == 0, "no deaths")


func test_room_b_ride_over_spikes() -> void:
	await _demo()
	var ram := _ram(1)
	await stand(43 * T + 8.0, 12 * T, 10)
	press(&"move_right")
	await wait_for(func() -> bool: return _x() >= ram.global_position.x - 44.0, 2.0)
	release(&"move_right")
	await physics_frames(10)
	check(ram.state_name() == &"IDLE", "ram B does not notice the player behind it (state %s)" % ram.state_name())
	await between_ticks()
	press(&"move_up")
	press(&"move_right")
	for tick in 60:
		await get_tree().physics_frame
		if tick == 14:
			release(&"move_up")
		if _x() >= ram.global_position.x - 6.0:
			release(&"move_right")
		if ram.carries(player()):
			break
	await release_inputs()
	check(ram.carries(player()), _report("climbed onto ram B from behind"))
	await physics_frames(6)
	check(ram.state_name() == &"IDLE", "a rider does not wake it (state %s)" % ram.state_name())
	await between_ticks()
	press(&"move_up")
	press(&"move_right")
	for tick in 60:
		await get_tree().physics_frame
		if tick == 6:
			release(&"move_up")
		if _x() >= ram.global_position.x + 30.0:
			release(&"move_right")
		if _grounded_at(12 * T):
			break
	await release_inputs()
	check(await wait_for(func() -> bool: return _grounded_at(12 * T), 1.0) >= 0, "stepped off its nose")
	check(await wait_for(func() -> bool: return ram.state_name() == &"WINDUP", 0.5) >= 0, "it paws at the player in front")
	await between_ticks()
	press(&"move_up")
	press(&"move_left")
	var landed := -1
	for tick in 40:
		await get_tree().physics_frame
		if tick == 6:
			release(&"move_up")
		if _x() <= ram.global_position.x + 8.0:
			release(&"move_left")
		if ram.carries(player()):
			landed = tick
			break
	await release_inputs()
	check(landed >= 0 and ram.state_name() == &"WINDUP", "hopped back on during the wind-up (tick %d)" % landed)
	check(await wait_for(func() -> bool: return ram.is_stunned(), 3.0) >= 0, "it carried the player to the exit sill")
	check(deaths == 0, _report("over the spikes"))
	press(&"move_right")
	var out := await wait_for(func() -> bool: return _x() >= 86 * T and _grounded_at(10 * T), 2.0)
	await release_inputs()
	check(out >= 0, _report("onto the exit sill"))
	check(deaths == 0, "no deaths")


func test_room_c_stun_step() -> void:
	await _demo()
	var ram := _ram(2)
	await stand(87 * T + 8.0, 12 * T, 10)
	press(&"move_right")
	check(await wait_for(func() -> bool: return ram.state_name() == &"WINDUP", 3.0) >= 0, "ram C notices the player passing it")
	await wait_for(func() -> bool: return _x() >= 110 * T - 9.0, 2.0)
	release(&"move_right")
	await wait_for(func() -> bool: return ram.is_charging() and _x() - (ram.global_position.x + Ram.HALF_WIDTH) < 110.0, 2.0)
	await _jump(30)
	check(await wait_for(func() -> bool: return ram.is_stunned(), 2.0) >= 0, "it ran into the wall under the exit")
	check(ram.hits == 0, "the jump cleared the charge")
	await wait_for(func() -> bool: return player().is_on_floor(), 1.0)
	check(ram.carries(player()), _report("landed on the dazed ram"))
	press(&"move_right")
	await _jump(20)
	var up := await wait_for(func() -> bool: return _x() >= 110 * T and _grounded_at(6 * T), 1.5)
	await release_inputs()
	check(up >= 0, _report("up to the high exit"))
	check(deaths == 0, "no deaths")


func test_room_d_stalactite() -> void:
	await _demo()
	var ram := _ram(3)
	await stand(111 * T + 8.0, 6 * T, 10)
	press(&"move_right")
	await wait_for(func() -> bool: return _grounded_at(12 * T), 3.0)
	release(&"move_right")
	check(await wait_for(func() -> bool: return ram.is_charging(), 2.0) >= 0, "the lethal ram charges out of the tunnel")
	await wait_for(func() -> bool: return (ram.global_position.x - Ram.HALF_WIDTH) - _x() < 110.0, 2.0)
	await _jump(30)
	check(await wait_for(func() -> bool: return ram.is_stunned(), 2.0) >= 0, "it crashed under the stalactite")
	check(deaths == 0, _report("over the lethal charge"))
	await wait_for(func() -> bool: return player().is_on_floor(), 1.0)
	press(&"move_left")
	await wait_for(func() -> bool: return _x() <= 117 * T + 12.0, 2.0)
	release(&"move_left")
	check(await wait_for(func() -> bool: return ram.is_dead(), 1.5) >= 0, "the stalactite fell on the ram")
	press(&"move_right")
	var safe := await wait_for(func() -> bool: return _x() >= 143 * T, 3.0)
	await release_inputs()
	check(safe >= 0, _report("into the tunnel, short of the finish"))
	check(deaths == 0, "no deaths")


func test_builder_places_a_ram_with_its_settings() -> void:
	var text := "name: T\nnext: final\norigin: 0,0\nmap:\n##########\n#        #\n#        #\n#S  M   F#\n##########\nobjects:\n@4,3 lethal=true patrol_distance=32.0 sees_behind=false\n"
	var result := LevelBuilder.build(text)
	check(result.errors.is_empty(), "the map builds: %s" % ", ".join(result.errors))
	if result.scene == null:
		return
	var root := (result.scene as PackedScene).instantiate()
	var found: Ram = null
	for node in root.find_children("*", "", true, false):
		if node is Ram:
			found = node
	check(found != null, "an M becomes a ram")
	if found != null:
		check(found.position == Vector2(4 * T + 8.0, 4 * T), "standing on the bottom edge of its cell (%s)" % found.position)
		check(found.lethal and found.patrol_distance == 32.0 and not found.sees_behind, "with its settings from objects:")
		check(found.get_parent().name == &"Enemies", "under Enemies")
	root.free()
	var low := LevelBuilder.build("name: T\nnext: final\norigin: 0,0\nmap:\n##########\n#        #\n#   ##   #\n#S  M   F#\n##########\n")
	check(not low.errors.is_empty(), "a ram right under a tile is an error")
	var tunnel := LevelBuilder.build("name: T\nnext: final\norigin: 0,0\nmap:\n##########\n#   ##   #\n#        #\n#S  M   F#\n##########\n")
	check(not tunnel.errors.is_empty(), "a ram in a two-tile tunnel is an error")
