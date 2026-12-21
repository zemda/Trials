extends "res://tests/routes/level15_moves.gd"
## Level 15 "Belfry"


const ISLAND_DELAY := 30
const ISLAND_GLIDE := 0
const NAVE_DELAYS: Array[int] = [100, 69, 33]
const ROPE_RELEASES: Array[Vector2] = [Vector2(60, -1), Vector2(45, -1), Vector2(60, -1), Vector2(60, 4), Vector2(60, -1)]


func _init() -> void:
	super("res://levels/level15/Level15.tscn")
	leg("shrine vault", _vault)
	leg("ferris shaft", _ferris_shaft, Vector2(62.5, 59))
	leg("gear stair", _gear_stair, Vector2(117, 38))
	leg("bell floors", _bell_floors, Vector2(212, 26))
	leg("bell ropes", _bell_ropes, Vector2(244, 80))
	leg("clapper islands", _clapper_islands, Vector2(313, 80))
	leg("striking hour", _striking_hour, Vector2(415, 80))
	leg("nave", _nave, Vector2(496, 91))
	leg("great bell", _great_bell, Vector2(570, 106))


## a respawn skips the shrine, which the player has long passed
func respawn_at(index: int) -> void:
	await super(index)
	if index > 0:
		player().abilities.grant(AbilityCatalog.flag(PlayerAbilities.RECALL))


func _bell_floors() -> bool:
	return await play_bell_floors() and await walk_to_the_checkpoint()


func _vault() -> bool:
	return await play_vault(23.5, 51.0) and await run_on_to_the_checkpoint(1)


func _ferris_shaft() -> bool:
	return await play_ferris_shaft() and await walk_to_the_checkpoint()


func play_ferris_shaft(k1_wait := 0, k4_wait := 0) -> bool:
	var k1: Cog = nearest("Cog", Vector2(75, 54))
	var k2: Cog = nearest("Cog", Vector2(83, 48))
	var k3: Cog = nearest("Cog", Vector2(91, 42))
	var k4: Cog = nearest("Cog", Vector2(97, 34))
	var apex := Rect2(-1.5, -5, 3, 1.5)
	var left := Rect2(-3.2, 1.6, 1.0, 1.0)
	return await stand_at(69.5) \
			and await wait_for_spot(k1, Rect2(-3.0, 2.6, 1.0, 1.0)) and await after(k1_wait) and await leap(k1, 72, 79) \
			and await ride_until(k1, apex) and await wait_for_spot(k2, left) and await leap(k2, 77, 82) \
			and await ride_until(k2, apex) and await wait_for_spot(k3, left) and await leap(k3, 85, 90) \
			and await ride_until(k3, apex) and await wait_for_spot(k4, Rect2(-4.2, 0.3, 1.0, 1.4)) and await after(k4_wait) and await leap(k4, 92, 96) \
			and await leap(null, 106, 117, true, true)


func _gear_stair() -> bool:
	return await play_gear_stair() and await walk_to_the_checkpoint()


func play_gear_stair(lift_delay := 0) -> bool:
	var k1: Cog = nearest("Cog", Vector2(128, 39))
	var k2: Cog = nearest("Cog", Vector2(143, 36))
	var k3: Cog = nearest("Cog", Vector2(169, 33))
	var k4: Cog = nearest("Cog", Vector2(184, 30))
	var crusher_a: Crusher = nearest("Crusher", Vector2(153, 25))
	var crusher_b: Crusher = nearest("Crusher", Vector2(207, 20))
	return await stand_at(122.5) \
			and await leap(k1, 126, 131) \
			and await stand_at(130.0) \
			and await after_lift(crusher_a, lift_delay) \
			and await leap(k2, 138, 146, true) \
			and await leap(null, 153, 156, true, true) \
			and await leap(k3, 166, 172, true) \
			and await leap(k4, 181, 187, true) \
			and await after_lift(crusher_b, lift_delay) \
			and await leap(null, 201, 205, true, true) \
			and await pass_under(crusher_b, 205, 212)


func _bell_ropes() -> bool:
	return await play_ropes(ROPE_RELEASES, 0.0) and await walk_to_the_checkpoint()


func _clapper_islands() -> bool:
	return await play_islands(ISLAND_DELAY, ISLAND_GLIDE) and await walk_to_the_checkpoint()


func _striking_hour() -> bool:
	return await play_striking_hour() and await run_on_to_the_checkpoint(1)


func _nave() -> bool:
	return await play_nave(NAVE_DELAYS) and await walk_to_the_checkpoint()


func play_nave(delays: Array[int]) -> bool:
	var launches: Array[float] = [508.0, 529.0, 551.0]
	var landings: Array[Vector2] = [Vector2(526, 529), Vector2(548, 551), Vector2(568, 572)]
	var saws: Array[float] = [514.0, 535.0, 557.0]
	for i in 3:
		var saw: RailSaw = nearest("RailSaw", Vector2(saws[i], 90))
		if not await nave_glide(launches[i], saw, delays[i], landings[i].x, landings[i].y):
			return false
	return true


func after(ticks: int) -> bool:
	await wait(ticks)
	return true


func _great_bell() -> bool:
	return await play_great_bell()


func play_great_bell(entry_delay := 24, slam_delay := 0, recall_delay := 0, recalling := true) -> bool:
	var bell: Pendulum = nearest("Pendulum", Vector2(593, 90))
	var k: Cog = nearest("Cog", Vector2(609, 97))
	return await wait_for_clapper(bell, 1, entry_delay) and await stand_at(604.0) \
			and await wait_for_spot(k, Rect2(-3.0, 5.2, 1.5, 1.0)) and await board(k) \
			and await ride_until(k, Rect2(-1.5, -6.5, 3, 1.5)) and await leap(null, 586, 599, true) \
			and await wait_for_clapper(bell, -1, slam_delay) and await drop_onto_plate() \
			and await run_through_gate(recall_delay, recalling)


func drop_onto_plate() -> bool:
	hold(1)
	await until(func() -> bool: return not player().is_on_floor(), 60)
	hold(0)
	await slam_down()
	return await until(func() -> bool: return player().is_on_floor(), 240) or fail("never landed on the plate")


func run_through_gate(delay := 0, recalling := true) -> bool:
	await wait(delay)
	if recalling:
		recall()
	hold(-1)
	return await until(func() -> bool: return level.is_completed(), 600) or fail("never reached the exit")


