extends "res://tests/routes/level15_moves.gd"
## Level 15 "Belfry"


const ISLAND_DELAY := 30
const ISLAND_GLIDE := 0
const NAVE_DELAYS: Array[int] = [100, 69, 33]
const ROPE_RELEASES: Array[Vector2] = [Vector2(60, -1), Vector2(45, -1), Vector2(60, -1), Vector2(60, 4), Vector2(60, -1)]

## the rooms past the grille, key by key
const CHIMNEY := """
RZ | y<82 | 300; L | g | 60"""
const WEIGHTS := """
R | x>608.5; - | b36; RJ | x>612 | 60; - | g | 60; - | y<69 | 200; LJ | t24; L | x<600.2 | 200; - | b32;
LJ | t13; L | x<598.4 | 60; - | g | 60; - | y<59.5; L | x<594.4; LJ | t18; L | x<586 | 60; - | g; J | t14;
S | g | 60; - | b95 | 200; R | x>587.4; RJ | x>604.6 | 120; R | x>606 g | 60; J | t14; S | g | 60; - | t8;
L | x<604.6; LJ | t18; L | x<598; - | g; - | b126; L | x<593.6; LJ | t18; L | x<588 g | 60; L | x<580"""
const GOING_TRAIN := """
L | x<560.7; LJ | t6; L | x<556; - | g | 90; - | x<545.2; R | air; - | t4; S | g | 60; - | t4; C | t5; - | g;
- | y>63.2 | 400; L | air; L | t2; S | g | 60; - | t5; C | t5; - | g; R | t3; - | x>546.9 y>65 | 400; L | air;
L | t2; S | g | 60; - | t5; C | t5; - | g; - | x<541 y<51 | 500; LJ | t10; L | x<533.8; L | x<526"""
const DRUMS := """
- | b105 | 200; L | x<522.6 | 60; LJ | t12; L | t18; LJ | t8; L | g; LJ | t12; L | t18; LJ | t8; L | g; L | x<500;
- | b17 | 200; L | x<498; LJ | t6; L | x<479.5 | 120;
- | t5"""
const PLUMB_LINE := """
L | x<475; LJ | t16; L | x<471 g; LJ | t16; L | x<467 g; LJ | t16; L | x<462 g; L | x<458.8; - | b85 | 200;
L | x<457.4; - | t3; S | g | 60; - | t3; C | t5; R | x>461 | 60; L | x<458.2; LJ | x<451 | 60; L | x<447;
L | x<445.4; - | t3; S | g | 60; - | t3; C | t5; R | x>449 | 60; L | x<446.2; LJ | x<439 | 60; L | x<435;
- | b35 | 200; L | x<433.4; - | t3; S | g | 60; - | t3; C | t5; R | x>437 | 60; L | x<434.2; LJ | x<427 | 60;
L | x<420"""
const STRUCK_HOURS := """
L | x<417 | 120; - | b124; L | x<411.8; - | b170; J | t24; - | g; - | b50; J | t24; - | g; - | b110; J | t24;
- | g; - | b170; J | t24; - | g; - | b44; J | t12; - | t1; JD | t12; - | g; - | b110; J | t24; - | g; - | b170;
J | t24; - | g; L | x<402"""
const CHAIN := """
- | pa>4.2 pa<5 | 70; L | x<393; - | g; L | x<388; - | rl<5.2 | 60; L | x<380.6; - | rl<5 | 60; L | x<371.7;
- | t23; C | t5; - | y>26 | 60; L | x<366; LJ | t18; L | x<362.6; - | rl>7.5 | 90; J | y<22 | 40;
LJ | x<360 | 40; L | x<356; - | pb<5.6 | 60; L | x<354.7; - | t4; L | air | 60; RH | t8; H | y>42 | 200;
- | g | 60; - | pa>5.2 | 60; L | x<341.6 | 100; - | pa>3.4 | 60; LZ | y<30 | 200; LJD | t9; LZ | y<10.4 | 200;
R | g | 60; RF | x>390.6 | 400; - | t13; C | t5; - | t4; J | y<7 | 40; RJ | t12; R | g | 60"""
const TWO_BELLS := """
R | x>405.2 | 200; - | b56 | 200; R | x>441.1 | 200; - | t1; C | t5; L | x<428.4 | 40; - | y>30 | 120"""
const TOWERS := """
R | x>443.6; - | g; - | t20; J | t22; JD | t11; - | fall; - | t2; S | g | 60; - | t24; C | t5; JD | t11;
RJ | x>446.6 | 60; R | x>450; R | x>460.6; - | g; - | t20; J | t22; JD | t11; - | fall; S | g | 60; - | t30;
C | t5; JD | t11; - | fall; S | g | 60; - | t20; C | t5; JD | t11; RJ | x>463.6 | 60; R | x>467 | 60"""
const STRIKING_TRAIN := """
R | x>469.6; RJ | t6; R | x>475 | 60; - | g | 60; L | x<474.9 | 60; S | g | 60; - | t3; C | t5; - | t30;
- | t60; - | t60; - | t60; - | t30; R | x>495.8 | 60; - | t60; - | t60; RJ | x>511.4 | 90; - | g | 60;
R | x>513.6 | 60; S | g | 60; - | t3; C | t5; R | x>516.4 | 60"""
const BLADE := """
- | pb>27 | 200; R | pb<5 | 200; L | t62 | 70; C | t5; R | pb<5 | 200; L | t62 | 70; C | t5; R | x>548.6 | 200;
- | pb<5 | 200; L | t60 | 70; C | t5; R | x>551.2 | 60; - | y>17 | 60; R | x>554.4 | 60; - | pb>27 | 200;
L | pb<5 | 200; R | t62 | 70; C | t5; L | x<541.9 | 60; LJ | t16; L | pb<5.4 | 200; R | x>536.4 | 60; RJ | t18;
R | t22 | 60; C | t5; L | x<527.2 | 60; - | pb<5 | 200; R | t47 | 60; C | t5; L | x<525.6 | 60; - | y>19 | 60;
S | g | 60; L | x<521.5 | 60; - | pb>27 | 200; R | pb<5 | 200; L | t62 | 70; C | t5; R | pb<5 | 200;
L | t62 | 70; C | t5; R | x>551.4 | 200; - | pb<4.6 | 200; L | x<542.5 | 70; L | t6; C | t5; R | x>560.6 | 90"""
const DIAL := """
- | ha>46 ha<52 | 200; R | x>566 | 60; RQ | x>592.6 | 300; - | g | 60; J | t12; S | g | 60; - | t2;
- | ha>42 ha<50 | 200; L | x<592 | 60; LJ | t18; L | g | 60; LQA | x<576 | 240; LA | x<570.4 | 240; S | g | 40;
- | ha>50 | 200; L | y>14.4 | 60; LD | t3; L | x<560.4 | 120; - | g | 60; J | t12; S | g | 60; - | t3;
- | ha>30 ha<36 | 200; R | x>562.4 | 60; - | g | 60; - | ha>46 | 100; R | x>575.8 | 100; - | y>84 | 200;
L | x<576 | 60"""


func _init() -> void:
	super("res://levels/level15/Level15.tscn")
	leg("shrine to the bell floors", _tower)
	leg("bell ropes, clapper islands", _ropes_and_islands, Vector2(244, 80))
	leg("striking hour to the grille", _hour_to_the_grille, Vector2(415, 80))
	new_leg("weights, going train, drums", _clockwork, Vector2(582, 88))
	new_leg("plumb line to the two bells", _ringing, Vector2(478, 49))
	new_leg("towers to the blade", _blades, Vector2(431, 31))
	new_leg("behind the dial", _behind_the_dial, Vector2(561, 27))


## a respawn skips the shrine, which the player has long passed
func respawn_at(index: int) -> void:
	await super(index)
	if index > 0:
		player().abilities.grant(AbilityCatalog.flag(PlayerAbilities.RECALL))


func _tower() -> bool:
	return await play_vault(23.5, 51.0) and await walk_on_to(62.5) \
			and await play_ferris_shaft() and await walk_on_to(117.0) \
			and await play_gear_stair() and await walk_on_to(212.0) \
			and await play_bell_floors() and await walk_to_the_checkpoint()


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


func _ropes_and_islands() -> bool:
	return await play_ropes(ROPE_RELEASES, 0.0) and await walk_on_to(313.0) \
			and await play_islands(ISLAND_DELAY, ISLAND_GLIDE) and await walk_to_the_checkpoint()


func _hour_to_the_grille() -> bool:
	return await play_striking_hour() and await walk_on_to(496.0) \
			and await play_nave(NAVE_DELAYS) and await walk_on_to(570.0) \
			and await play_great_bell()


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
	if not await until(next_checkpoint_taken, 600):
		return fail("never reached the flag")
	await stop()
	return true




func _clockwork() -> bool:
	return await play_room(Vector2(582, 87.9), 0, CHIMNEY) and await play_room(Vector2(586, 82), 100, WEIGHTS) \
			and await play_room(Vector2(563, 42), 0, GOING_TRAIN) and await play_room(Vector2(527, 50), 100, DRUMS) \
			and await walk_to_the_checkpoint()


func _ringing() -> bool:
	return await play_room(Vector2(477, 50), 0, PLUMB_LINE) and await play_room(Vector2(420, 42), 100, STRUCK_HOURS) \
			and await play_room(Vector2(397.9, 18), 0, CHAIN, 60, &"chain") and await play_room(Vector2(386, 6), 0, TWO_BELLS) \
			and await walk_to_the_checkpoint()


func _blades() -> bool:
	return await play_room(Vector2(426, 30), 0, TOWERS) and await play_room(Vector2(468, 10), 110, STRIKING_TRAIN, 480) \
			and await play_room(Vector2(519.4, 9), 0, BLADE, 180, &"tunnels") and await walk_to_the_checkpoint()


func _behind_the_dial() -> bool:
	if not await play_room(Vector2(561, 27), 0, DIAL):
		return false
	hold(-1)
	return await until(func() -> bool: return level.is_completed(), 600) or level.is_completed() or fail("never reached the exit")
