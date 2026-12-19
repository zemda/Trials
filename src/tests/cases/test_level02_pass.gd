extends "res://tests/cases/level_pass_test.gd"

const LEVEL := "res://levels/level02/Level02.tscn"
const FIRST_CHECKPOINT := Vector2(2660, -900)
const TOWER_CHECKPOINT := Vector2(4168, -835)
const SPRING := Vector2(3144, -352)
const FLOOR_ROW := -22
const PLATFORM_ROW := -28
const CHIMNEY_TOP_ROW := -51
const RAM_HOME := Vector2(2400, -352)
const SPIKE_STRIP_LEFT := 171.2


func _spring() -> Spring:
	for spring: Spring in level.get_node("Springs").get_children():
		if spring.global_position.distance_to(SPRING) < 1.0:
			return spring
	return null


## Wall-jumps up the chimney between the dashed walls and steps right onto the block under the seesaw.
func _climb_the_chimney() -> bool:
	var dir := 1
	await between_ticks()
	press("move_up")
	hold(dir)
	await physics_frames(2)
	for i in 1200:
		await physics_frames(1)
		if deaths > 0:
			return false
		if cell().y < CHIMNEY_TOP_ROW - 0.6:
			hold(1)
		elif player().is_on_wall_only():
			var normal := signi(roundi(player().get_wall_normal().x))
			if normal != 0:
				release("move_left")
				release("move_right")
				await between_ticks()
				dir = normal
				press("move_up")
				hold(dir)
		if landed_on(CHIMNEY_TOP_ROW, 215.0, 219.0):
			await stop()
			return true
	return false


func test_the_floor_spring_throws_you_onto_the_chimney_platform() -> void:
	await begin(LEVEL)
	check(_spring() != null and is_equal_approx(_spring().launch_speed, 560.0) and not _spring().keep_sideways_speed, "a straight-up spring stands on the floor left of the low platform")
	await place(Vector2(191.0 * T, FLOOR_ROW * T - 3.0))
	await until(func() -> bool: return player().is_on_floor(), 60)
	check(landed_on(FLOOR_ROW, 189.5, 197.0), "the player stands on the floor between the spikes and the spring %s" % where())
	hold(1)
	var rose := await until(func() -> bool: return cell().y < PLATFORM_ROW - 1.0, 120)
	check(rose, "the spring throws the player above the low platform %s" % where())
	var landed := await until_landed(PLATFORM_ROW, 198.0, 212.9, 180)
	await stop()
	check(landed, "the player lands on the low platform %s" % where())
	check(deaths == 0, "nobody dies on the way up (%d)" % deaths)
	await finish()


## Most fallers land under the platform and walk left into the spring; it throws them straight up, so steering right still lands.
func test_walking_into_the_spring_from_the_right_still_reaches_the_platform() -> void:
	await begin(LEVEL)
	await place(Vector2(205.0 * T, FLOOR_ROW * T - 3.0))
	await until(func() -> bool: return player().is_on_floor(), 60)
	hold(-1)
	check(await until(func() -> bool: return player().velocity.y < -300.0, 120), "walking left reaches the spring %s" % where())
	hold(1)
	var landed := await until_landed(PLATFORM_ROW, 198.0, 212.9, 180)
	await stop()
	check(landed, "steering right after the launch lands on the low platform %s" % where())
	check(deaths == 0, "nobody dies on the way up (%d)" % deaths)
	await finish()


func test_letting_go_over_the_spring_bounces_again() -> void:
	await begin(LEVEL)
	await place(Vector2(205.0 * T, FLOOR_ROW * T - 3.0))
	await until(func() -> bool: return player().is_on_floor(), 60)
	hold(-1)
	await until(func() -> bool: return player().velocity.y < -300.0, 120)
	await stop()
	var launches := 0
	var rising := true
	for i in 300:
		await physics_frames(1)
		if player().velocity.y < -300.0 and not rising:
			launches += 1
		rising = player().velocity.y < 0.0
	check(launches >= 1 and deaths == 0, "with no input the player falls back onto the spring and is thrown up again (%d relaunches, %d deaths)" % [launches, deaths])
	await finish()


func test_the_chimney_leads_back_up_to_the_seesaw() -> void:
	await begin(LEVEL)
	await place(Vector2(212.4 * T, PLATFORM_ROW * T - 3.0))
	await until(func() -> bool: return player().is_on_floor(), 60)
	check(await _climb_the_chimney(), "wall jumps up the chimney reach the block under the seesaw %s" % where())
	check(deaths == 0, "nobody dies in the chimney (%d)" % deaths)
	await finish()


func test_the_spike_strip_keeps_the_spring_off_the_first_pass() -> void:
	await begin(LEVEL)
	await place(Vector2(160.0 * T, FLOOR_ROW * T - 3.0))
	await until(func() -> bool: return player().is_on_floor(), 60)
	await run_and_jump_at(172.9, 1, 300)
	hold(1)
	await until(func() -> bool: return deaths > 0 or cell().x > 189.5, 240)
	check(deaths > 0, "a full running jump from the left cannot clear the sixteen-tile spike strip %s" % where())
	await finish()


func _walk_into_the_tower() -> bool:
	await place(Vector2(255.5 * T, -47.0 * T - 3.0))
	await until(func() -> bool: return player().is_on_floor(), 60)
	hold(1)
	var climbed := await until(func() -> bool: return landed_on(CHIMNEY_TOP_ROW, 259.5, 262.9), 120)
	await stop(20)
	return check(climbed and landed_on(CHIMNEY_TOP_ROW, 259.0, 263.5), "the player walks up the steps inside the tower entrance %s" % where())


func test_the_tower_entrance_holds_a_checkpoint() -> void:
	await begin(LEVEL)
	check(level.get_node("Checkpoints").get_child_count() == 2, "Level 2 has two checkpoints")
	var checkpoint := checkpoint_near(TOWER_CHECKPOINT)
	check(checkpoint.global_position.distance_to(TOWER_CHECKPOINT) < 1.0, "the second checkpoint stands inside the tower entrance")
	if await _walk_into_the_tower():
		await until(func() -> bool: return level._current_checkpoint == checkpoint.get_path(), 30)
		check(level._current_checkpoint == checkpoint.get_path(), "stepping onto the mound inside the tower takes the checkpoint")
		await check_checkpoint_respawn(checkpoint)
	await finish()


func test_a_death_on_the_tower_spikes_restarts_the_tower() -> void:
	await begin(LEVEL)
	var checkpoint := checkpoint_near(TOWER_CHECKPOINT)
	if not await _walk_into_the_tower():
		await finish()
		return
	await until(func() -> bool: return level._current_checkpoint == checkpoint.get_path(), 30)
	await run_to(280.5, 1, 400)
	await until(func() -> bool: return deaths > 0, 120)
	check(deaths > 0, "the floor spikes under the moving platforms kill")
	await wait_alive()
	check(player().global_position.distance_to(checkpoint.global_position) < 24.0, "the respawn is inside the tower, not before the chains %s" % where())
	await finish()


func test_the_first_checkpoint_still_works() -> void:
	await begin(LEVEL)
	var checkpoint := checkpoint_near(FIRST_CHECKPOINT)
	await place(FIRST_CHECKPOINT)
	await until(func() -> bool: return level._current_checkpoint == checkpoint.get_path(), 60)
	await check_checkpoint_respawn(checkpoint)
	await finish()


func _ram() -> Ram:
	for node in get_tree().get_nodes_in_group(Ram.GROUP):
		if not node.is_queued_for_deletion():
			return node
	return null


func _stand_on_floor(x: float) -> void:
	await place(Vector2(x * T, FLOOR_ROW * T - 3.0))
	await until(func() -> bool: return player().is_on_floor(), 60)


## A short hop toward it from right in front, as a player who drops down next to it does while it paws.
func _hop_onto(ram: Ram) -> bool:
	await between_ticks()
	press("move_up")
	hold(1 if ram.global_position.x > player().global_position.x else -1)
	for tick in 60:
		await physics_frames(1)
		if tick == 6:
			release("move_up")
		if tick == 10:
			hold(0)
		if ram.carries(player()):
			hold(0)
			return true
	hold(0)
	return false


func _settled(ram: Ram) -> bool:
	return ram.state_name() == &"IDLE" or ram.state_name() == &"RETURN"


func _thrown_toward_the_cactus(ram: Ram) -> void:
	await _stand_on_floor(147.6)
	await until(func() -> bool: return ram.hits > 0, 120)
	await physics_frames(2)
	await until(func() -> bool: return player().is_on_floor(), 240)


func test_the_floor_ram_carries_a_rider_who_hops_on_while_it_paws() -> void:
	await begin(LEVEL)
	var ram := _ram()
	check(ram != null and ram.global_position.distance_to(RAM_HOME) < 1.0 and ram.facing == -1 and not ram.lethal, "a harmless ram stands on the floor under the first steps, facing the cactus")
	await _stand_on_floor(ram.global_position.x / T - (Ram.HALF_WIDTH + 9.0) / T)
	check(await until(func() -> bool: return ram.state_name() == &"WINDUP", 30), "it paws at a player who lands right in front of it")
	var start := Engine.get_physics_frames()
	check(await _hop_onto(ram) and ram.state_name() == &"WINDUP", "a short hop lands on its back before it charges %s" % where())
	await until(func() -> bool: return ram.is_charging(), 60)
	var carried := 0
	var charge_ticks := 0
	while not _settled(ram) and charge_ticks < 300:
		await physics_frames(1)
		charge_ticks += 1
		carried += 1 if ram.carries(player()) else 0
	metric("ram_ride_seconds", snappedf(seconds_since(start), 0.01))
	metric("ram_ride_cells", snappedf(RAM_HOME.x / T - ram.global_position.x / T, 0.01))
	check(carried >= charge_ticks - 2, "the rider stays on its back for the whole charge (%d of %d ticks)" % [carried, charge_ticks])
	check(ram.global_position.x / T < 136.0 and ram.global_position.x / T > 124.0, "the ride runs toward the cactus and stops well short of it, under the ropes (%.1f)" % (ram.global_position.x / T))
	check(ram.hits == 0 and deaths == 0, "the rider is never hit (%d hits, %d deaths)" % [ram.hits, deaths])
	var farthest := cell().x
	for i in ticks(10.0):
		await physics_frames(1)
		farthest = maxf(farthest, cell().x)
		if ram.state_name() == &"IDLE" and not ram.away_from_home():
			break
	check(ram.carries(player()) and ram.facing == -1 and ram.global_position.distance_to(RAM_HOME) < 8.0, "staying on, it walks the rider home and turns back to the cactus %s" % where())
	check(farthest < RAM_HOME.x / T + 2.0, "the rider never gets nearer the spikes than its home (%.1f)" % farthest)
	await finish()


func test_the_floor_ram_throws_a_player_who_stays_in_front_toward_the_cactus() -> void:
	await begin(LEVEL)
	var ram := _ram()
	await _stand_on_floor(147.6)
	check(await until(func() -> bool: return ram.state_name() == &"WINDUP", 30), "it paws at a player in front of it")
	check(await until(func() -> bool: return ram.hits > 0, 120), "standing still, the charge connects")
	await physics_frames(2)
	await until(func() -> bool: return player().is_on_floor(), 240)
	var scooped := ram.carries(player())
	check(scooped or cell().x < 140.0, "the throw lands the player at least eight tiles nearer the cactus or on its back %s" % where())
	check(deaths == 0 and not player().is_dead, "nobody dies (%d)" % deaths)
	await finish()


func test_the_floor_ram_leaves_the_climb_to_the_ropes_alone() -> void:
	await begin(LEVEL)
	var ram := _ram()
	for spot: Vector2 in [Vector2(112.5, -26.0), Vector2(116.0, FLOOR_ROW), Vector2(130.0, FLOOR_ROW), Vector2(143.0, FLOOR_ROW), Vector2(157.5, FLOOR_ROW)]:
		await place(Vector2(spot.x * T, spot.y * T - 3.0))
		await until(func() -> bool: return player().is_on_floor(), 60)
		var calm := true
		for i in ticks(2.0):
			await physics_frames(1)
			calm = calm and ram.state_name() == &"IDLE"
		check(calm and ram.global_position.distance_to(RAM_HOME) < 1.0, "it never stirs for a player at %s, on the cactus, where rope fallers land or behind it" % spot)
	check(deaths == 0, "nobody dies (%d)" % deaths)
	await finish()


func test_the_floor_ram_never_charges_toward_the_spikes() -> void:
	await begin(LEVEL)
	var ram := _ram()
	await _thrown_toward_the_cactus(ram)
	var hits := ram.hits
	var farthest := ram.global_position.x / T
	await _stand_on_floor(160.0)
	for i in ticks(10.0):
		await physics_frames(1)
		farthest = maxf(farthest, ram.global_position.x / T)
		if ram.state_name() == &"IDLE" and not ram.away_from_home():
			break
	check(ram.facing == -1 and ram.global_position.distance_to(RAM_HOME) < 8.0, "after a charge it walks home past a player toward the spikes and faces the cactus again (facing %d at %.1f)" % [ram.facing, ram.global_position.x / T])
	for x in [152.0, 158.0, 164.0, SPIKE_STRIP_LEFT - 1.7]:
		await _stand_on_floor(x)
		var calm := true
		for i in ticks(2.0):
			await physics_frames(1)
			calm = calm and ram.state_name() == &"IDLE"
			farthest = maxf(farthest, ram.global_position.x / T)
		check(calm, "it never stirs for a player at %.1f, between it and the spikes" % x)
	check(ram.hits == hits and farthest < RAM_HOME.x / T + 1.0 and deaths == 0, "nobody is charged toward the spikes (%d hits, farthest %.1f, %d deaths)" % [ram.hits - hits, farthest, deaths])
	await finish()


func test_backing_away_toward_the_cactus_never_throws_you_off_the_floor_or_over_it() -> void:
	await begin(LEVEL)
	for stop_x in [140.0, 132.0, 127.5, 125.5, 124.7, 120.0]:
		var ram := _ram()
		await _stand_on_floor(146.0)
		check(await until(func() -> bool: return ram.state_name() == &"WINDUP", 30), "it paws at a player in front of it")
		hold(-1)
		await until(func() -> bool: return cell().x <= stop_x, 180)
		hold(0)
		var nearest := INF
		var lowest := -INF
		var leftmost := INF
		for i in ticks(6.0):
			await physics_frames(1)
			ram = _ram()
			nearest = minf(nearest, cell().x)
			lowest = maxf(lowest, player().global_position.y / T)
			leftmost = minf(leftmost, ram.global_position.x / T)
		check(deaths == 0 and lowest < FLOOR_ROW + 0.5 and nearest > 109.0, "backing off to %.1f, every throw lands alive on the floor or the cactus, never over it (nearest %.1f, lowest %.1f, %d deaths)" % [stop_x, nearest, lowest, deaths])
		check(leftmost > 111.0, "even a second charge stops at the cactus (%.1f)" % leftmost)
		await die_and_respawn()
	await finish()


func test_a_death_puts_the_floor_ram_back_home() -> void:
	await begin(LEVEL)
	var ram := _ram()
	await _stand_on_floor(147.6)
	await until(func() -> bool: return ram.is_charging(), 120)
	await die_and_respawn()
	var again := _ram()
	check(again != null and again.global_position.distance_to(RAM_HOME) < 1.0, "the ram is back at its spot (%s)" % (again.global_position / T if again != null else Vector2.INF))
	check(again != null and again.facing == -1 and again.state_name() == &"IDLE", "facing the cactus and calm")
	check(again != null and is_equal_approx(again.sight_range, 96.0) and is_equal_approx(again.charge_distance, 280.0) and not again.sees_behind and again.one_way, "with its short sight, short charge and one way")
	await finish()
