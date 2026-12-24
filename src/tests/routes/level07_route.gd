extends LevelRoute
## Level 7 "Works"

const SHAFT_HOPS := [[1, 244.3, 39, 246.0, 248.0], [-1, 246.2, 36, 242.0, 244.5], [1, 243.8, 33, 246.0, 248.0],
		[-1, 246.2, 30, 242.0, 244.5], [1, 243.8, 27, 246.0, 248.0], [-1, 246.2, 26, 232.0, 241.0]]
const SURFACE_HOPS := [[-1, 200.5, 23, 196.0, 199.0], [1, 198.3, 20, 202.0, 205.0], [-1, 202.2, 17, 196.0, 199.0],
		[1, 198.3, 14, 202.0, 205.0], [-1, 202.2, 11, 196.0, 199.0], [1, 198.3, 8, 202.0, 215.0]]

var step_slack := -1
var stun_slack := -1
var ferry_margin := -1
var door_margin := -1
var gate_early := -1
var gate_late := -1
var echo_gap := INF
var _crusher_log := {}
## top left cell of the room being played, the rooms past the old roof count from it
var _o := Vector2.ZERO


func _init() -> void:
	super("res://levels/level07/Level07.tscn")
	leg("step to relay", _step_to_relay)
	leg("fuse to the timetable", _fuse_to_the_timetable, Vector2(204.5, 42))
	new_leg("bait to the hammer stair", _bait_to_the_hammer_stair, Vector2(272.5, 74))
	new_leg("bombers to the tail", _bombers_to_the_tail, Vector2(557.5, 80))
	new_leg("shots to the beast", _shots_to_the_beast, Vector2(861.5, 53))
	new_leg("door and stables", _door_and_stables, Vector2(811.5, 28))
	new_leg("the whole machine", _the_whole_machine, Vector2(634.5, 64))


func walk_on_to(cell_x: float) -> bool:
	return await stand_at(cell_x, 240)


func _step_to_relay() -> bool:
	return await play_step() and await walk_on_to(60.5) and await play_weigh_in() \
			and await walk_on_to(48.5) and await play_ferry() and await walk_on_to(102.5) and await play_shrine() \
			and await play_two_at_once() and await walk_on_to(155.5) and await play_relay() and await run_on_to_the_checkpoint(1)


func _fuse_to_the_timetable() -> bool:
	return await play_fuse() and await walk_on_to(243.5) and await play_shaft() and await walk_on_to(236.5) \
			and await play_pen() and await play_surface() and await _mill() and await _meet() and await _plan() \
			and await _room("bench", 1.0, 9) and await until_taken()


func _bait_to_the_hammer_stair() -> bool:
	return await _bench() and await _port() and await _lay() and await _three() and await _lift() \
			and await _room("fuses", -2.0, 11) and await until_taken()


func _bombers_to_the_tail() -> bool:
	return await _fuses() and await _hurdles() and await _alarm() and await _step_up() and await _snake() \
			and await _room("shots", -4.5, 10) and await until_taken()


func _shots_to_the_beast() -> bool:
	return await _shots() and await _flip() and await _anvil() and await _yard() and await _track() \
			and await _room("foot", 58.0, 9) and await until_taken()


func _door_and_stables() -> bool:
	return await _foot() and await _watch() and await _along() and await _stable() \
			and await _room("tower", _tower_x(1, 0.6), 57) and await until_taken()


func _the_whole_machine() -> bool:
	return await _tower() and await _out()


func ram_near(near: Vector2) -> Ram:
	return nearest("Ram", near) as Ram


func gate_of(channel: String) -> SwitchBarrier:
	for gate: SwitchBarrier in all_of("SwitchBarrier"):
		if gate.channel == channel:
			return gate
	return null


func plates_of(channel: String) -> Array[Node]:
	var plates := all_of("SwitchPlate").filter(func(plate: Node) -> bool: return plate.channel == channel)
	plates.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.x < b.global_position.x)
	return plates


func plate_of(channel: String) -> SwitchPlate:
	return plates_of(channel)[0] as SwitchPlate


func target_of(channel: String) -> SwitchTarget:
	for target: SwitchTarget in all_of("SwitchTarget"):
		if target.channel == channel:
			return target
	return null


func gate_gap(gate: SwitchBarrier) -> float:
	return gate.tiles * T - gate.length_px()


func crusher_near(near: Vector2) -> Crusher:
	return nearest("Crusher", near) as Crusher


func bomber() -> Assasin:
	for enemy: Assasin in all_of("Assasin"):
		if not enemy.is_queued_for_deletion():
			return enemy
	return null


func body_rect() -> Rect2:
	var collision := player().get_node("CollisionShape2D") as CollisionShape2D
	return collision.global_transform * collision.shape.get_rect()


func facing_the_hall(ram: Ram) -> bool:
	return ram.state_name() == &"WINDUP"


## pace toward a spot at the speed that gets there, no faster
func pace_toward(target_x: float) -> void:
	var wanted := clampf((target_x - player().global_position.x) * 10.0, -220.0, 220.0)
	var speed := player().velocity.x
	hold(1 if speed < wanted - 8.0 else (-1 if speed > wanted + 8.0 else 0))


func settle_at(cell_x: float, max_frames := 240) -> bool:
	var settled := func() -> bool:
		pace_toward(cell_x * T)
		return absf(player().global_position.x - cell_x * T) < 2.0 and absf(player().velocity.x) < 10.0
	var reached := await until(settled, max_frames)
	hold(0)
	return reached


## walk in small steps so the speed stays low
func inch(done: Callable, max_frames: int, direction := 1) -> bool:
	for i in max_frames:
		if done.call():
			break
		hold(direction if i % 4 < 2 else 0)
		await step()
		if deaths > 0:
			break
	hold(0)
	return done.call()


func leap(direction: int, takeoff_x: float, row: float, min_x: float, max_x: float) -> bool:
	if not await run_and_jump_at(takeoff_x, direction, 120):
		return false
	hold(direction)
	var landed := await until_landed(row, min_x, max_x, 90)
	hold(0)
	return landed


func jump_the_charge(ram: Ram, lead := 100.0, max_frames := 300) -> bool:
	var coming := func() -> bool:
		if not ram.is_charging():
			return false
		var head: float = ram.global_position.x + ram.charge_direction * Ram.HALF_WIDTH
		return (player().global_position.x - head) * ram.charge_direction < lead
	if not await until(coming, max_frames):
		return fail("the ram does not charge at the player (%s)" % ram.state_name())
	await jump()
	var hits: int = ram.hits
	var passed := func() -> bool:
		return (ram.global_position.x - player().global_position.x) * ram.charge_direction > Ram.HALF_WIDTH + 8.0
	if not await until(passed, 120):
		return fail("the charge does not pass under the player")
	return ram.hits == hits or fail("the jump does not clear the charge")


func hop_onto(ram: Ram, gap := 26.0, max_frames := 90) -> bool:
	var side := signf(player().global_position.x - ram.global_position.x)
	if side == 0.0:
		side = -1.0
	var spot := ram.global_position.x + side * gap
	var stand := func() -> bool:
		pace_toward(spot)
		return absf(player().global_position.x - spot) < 2.0 and absf(player().velocity.x) < 10.0
	if not player().is_on_floor() or not await until(stand, 240):
		return fail("stand beside the ram")
	await stop(2)
	hold(-int(side))
	await jump()
	var held := [0]
	var on_back := func() -> bool:
		held[0] += 1
		if held[0] >= 16:
			hold(0)
		return ram.carries(player())
	if not await until(on_back, max_frames):
		return fail("hop onto the ram's back (%s)" % ram.state_name())
	hold(0)
	return true


func short_hop_onto(ram: Ram, max_frames := 40) -> bool:
	var toward := 1 if ram.global_position.x > player().global_position.x else -1
	hold(toward)
	await jump()
	var held := [0]
	var on_back := func() -> bool:
		held[0] += 1
		if held[0] == 5:
			release("move_up")
		if (ram.global_position.x - player().global_position.x) * toward < 8.0:
			hold(0)
		return ram.carries(player())
	var landed := await until(on_back, max_frames)
	hold(0)
	return landed


func climb_the_ram(ram: Ram, direction: int, row: float, min_x: float, max_x: float) -> bool:
	if not await hop_onto(ram):
		return false
	await stop(4)
	hold(direction)
	await jump()
	return await until_landed(row, min_x, max_x, 120)


## walk to the ram's nose, step off in front of it and hop back on while it paws the floor
func provoke_and_ride(ram: Ram) -> bool:
	var nose := ram.global_position.x + Ram.HALF_WIDTH
	for i in 12:
		if player().global_position.x >= nose - 6.0:
			break
		hold(1)
		await wait(4)
		hold(0)
		await wait(4)
	if not await inch(func() -> bool: return player().global_position.x >= nose + 4.0, 120):
		return fail("inch to the ram's nose")
	if not await inch(func() -> bool: return not ram.carries(player()), 30):
		return fail("step off the nose")
	if not await until(func() -> bool: return player().is_on_floor(), 60):
		return fail("land in front of the ram")
	if not await until(func() -> bool: return facing_the_hall(ram), 30):
		return fail("the ram does not paw at the player in front (%s)" % ram.state_name())
	if not await short_hop_onto(ram):
		return fail("hop back on during the wind-up (%s)" % ram.state_name())
	return facing_the_hall(ram) or fail("back on before the charge (%s)" % ram.state_name())


func watch_crushers(crushers: Array, head_y: float) -> Callable:
	_crusher_log = {}
	for crusher: Crusher in crushers:
		_crusher_log[crusher] = {"low_before": -1, "enter": -1, "leave": -1, "low_after": -1, "hit": false}
	return func() -> bool:
		var frame := Engine.get_physics_frames()
		for crusher: Crusher in _crusher_log:
			var seen: Dictionary = _crusher_log[crusher]
			var face := crusher.face_point()
			var low := face.y > head_y
			var over := absf(player().global_position.x - face.x) < crusher.pixel_size().x * 0.5 + 7.0
			if over:
				if seen["enter"] < 0:
					seen["enter"] = frame
				seen["leave"] = frame
				if low:
					seen["hit"] = true
			elif seen["enter"] < 0:
				if low:
					seen["low_before"] = frame
			elif low and seen["low_after"] < 0:
				seen["low_after"] = frame
		return true


func crusher_margin() -> int:
	var margin := 1 << 30
	for seen: Dictionary in _crusher_log.values():
		if seen["hit"] or seen["enter"] < 0 or seen["low_after"] < 0:
			return -1
		margin = mini(margin, mini(seen["enter"] - seen["low_before"], seen["low_after"] - seen["leave"]))
	return margin


func measure_door(gate: SwitchBarrier, max_frames := 400) -> int:
	var passed_at := Engine.get_physics_frames()
	if not await until(func() -> bool: return gate_gap(gate) < 31.0, max_frames):
		return -1
	return Engine.get_physics_frames() - passed_at


func watch_the_echo() -> void:
	var director := level.get_meta(EchoDirector.META) as EchoDirector if level.has_meta(EchoDirector.META) else null
	if director == null:
		return
	var body := body_rect()
	for echo in director.echoes():
		if not echo.is_deadly():
			continue
		var kill: Rect2 = echo.kill_rect()
		var dx := maxf(0.0, maxf(kill.position.x - body.end.x, body.position.x - kill.end.x))
		var dy := maxf(0.0, maxf(kill.position.y - body.end.y, body.position.y - kill.end.y))
		echo_gap = minf(echo_gap, Vector2(dx, dy).length())


## drop into the pen, jump the charge into the ledge, climb the dazed ram onto the ledge
func play_step() -> bool:
	var ram := ram_near(Vector2(8, 15))
	step_slack = -1
	if not await run_to(20.2, 1):
		return fail("step: reach the hole")
	await stop()
	if not await until_landed(16, 17.0, 23.0, 120):
		return fail("step: drop into the pen")
	if not await jump_the_charge(ram):
		return false
	if not await until(func() -> bool: return ram.is_stunned(), 180):
		return fail("step: the ram does not daze itself on the ledge (%s)" % ram.state_name())
	var crashed_at := Engine.get_physics_frames()
	if not await climb_the_ram(ram, 1, 11, 37.0, 46.0):
		return fail("step: climb the ram onto the ledge")
	step_slack = crashed_at + ram.stun_ticks() + 27 - Engine.get_physics_frames()
	return await run_to(50.0, 1)


## drop in, jump the charge, climb the steps back left and run through the door the dazed ram opened
func play_weigh_in() -> bool:
	var ram := ram_near(Vector2(66, 21))
	var door := gate_of("weigh")
	door_margin = -1
	if not await run_to(78.2, 1):
		return fail("weigh-in: reach the hole")
	await stop()
	if not await until_landed(22, 74.0, 82.0, 120):
		return fail("weigh-in: drop into the hall")
	if not await jump_the_charge(ram):
		return false
	if not await until_landed(22, 60.0, 85.0, 120):
		return fail("weigh-in: land after the charge")
	if not await run_and_jump_at(60.6, -1) or not await until_landed(19, 55.5, 59.0, 120):
		return fail("weigh-in: up the first step")
	if not await run_and_jump_at(57.0, -1) or not await until_landed(16, 51.5, 56.0, 120):
		return fail("weigh-in: up the second step")
	if not await until(func() -> bool: return gate_gap(door) >= 32.0, 300):
		return fail("weigh-in: the dazed ram does not open the door (%s, gap %.0f)" % [ram.state_name(), gate_gap(door)])
	if not await run_to(50.4, -1, 120):
		return fail("weigh-in: through the door")
	var passed_at := Engine.get_physics_frames()
	hold(-1)
	await until(func() -> bool: return gate_gap(door) < 31.0, 400)
	door_margin = Engine.get_physics_frames() - passed_at
	if not await until_landed(44, 46.0, 49.0, 200):
		return fail("weigh-in: down the shaft")
	return true


## ride the blind ram under the crushers, step off in front of it, hop back on and ride it into the sill
func play_ferry() -> bool:
	var ram := ram_near(Vector2(56, 43))
	var first := crusher_near(Vector2(67, 37))
	ferry_margin = -1
	if not await run_to(52.0, 1):
		return fail("ferry: walk up behind the ram")
	if not await hop_onto(ram):
		return fail("ferry: climb onto the ram from behind")
	await stop(4)
	if ram.state_name() != &"IDLE":
		return fail("ferry: the blind ram does not ignore a rider (%s)" % ram.state_name())
	var nose := ram.global_position.x + Ram.HALF_WIDTH
	if not await inch(func() -> bool: return player().global_position.x >= nose + 4.0, 120):
		return fail("ferry: inch to the ram's nose")
	var winding_up := func() -> bool:
		return first.state == Crusher.State.WARN and first.state_ticks() == first.warn_ticks() - 14
	if not await until(winding_up, 400):
		return fail("ferry: the first crusher does not wind up")
	if not await inch(func() -> bool: return not ram.carries(player()), 30):
		return fail("ferry: step off the nose")
	if not await until(func() -> bool: return player().is_on_floor(), 60):
		return fail("ferry: land in front of the ram")
	if not await until(func() -> bool: return facing_the_hall(ram), 30):
		return fail("ferry: the ram does not paw at the player in front (%s)" % ram.state_name())
	if not await short_hop_onto(ram):
		return fail("ferry: hop back on during the wind-up")
	if not facing_the_hall(ram):
		return fail("ferry: back on before the charge")
	var crushers := all_of("Crusher").filter(func(node: Node2D) -> bool:
		return absf(node.global_position.y - 36.0 * T) < 3.0 * T and node.global_position.x > 60.0 * T and node.global_position.x < 90.0 * T)
	var watch := watch_crushers(crushers, 44.0 * T - 71.0)
	var ride_over := func() -> bool: return watch.call() and (ram.is_stunned() or ram.is_dead())
	if not await until(ride_over, 200):
		return fail("ferry: the ride does not end at the sill (%s)" % ram.state_name())
	if not ram.is_stunned():
		return fail("ferry: the ram does not survive the crushers (%s)" % ram.state_name())
	hold(1)
	if not await until(func() -> bool: return watch.call() and landed_on(42, 90.0, 99.0), 120):
		return fail("ferry: step onto the sill")
	await until(func() -> bool: return watch.call() and crusher_margin() >= 0, 150)
	ferry_margin = crusher_margin()
	return true


## stand on the plate until the echo takes over, then run through the door it holds
func play_shrine(stand := 1.0) -> bool:
	var plate := plate_of("shrine")
	var door := gate_of("shrine")
	door_margin = -1
	if not await settle_at(110.5):
		return fail("shrine: stand on the plate")
	if not plate.is_on():
		return fail("shrine: the plate is not down under the player")
	await wait(ticks(stand))
	if not await run_to(126.5, 1, 240):
		return fail("shrine: through the door the echo holds (gap %.0f)" % gate_gap(door))
	door_margin = await measure_door(door)
	return await run_to(130.0, 1) or fail("shrine: past the ward")


## stand on the first plate, jump to the second and run through the door while the echo holds the first
func play_two_at_once(stand := 0.6) -> bool:
	var door := gate_of("pair")
	door_margin = -1
	if not await settle_at(137.5):
		return fail("two at once: stand on the first plate")
	await wait(ticks(stand))
	if not await run_and_jump_at(139.4, 1) or not await until_landed(42, 148.5, 150.0, 90):
		return fail("two at once: land on the second plate")
	if not await until(func() -> bool: return gate_gap(door) >= 32.0, 120):
		return fail("two at once: both plates do not open the door (gap %.0f)" % gate_gap(door))
	var open_at := Engine.get_physics_frames()
	var first := plates_of("pair")[0] as SwitchPlate
	if not await run_to(151.5, 1, 60):
		return fail("two at once: through the door")
	await until(func() -> bool: return not first.is_on(), 200)
	door_margin = Engine.get_physics_frames() - open_at
	return await run_to(155.0, 1) or fail("two at once: past the ward")


## step on the plate, ride the ram down the lane so the echo holds the gate open and get off at the sill
func play_relay(stand := 2.0) -> bool:
	var ram := ram_near(Vector2(166, 43))
	var plate := plate_of("relay")
	var gate := gate_of("relay")
	gate_early = -1
	gate_late = -1
	if not await run_to(159.3, 1):
		return fail("relay: walk into the hall")
	hold(0)
	if not await until_landed(44, 159.0, 165.0, 90):
		return fail("relay: drop to the floor")
	if not await settle_at(164.5):
		return fail("relay: stand on the plate")
	if not plate.is_on():
		return fail("relay: the plate is not down")
	await wait(ticks(stand))
	if not await hop_onto(ram, 32.0):
		return false
	await stop(4)
	if not await provoke_and_ride(ram):
		return false
	var clear := [-1, -1, -1]
	var watch := func() -> bool:
		var frame := Engine.get_physics_frames()
		if clear[0] < 0 and gate.length_px() <= 25.0:
			clear[0] = frame
		if clear[1] < 0 and player().global_position.x + 7.0 >= 190.0 * T:
			clear[1] = frame
		if clear[2] < 0 and clear[1] >= 0 and not plate.is_on():
			clear[2] = frame
		return ram.is_stunned() or ram.is_dead() or (clear[2] >= 0 and clear[1] >= 0)
	if not await until(watch, 300):
		return fail("relay: ride down the lane (%s, gate %.0f)" % [ram.state_name(), gate.length_px()])
	if clear[1] < 0:
		return fail("relay: the ram stops before the gate (%s, gate %.0f)" % [ram.state_name(), gate.length_px()])
	gate_early = clear[1] - clear[0]
	if clear[2] < 0:
		await until(func() -> bool: return not plate.is_on(), 300)
		clear[2] = Engine.get_physics_frames()
	gate_late = clear[2] + 12 - clear[1]
	if not await until(func() -> bool: return ram.is_stunned() or ram.is_dead(), 200):
		return fail("relay: the ride does not end at the sill (%s)" % ram.state_name())
	if not ram.is_stunned():
		return fail("relay: the ram does not crash into the sill (%s)" % ram.state_name())
	hold(1)
	return await until_landed(42, 200.0, 205.0, 120) or fail("relay: step onto the sill")


## hop over the pillar, let the bomber blow the bricked target from behind it, run the pits to the timed door
func play_fuse() -> bool:
	var bomb := bomber()
	var target := target_of("fuse")
	var door := gate_of("fuse")
	door_margin = -1
	if not await run_and_jump_at(206.0, 1) or not await until_landed(42, 208.0, 214.0, 90):
		return fail("fuse: over the pillar")
	if not await run_to(212.5, 1, 120):
		return fail("fuse: walk up to the bomber")
	if not await until(func() -> bool: return bomb.vision.sees_player, 120):
		return fail("fuse: the bomber does not see the player")
	if not await settle_at(208.6):
		return fail("fuse: back against the pillar")
	if not await until(func() -> bool: return target.is_on() or deaths > 0, 600):
		return fail("fuse: the blast does not trip the bricked target")
	await until(func() -> bool: return not player()._is_in_knockback and player().is_on_floor(), 60)
	if cell().x <= 207.5:
		return fail("fuse: the blast does not leave the player behind the pillar")
	if not await run_and_jump_at(212.8, 1) or not await until_landed(42, 218.0, 228.0, 90):
		return fail("fuse: over the first pit")
	if not await run_and_jump_at(226.6, 1) or not await until_landed(42, 232.0, 241.0, 90):
		return fail("fuse: over the second pit")
	if not await run_to(242.5, 1, 120):
		return fail("fuse: through the timed door (gap %.0f)" % gate_gap(door))
	await stop()
	door_margin = await measure_door(door)
	return true


## zigzag up the shaft ledge by ledge until the last ledge takes the checkpoint
func play_shaft() -> bool:
	for hop: Array in SHAFT_HOPS:
		if not await leap(hop[0], hop[1], hop[2], hop[3], hop[4]):
			return fail("shaft: onto the ledge at row %d" % hop[2])
	return true


## zigzag up to the surface with the echo one second behind
func play_surface() -> bool:
	echo_gap = INF
	get_tree().physics_frame.connect(watch_the_echo)
	var climbed := true
	for hop: Array in SURFACE_HOPS:
		if not await leap(hop[0], hop[1], hop[2], hop[3], hop[4]):
			climbed = fail("surface: onto the ledge at row %d" % hop[2])
			break
	get_tree().physics_frame.disconnect(watch_the_echo)
	return climbed


## drop into the pen, jump the charge into the wall, wait by the block for the second charge, climb the dazed ram
func play_pen() -> bool:
	var ram := ram_near(Vector2(222, 30))
	var door := gate_of("sun")
	stun_slack = -1
	if not await settle_at(231.95):
		return fail("pen: walk to the end of the entry ledge")
	if not await inch(func() -> bool: return not player().is_on_floor(), 160, -1):
		return fail("pen: step off the entry ledge")
	if not await until_landed(31, 230.0, 232.5, 90):
		return fail("pen: drop to the floor")
	if not await jump_the_charge(ram):
		return false
	if not await until(func() -> bool: return ram.is_stunned(), 120):
		return fail("pen: the ram does not crash into the far wall (%s)" % ram.state_name())
	if not await until_landed(31, 220.0, 241.0, 90):
		return fail("pen: land after the first charge")
	if not await settle_at(214.5, 300):
		return fail("pen: wait by the block")
	if not await jump_the_charge(ram, 100.0, 600):
		return false
	if not await until(func() -> bool: return ram.is_stunned(), 120):
		return fail("pen: the ram does not daze itself on the block (%s)" % ram.state_name())
	var crashed_at := Engine.get_physics_frames()
	if not await until_landed(31, 211.0, 220.0, 90):
		return fail("pen: land behind the dazed ram")
	if not await climb_the_ram(ram, -1, 26, 206.0, 210.0):
		return fail("pen: climb the dazed ram onto the block")
	stun_slack = crashed_at + ram.stun_ticks() + 27 - Engine.get_physics_frames()
	return gate_gap(door) >= 32.0 or fail("pen: the door is not open while the ram is off its plate (gap %.0f)" % gate_gap(door))


# the rooms past the old roof, cells local to the room

const ORIGINS := {"mill": Vector2(250, -8), "meet": Vector2(268, 32), "plan": Vector2(270, 44), "bench": Vector2(274, 65),
		"port": Vector2(340, 53), "lay": Vector2(402, 39), "three": Vector2(458, 72), "lift": Vector2(532, 44),
		"fuses": Vector2(560, 69), "hurdles": Vector2(626, 69), "alarm": Vector2(692, 69), "step": Vector2(792, 66),
		"snake": Vector2(816, 43), "shots": Vector2(866, 43), "flip": Vector2(940, 9), "anvil": Vector2(960, 6),
		"yard": Vector2(884, -8), "track": Vector2(814, 14), "foot": Vector2(752, 19), "watch": Vector2(746, 36),
		"along": Vector2(689, 26), "stable": Vector2(633, 38), "tower": Vector2(577, 7), "out": Vector2.ZERO}


## walks and drops from wherever the last room ended to a standing spot in the named one
func _room(room: String, x: float, row: float) -> bool:
	_o = ORIGINS[room]
	for i in 900:
		if absf(cell().y - _o.y - row) < 1.4 and player().is_on_floor() and absf(cell().x - _o.x - x) < 0.5:
			break
		steer(_o.x + x)
		await step()
		if interrupted():
			return false
	return await _at(x) or fail("walk into %s" % room)


func _go(x: float, direction := 0, frames := 600) -> bool:
	return await run_to(_o.x + x, direction, frames)


func _jump_from(x: float, direction := 0) -> bool:
	return await run_and_jump_at(_o.x + x, direction)


func _land(row: float, a := -INF, b := INF, frames := 240) -> bool:
	return await until_landed(_o.y + row, _o.x + a, _o.x + b, frames) or fail("not on row %s" % row)


func _at(x: float) -> bool:
	return await stand_at(_o.x + x)


func _hop(x: float, row: float) -> bool:
	if not await hop_to(_o.x + x):
		return fail("hop %s" % x)
	return absf(cell().y - _o.y - row) < 0.3 or fail("hop missed row %s" % row)


## falls while steering, no jump
func _drop_toward(x: float) -> void:
	for i in 60:
		steer(_o.x + x)
		await step()
		if player().is_on_floor():
			break
	hold(0)


func _tap_jump(x: float, direction: int, held: int) -> void:
	await _go(x, direction)
	press("move_up")
	await wait(held)
	release("move_up")


func _thing(type: String, x: float, y: float) -> Node2D:
	return nearest(type, _o + Vector2(x, y))


func _gate_open(x: float, y: float, frames := 400) -> bool:
	var gate := _thing("SwitchBarrier", x, y) as SwitchBarrier
	return await until(func() -> bool: return gate.is_open(), frames) or fail("gate %s,%s shut" % [x, y])


func _below(row: float, frames := 200) -> bool:
	return await until(func() -> bool: return cell().y - _o.y > row, frames) or fail("no way down past row %s" % row)


func _on_floor(frames := 90) -> bool:
	return await until(func() -> bool: return player().is_on_floor(), frames)


## local cell of an echo, far off while there is none
func _echo_at(index: int) -> Vector2:
	if not level.has_meta(EchoDirector.META):
		return Vector2(-999, -999)
	var echoes := (level.get_meta(EchoDirector.META) as EchoDirector).echoes()
	return echoes[index].global_position / T - _o if index < echoes.size() else Vector2(-999, -999)


## runs to x and jumps over every echo that comes the other way
func _thread(x: float, frames := 400) -> bool:
	var direction := 1 if _o.x + x > cell().x else -1
	hold(direction)
	for i in frames:
		if (cell().x - _o.x - x) * direction >= 0.0:
			return true
		for e in 6:
			var spot := _echo_at(e) + _o
			var ahead := (spot.x - cell().x) * direction
			if player().is_on_floor() and ahead > 0.5 and ahead < 5.5 and absf(spot.y + 1.0 - cell().y) < 1.5 and spot.x > 0:
				press("move_up")
		await step()
		release_jump_after_the_peak()
		if interrupted():
			return false
	return fail("thread %s" % x)


func _swing(x: float, y: float, release_x: float, direction := 1, frames := 200) -> bool:
	if not await shoot((_o + Vector2(x + 0.5, y + 0.5)) * T):
		return false
	if not await hooked_within(40):
		return fail("no grip on %s" % x)
	hold(direction)
	if not await until(func() -> bool: return (cell().x - _o.x - release_x) * direction > 0.0, frames):
		return fail("no swing past %s" % release_x)
	await let_go()
	return true


func _mill() -> bool:
	_o = ORIGINS["mill"]
	await run_and_jump_at(248.4, 1)
	if not await _room("mill", 2.0, 13):
		return false
	await _jump_from(2.6, 1)
	if not await _land(10, 4, 9):
		return false
	await _at(19.2)
	await _go(20.0, 1)
	await _drop_toward(22.0)
	if not await _land(16, 18, 26):
		return false
	await _at(22)
	var ram := _thing("Ram", 13, 15) as Ram
	if not await until(func() -> bool: return absf(ram.global_position.x / T - cell().x) < 5.5, 120):
		return fail("mill: no ram")
	await jump()
	await _on_floor()
	if not await _below(17):
		return false
	await _drop_toward(21.5)
	await _go(15.0, -1)
	await _drop_toward(14.0)
	if not await _land(30, 12, 18, 30) and cell().y - _o.y < 25:
		return fail("mill: second hatch")
	failure = ""
	await _go(20.6, 1)
	await _drop_toward(21.5)
	return cell().y - _o.y > 38 or fail("mill: third hatch")


func _meet() -> bool:
	if not await _room("meet", 3.0, 9):
		return false
	await _go(33.6, 1)
	await _at(34.5)
	await wait(20)
	await _go(24.0, -1)
	await stop()
	var close := func() -> bool:
		for i in 6:
			var echo := _echo_at(i)
			if echo.x > -90 and absf(echo.x + _o.x - cell().x) < 5.0 and absf(echo.y + _o.y + 1.0 - cell().y) < 2.5:
				return true
		return false
	if not await until(close, 300):
		return fail("meet: no echo came")
	await jump()
	await _on_floor()
	await _go(4.0, -1)
	await stop()
	return await _below(11.5)


func _plan() -> bool:
	if not await _room("plan", 1.0, 6):
		return false
	for x: float in [19.5, 13.5, 25.5]:
		await _at(x)
		await wait(70)
	await _go(38.5, 1)
	await stop()
	await _land(14)
	await _at(36.6)
	for x: float in [28.0, 18.0, 8.0]:
		if not await until(func() -> bool: return _thing("SwitchBarrier", x, 14).length_px() > 63.0, 300):
			return fail("plan: lid %s" % x)
		await _go(x - 1.0, -1)
		if x > 8.0:
			await _at(x - 1.0)
	return await _go(2.0, -1)


func _bench() -> bool:
	if not await _room("bench", 1.0, 9):
		return false
	await _go(7.5, 1)
	await stop()
	if not await _below(13):
		return false
	await _land(22)
	await _go(46.0, 1)
	if not await wall_climb(func() -> bool: return cell().y - _o.y < 12.2, 400):
		return fail("bench: shaft")
	await _go(49.5, 1)
	if not await _land(12, 48, 53):
		return false
	await _at(52.0)
	if not await _hop(54.0, 9):
		return false
	await jump()
	hold(-1)
	if not await _land(6, 40, 50) or not await _gate_open(28, 2, 200):
		return false
	await _go(7.4, -1)
	await _drop_toward(5.4)
	if not await _land(12, 3.5, 8):
		return false
	await wait(2)
	if not await _hop(2.0, 9):
		return false
	await _go(3.5, 1)
	await jump()
	if not await _land(6, 6.5, 14):
		return false
	await _jump_from(51.4, 1)
	if not await _land(6, 55, 60) or not await _gate_open(60, 2, 5):
		return false
	return await _go(63.0, 1, 60)


func _port() -> bool:
	if not await _room("port", 8.0, 18):
		return false
	await _at(2.5)
	if not await _gate_open(50, 1, 200):
		return false
	for x: float in [17.1, 29.1, 41.1]:
		await _go(x - 3.6, 1, 120)
		await _jump_from(x, 1)
	await _go(49.5, 1, 120)
	return await _go(58.0, 1, 100)


func _lay() -> bool:
	if not await _room("lay", 2.0, 32):
		return false
	await _at(43.4)
	for i in 6:
		var row := 28.0 - 4 * i
		var side := 1 if i % 2 == 0 else -1
		if i > 0:
			await _go(39.8 if side < 0 else 46.2, side, 40)
			await _go(41.4 if side < 0 else 44.6, -side, 40)
		press("move_up")
		for k in 70:
			steer(_o.x + (38.6 if side > 0 else 47.2))
			await step()
			if player().velocity.y > 0:
				release("move_up")
			if player().is_on_floor() and k > 5:
				break
		if absf(cell().y - _o.y - row) > 0.3:
			return fail("lay: stair %d" % i)
	return await _go(50.0, 1, 100)


## the three plates of each half have to carry three bodies at once, so he stands on each to the beat of the echoes
func _three() -> bool:
	if not await _room("three", 4.0, 11):
		return false
	var beat := 96
	var clock := [0]
	var beat_at := func(ticks_in: int) -> void:
		while Engine.get_physics_frames() - clock[0] < ticks_in and not interrupted():
			await step()
	await _go(13.5, 1)
	clock[0] = Engine.get_physics_frames()
	await _at(14.5)
	await beat_at.call(beat - 40)
	await _go(19.5, 1)
	await _at(20.5)
	await beat_at.call(2 * beat - 58)
	await _go(32.0, 1)
	await _at(33.5)
	if not await _gate_open(36, 8, 120):
		return false
	await _go(40.5, 1)
	clock[0] = Engine.get_physics_frames()
	await _at(41.5)
	await beat_at.call(beat - 44)
	await _go(43.6, 1)
	await jump()
	await _go(48.6, 1)
	await _land(7, 46, 54)
	await _at(50.0)
	await beat_at.call(2 * beat - 58)
	await _jump_from(53.2, 1)
	await _go(66.5, 1)
	await _at(66.5)
	if not await _gate_open(70, 8, 100):
		return false
	return await _go(72.0, 1, 60)


func _lift() -> bool:
	if not await _room("lift", 3.0, 39):
		return false
	var hammers: Array = [28, 19, 10].map(func(y: int) -> Node2D: return _thing("Crusher", 9, y))
	await _go(9.6, 1)
	await _go(6.6, -1)
	await stop()
	for i in 3:
		var hammer: Crusher = hammers[i]
		var side := 1 if i % 2 == 0 else -1
		if not await until(func() -> bool: return hammer.state >= Crusher.State.REST, 150):
			return fail("lift: no slam %d" % i)
		if not await _hop(11.0, [37.0, 26.0, 17.0][i]):
			return false
		await _at(11.0 + side * 1.0)
		var row: float = [29.0, 20.0, 11.0][i]
		if not await until(func() -> bool: return cell().y - _o.y < row + 0.1, 300):
			return fail("lift: no ride %d" % i)
		await _go(11.0 + side * 3.4, side)
		if not await _land(row, -INF, INF, 60):
			return false
		if i < 2:
			await _at(11.0 + side * 3.2)
	return await _go(20.0, 1, 100)


func _fuses() -> bool:
	if not await _room("fuses", -2.0, 11):
		return false
	await _jump_from(1.5, 1)
	var gone := func(who: Assasin) -> bool: return not is_instance_valid(who) or who.has_burst()
	for k in 2:
		var keg := _thing("Assasin", [25, 45][k], 10) as Assasin
		var lured := func() -> bool:
			var ahead := keg.global_position.x / T - cell().x
			hold(1 if ahead > 8.0 or keg.velocity.x < -20.0 else 0)
			return ahead < 6.6 and keg.velocity.x < -20.0
		if not await until(lured, 500):
			return fail("fuses: no bomber %d" % k)
		await jump()
		hold(1)
		await wait(6)
		await _on_floor(60)
		if gone.call(keg):
			return fail("fuses: lit too early %d" % k)
		await _at([31.4, 57.4][k])
		if not await until(func() -> bool: return gone.call(keg), 400):
			return fail("fuses: no blast %d" % k)
		await wait(8)
		await _on_floor()
	return await _go(63.0, 1, 200)


func _hurdles() -> bool:
	if not await _room("hurdles", 1.6, 11):
		return false
	hold(1)
	for x: int in [16, 27, 38, 49]:
		await _jump_from(x - (2.6 if x < 30 else 3.6), 1)
		await until(func() -> bool: return cell().x - _o.x > x + 0.5, 60)
		if cell().x - _o.x < x:
			return fail("hurdle %d" % x)
		await _on_floor(60)
		hold(1)
	return await _go(63.0, 1, 100)


func _alarm() -> bool:
	if not await _room("alarm", 3.0, 11):
		return false
	for x: float in [11.8, 27.0, 49.4, 62.6]:
		await _jump_from(x, 1)
	await _land(8, 65, 77)
	await _jump_from(83.6, 1)
	await _go(94.0, 1)
	await stop()
	if not await _gate_open(95, 8, 100):
		return false
	return await _go(97.0, 1, 40)


func _step_up() -> bool:
	if not await _room("step", 5.0, 14):
		return false
	var ram := _thing("Ram", 41, 13) as Ram
	if not await until(func() -> bool: return ram.global_position.x / T - _o.x < 34.0, 200):
		return fail("step up: no charge")
	await _at(9.0)
	if not await until(func() -> bool: return ram.global_position.x / T - _o.x < 25.0, 100):
		return fail("step up: the ram passed")
	await _go(19.6, 1)
	await jump()
	hold(1)
	if not await until(func() -> bool: return player().is_on_floor() and cell().y - _o.y < 12.0, 60):
		return fail("step up: not on its back")
	await _go(24.6, 1)
	await jump()
	hold(1)
	return await until(func() -> bool: return cell().y - _o.y < 8.1 and player().is_on_floor(), 90)


func _snake() -> bool:
	var a := 31.0
	var e := 38.0
	if not await _room("snake", e + 1.0, 31):
		return false
	for k in 4:
		var row: float = [31, 25, 19, 13][k]
		var right := k % 2 == 0
		if not await _thread(e + 28.3 if right else 3.7) or not await _thread(e + 6.0 if right else a - 5.0):
			return false
		await _on_floor(60)
		if k == 3:
			break
		await _go(e + 1.2 if right else a - 0.2, -1 if right else 1, 60)
		if not await _hop(a + 2.4 if right else a + 5.6, row - 3) or not await _hop(a - 1.4 if right else e + 2.4, row - 6):
			return false
	await _jump_from(a - 0.6, 1)
	if not await _land(10) or not await _gate_open(e + 1, 7, 60):
		return false
	return await _go(e + 4.0, 1, 60)


func _shots() -> bool:
	if not await _room("shots", 3.0, 10):
		return false
	var aim := [Vector2(14, 3), Vector2(26, 8), Vector2(32, 3), Vector2(50, 3), Vector2(56, 3)]
	var from := [8.0, 17.5, 28.6, 41.0, 52.5]
	for i in 5:
		await _go(from[i], 1, 200)
		await shoot((_o + aim[i] + Vector2(0.5, 0.5)) * T)
		if i == 1 or i == 3:
			await _go(19.4 if i == 1 else 43.4, 1)
			await jump()
		if not await _go([17.0, 28.6, 41.0, 52.5, 66.0][i], 1, 150):
			return fail("shots: gate %d" % i)
	return true


func _flip() -> bool:
	if not await _room("flip", 5.0, 44):
		return false
	await _at(9.4)
	for i in 8:
		var row := 40.0 - 4.0 * i
		var left := i % 2 == 0
		var third: int = [0, 0, 0, 1, 1, 1, 2, 2][i]
		var target := _thing("SwitchTarget", [15, 15, 2][third], [34, 26, 14][third]) as SwitchTarget
		var shot := i in [1, 3, 6]
		if i > 0:
			await _go(11.2 if left else 6.8, 1 if left else -1, 40)
			if not shot:
				await stop()
				await until(func() -> bool: return target._left <= 24, 100)
			await _go(10.2 if left else 7.8, -1 if left else 1, 40)
		press("move_up")
		hold(-1 if left else 1)
		await wait(8)
		if shot and not await shoot(target.global_position):
			return false
		for k in 70:
			steer(_o.x + (5.4 if left else 12.6))
			await step()
			if player().velocity.y > 0:
				release("move_up")
			if player().is_on_floor():
				break
		await let_go()
		if absf(cell().y - _o.y - row) > 0.3:
			return fail("flip: hop %d missed" % i)
	return await _go(17.0, 1, 100)


func _anvil() -> bool:
	_o = ORIGINS["anvil"]
	await run_and_jump_at(956.3, 1)
	if not await _room("anvil", 3.0, 12):
		return false
	var third := _thing("Crusher", 30, 3) as Crusher
	await _tap_jump(14.3, 1, 6)
	await _tap_jump(24.3, 1, 6)
	await _go(36.0, 1)
	await stop()
	if not await until(func() -> bool: return third.state == Crusher.State.REST, 90):
		return fail("anvil: third hammer")
	if not await _hop(32.0, 10):
		return false
	await _jump_from(30.4, -1)
	await _jump_from(20.4, -1)
	if not await _land(10, 9, 15):
		return false
	await _jump_from(10.6, -1)
	if not await _land(7, 0, 8):
		return false
	return await _go(2.0, -1, 40)


func _yard() -> bool:
	if not await _room("yard", 74.0, 21):
		return false
	await _jump_from(50.4, -1)
	await wait(5)
	if not await _swing(42, 13, 37.6, -1) or not await _land(21):
		return false
	return await _go(8.0, -1, 200)


func _track() -> bool:
	var width := 90.0
	if not await _room("track", width - 14.5, 6):
		return false
	var ram := _thing("Ram", width - 6, 5) as Ram
	if not await until(func() -> bool: return ram.global_position.x / T - cell().x < 6.0, 200):
		return fail("track: no charge")
	await jump()
	await _drop_toward(width - 13.0)
	if not await _below(13.5):
		return false
	hold(-1)
	for i in 6:
		await _go(width - 27 - 11 * i - 0.6, -1, 200)
		if interrupted() or cell().y - _o.y > 14.5:
			return fail("track: pit %d" % i)
	return await _go(3.0, -1, 200)


func _foot() -> bool:
	if not await _room("foot", 58.0, 9):
		return false
	await _at(40.5)
	await wait(70)
	await _at(31.0)
	if not await until(func() -> bool: return absf(_echo_at(0).x - 40.5) < 0.6, 200):
		return fail("foot: no echo")
	await _go(29.8, -1)
	await _go(37.0, 1)
	await jump()
	await _go(46.5, 1)
	await stop()
	if not await _below(17.5):
		return false
	await _at(22.5)
	await wait(50)
	await _at(16.5)
	await wait(72)
	await _go(11.9, -1)
	await _go(13.6, 1)
	await jump()
	await _go(29.2, 1)
	await stop()
	return await _below(19)


func _watch() -> bool:
	if not await _room("watch", 35.4, 8):
		return false
	var ram := _thing("Ram", 29, 12) as Ram
	var ram_x := func() -> float: return ram.global_position.x / T - _o.x
	await _jump_from(34.6, -1)
	await _at(30.6)
	if not await until(func() -> bool: return ram_x.call() < 25.5, 300):
		return fail("watch: the ram stays in")
	await _go(32.4, 1)
	await _drop_toward(32.8)
	if not await _land(13):
		return false
	for i in 900:
		var gap: float = cell().x - _o.x - ram_x.call()
		hold(-1 if gap > 3.4 else 0)
		await step()
		if ram_x.call() < 9.6 or interrupted():
			break
	await _go(ram_x.call() + 2.6, -1, 60)
	await jump()
	for i in 60:
		steer(ram.global_position.x / T)
		await step()
		if player().is_on_floor():
			break
	if cell().y - _o.y > 11.5:
		return fail("watch: not on its back")
	if not await until(func() -> bool: return ram_x.call() < 6.6, 200):
		return fail("watch: it turned")
	return await _hop(1.4, 7)


## starts where watch ends
func _along() -> bool:
	_o = ORIGINS["along"]
	await _jump_from(52.4, -1)
	if not await _land(17, 46, 50) or not await _hop(43.4, 14) or not await _hop(40.5, 12):
		return false
	await _go(31.8, -1)
	await _drop_toward(31.0)
	if not await _land(20):
		return false
	await _tap_jump(26.5, -1, 8)
	await _go(12.4, -1)
	await _at(11.5)
	await wait(45)
	await _jump_from(8.6, -1)
	if not await _gate_open(2, 17, 200):
		return false
	return await _go(1.8, -1, 60)


func _stable() -> bool:
	if not await _room("stable", 50.4, 8):
		return false
	var ram := _thing("Ram", 51, 14) as Ram
	await _at(41.5)
	await wait(75)
	await _go(29.0, -1)
	await _land(15)
	await _at(16.5)
	if not await until(func() -> bool: return ram.global_position.x / T - cell().x < 6.0, 300):
		return fail("stable: no charge")
	await jump()
	await _on_floor(60)
	await _go(8.6, -1)
	await stop()
	return await _below(17, 140)


## storeys run to and fro, `along` counts from the end a storey is entered at
func _tower_x(storey: int, along: float) -> float:
	return 1.0 + along if (storey + 1) % 2 else 55.0 - along


func _ram_coming(near := 5.6) -> bool:
	for ram: Ram in all_of("Ram"):
		var ahead := ram.global_position.x / T - cell().x
		if absf(ram.global_position.y / T - cell().y) < 3.0 and absf(ahead) < near and absf(ram.velocity.x) > 150.0 and ahead * ram.velocity.x < 0.0:
			return true
	return false


func _tower() -> bool:
	var row_of := func(storey: int) -> float: return 57.0 - 9 * (storey - 1)
	if not await _room("tower", _tower_x(1, 0.6), row_of.call(1)):
		return false
	for storey in range(1, 6):
		var back := -1 if storey % 2 else 1
		for k in 2:
			var stop_along: float = [7.5, 28.5][k]
			var hold_for: int = [45, 25, 0, 0, 45][storey - 1]
			if storey == 1 and k == 1:
				await _jump_from(_tower_x(storey, 14.2), back)
			await _at(_tower_x(storey, stop_along))
			var since := Engine.get_physics_frames()
			var lid_moved := func() -> bool: return true
			if storey > 1:
				var lid_x: float = _tower_x(storey, [[11, 32], [16, 40], [11, 32], [13, 34]][storey - 2][k]) - (0.0 if back > 0 else 1.0)
				var lid := _thing("SwitchBarrier", lid_x, row_of.call(storey) - [0, 5, 0, 3][storey - 2]) as SwitchBarrier
				var below: float = _tower_x(storey - 1, stop_along)
				lid_moved = func() -> bool:
					if storey == 3:
						return lid.is_open()
					if storey == 4:
						return lid.length_px() > lid.tiles * T - 1 and (_echo_at(0).x - below) * -back > 2.0
					return lid.length_px() > lid.tiles * T - 1
			while Engine.get_physics_frames() - since < 500:
				if lid_moved.call() and Engine.get_physics_frames() - since >= hold_for:
					break
				if player().is_on_floor() and _ram_coming():
					await jump()
				await step()
				release_jump_after_the_peak()
				if interrupted():
					return false
			if not lid_moved.call():
				return fail("tower: storey %d lid %d" % [storey, k])
			if storey == 3 and k == 0:
				hold(back)
				if not await until(func() -> bool: return _ram_coming(6.4), 200):
					return fail("tower: no ram")
				await jump()
				await wait(6)
				await _on_floor(60)
		if storey == 1:
			await _jump_from(_tower_x(storey, 37.2), back)
		await _at(_tower_x(storey, 50.9))
		for up: Array in [[52.9, 3], [49.3, 6], [46.9, 9]]:
			if not await _hop(_tower_x(storey, up[0]), row_of.call(storey) - up[1]):
				return false
			if up[1] == 3:
				await _go(_tower_x(storey, 52.5), -back, 30)
	return await _tower_top(row_of.call(6))


func _tower_top(row: float) -> bool:
	if not await _hop(_tower_x(6, 9.5), row - 2):
		return false
	await _at(_tower_x(6, 9.9))
	await wait(45)
	await _at(_tower_x(6, 12.6))
	if not await until(func() -> bool: return _ram_coming(6.0), 200):
		return fail("tower: last ram")
	await jump()
	hold(1)
	await wait(6)
	await _on_floor(60)
	await _at(_tower_x(6, 23.5))
	if not await _gate_open(_tower_x(6, 28), row - 3, 300):
		return false
	return await _go(_tower_x(6, 52.0), 1, 200)


func _out() -> bool:
	_o = ORIGINS["out"]
	for up: Array in [[634.4, 16, 636], [637.4, 13, 639], [640.4, 10, 642], [643.4, 8, 645]]:
		await run_and_jump_at(up[0], 1)
		if not await until_landed(up[1], up[2] - 0.5, up[2] + 4.0, 90):
			return fail("out: step %s" % up[1])
	await run_to(666.0, 1)
	hold(1)
	return await until(next_checkpoint_taken, 240)
