extends LevelRoute
## Level 7 "Works"

const SHAFT_HOPS := [[1, 244.3, 39, 246.0, 248.0], [-1, 246.2, 36, 242.0, 244.5], [1, 243.8, 33, 246.0, 248.0],
		[-1, 246.2, 30, 242.0, 244.5], [1, 243.8, 27, 246.0, 248.0], [-1, 246.2, 26, 232.0, 241.0]]
const SURFACE_HOPS := [[-1, 200.5, 23, 196.0, 199.0], [1, 198.3, 20, 202.0, 205.0], [-1, 202.2, 17, 196.0, 199.0],
		[1, 198.3, 14, 202.0, 205.0], [-1, 202.2, 11, 196.0, 199.0], [1, 198.3, 8, 202.0, 215.0]]

const ROOM_CHECKPOINTS: Array[int] = [0, 0, 1, 1, 2, 2, 3, 3, 4]
const ROOM_FLAGS: Array[Vector2] = [Vector2.ZERO, Vector2(968, 156), Vector2.ZERO, Vector2(1640, 652), Vector2.ZERO, Vector2(2488, 652), Vector2.ZERO, Vector2(3896, 652), Vector2.ZERO]

var step_slack := -1
var stun_slack := -1
var ferry_margin := -1
var door_margin := -1
var gate_early := -1
var gate_late := -1
var echo_gap := INF
var _crusher_log := {}


func _init() -> void:
	super("res://levels/level07/Level07.tscn")
	leg("step and weigh-in", _step_and_weigh_in)
	leg("ferry and shrine", _ferry_and_shrine, Vector2(48.5, 44))
	leg("two at once and relay", _two_at_once_and_relay, Vector2(131.5, 42), _back_from_the_pair)
	leg("fuse and shaft", _fuse_and_shaft, Vector2(204.5, 42))
	leg("pen and climb out", _pen_and_climb_out, Vector2(236.5, 26))


## the first room of each leg stands on the checkpoint, the others on a flag the level no longer has
func enter_room(room: int) -> void:
	await respawn_at(ROOM_CHECKPOINTS[room])
	if ROOM_FLAGS[room] != Vector2.ZERO:
		player().teleport(ROOM_FLAGS[room])
		await until(func() -> bool: return player().is_on_floor(), 60)


func walk_on_to(cell_x: float) -> bool:
	return await stand_at(cell_x, 240)


func _step_and_weigh_in() -> bool:
	return await play_step() and await walk_on_to(60.5) and await play_weigh_in() and await walk_to_the_checkpoint()


func _ferry_and_shrine() -> bool:
	return await play_ferry() and await walk_on_to(102.5) and await play_shrine() and await run_on_to_the_checkpoint(1)


func _two_at_once_and_relay() -> bool:
	return await play_two_at_once() and await walk_on_to(155.5) and await play_relay() and await run_on_to_the_checkpoint(1)


func _fuse_and_shaft() -> bool:
	return await play_fuse() and await walk_on_to(243.5) and await play_shaft()


func _pen_and_climb_out() -> bool:
	return await play_pen() and await play_surface() and await run_on_to_the_checkpoint(1, 300)


func _back_from_the_pair() -> bool:
	return await run_to(131.5, -1, 1200)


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
