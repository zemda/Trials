extends "res://tests/routes/level13_rooms.gd"
## Level 13 "Ossuary"

const HOOK_AIM := Vector2(0.0, -14.0)
const RELAY_SHOT_AT := 123.5
const FIRST_SPIDER_DELAY := 18
const SECOND_SPIDER_DELAY := 102
const SAW_LEAD := 76.0
const SAW_LEVEL := 260.0

var relay_shot_at := RELAY_SHOT_AT
var first_spider_delay := FIRST_SPIDER_DELAY
var second_spider_delay := SECOND_SPIDER_DELAY
var saw_level := SAW_LEVEL
var saw_lead := SAW_LEAD
var candle_tick := CANDLE_START_TICK
var dash_at := DASH_AT
const PIT_START_TICK := 322
const CANDLE_START_TICK := 60
const DASH_AT := 12
const NARROW_REFUGES := [4, 8]
const PRESS_BAYS := 12

var swings: Array[Dictionary] = [
	{hook = Vector2(472.5, 47.5), d = 1, t = 56, dir = 1, w = 8, dash = 1, glide = false, row = 56.0, lo = 485.0, hi = 489.0},
	{hook = Vector2(481.5, 41.5), d = -1, t = 62, dir = -1, w = 0, dash = 0, glide = true, row = 51.0, lo = 464.0, hi = 468.0},
	{hook = Vector2(472.5, 36.5), d = 1, t = 56, dir = 1, w = 8, stand = 465.5, dash = 1, glide = false, row = 46.0, lo = 485.0, hi = 489.0},
	{hook = Vector2(481.5, 31.5), d = -1, t = 62, dir = -1, w = 0, dash = 0, glide = true, row = 41.0, lo = 464.0, hi = 468.0},
	{hook = Vector2(472.5, 27.5), d = 1, t = 50, dir = 1, w = 0, dash = 0, glide = true, stand = 468.6, row = 36.0, lo = 485.0, hi = 489.0},
	{hook = Vector2(481.5, 23.5), d = -1, t = 52, dir = -1, w = 0, dash = 0, glide = true, relight = false, stand = 485.6, row = 31.0, lo = 464.0, hi = 468.0},
	{hook = Vector2(475.5, 22.5), d = 1, t = 46, dir = 1, w = 0, dash = 1, dy = -1, glide = true, relight = false, row = 26.0, lo = 484.0, hi = 489.0},
]


func _init() -> void:
	super("res://levels/level13/Level13.tscn")
	leg("threshold to well", _threshold_to_well)
	leg("pit and press", _pit_and_press, Vector2(224.5, 8))
	leg("rotunda to candle", _rotunda_to_candle, Vector2(462.5, 51))
	new_leg("procession to watch", _cross_all.bind([procession, stones_on_light, the_watch]), Vector2(612.5, -4))
	new_leg("scythe to runaway light", _cross_all.bind([the_scythe, the_bier, runaway_light]), Vector2(1003.5, -10))
	new_leg("out and home to two lights", _cross_all.bind([out_and_home, parked_light, crypt_lamp, two_lights, between_two_lights]), Vector2(1175.5, 42))
	new_leg("three roses and nave", _cross_all.bind([three_roses, nave]), Vector2(921.5, 35))


func _cross_all(rooms: Array) -> bool:
	for room: Callable in rooms:
		forget_lamps()
		await room.call()
		if deaths > 0:
			return fail("%s: died" % room.get_method())
		if interrupted():
			break
	forget_lamps()
	if _leg == leg_count() - 1:
		return await until_taken(300)
	return await walk_to_the_checkpoint(300)


func _threshold_to_well() -> bool:
	return await _threshold() and await _gallery() and await _well()


func _pit_and_press() -> bool:
	return await _pit() and await _press()


func _rotunda_to_candle() -> bool:
	return await _rotunda() and await _reliquary() and await _tower() and await _candle()


func _threshold() -> bool:
	return await play_hook() and await play_relay() and await run_to(146.5, 1)


func _gallery() -> bool:
	return await play_gallery() and await walk_on_to(201.5)


func _well() -> bool:
	return await play_well() and await play_upper_well() and await walk_to_the_checkpoint()


func _pit() -> bool:
	return await play_pit() and await run_to(264.5, 1)


func fly_until(done: Callable, steer_to_x: Callable, max_frames := 500) -> bool:
	for i in max_frames:
		press("move_up")
		var dx: float = steer_to_x.call() - cell().x
		hold(0 if absf(dx) < 0.3 else (1 if dx > 0.0 else -1))
		if done.call():
			break
		await step()
		if interrupted():
			break
	release("move_up")
	hold(0)
	return done.call()


func glide_lane(direction: int, edge: float, row: float, min_x: float, max_x: float) -> bool:
	if not await run_to(edge, direction):
		return false
	await jump()
	await until(func() -> bool: return player().velocity.y > 0.0, 60)
	var steer := (min_x + max_x) * 0.5
	if not await fly_until(func() -> bool: return player().is_on_floor(), func() -> float: return steer):
		return fail("lane: never landed")
	return landed_on(row, min_x, max_x) or fail("lane: landed wrong at %s" % cell())


func play_pit() -> bool:
	if not await stand_at(224.5):
		return false
	var saw: RailSaw = nearest("RailSaw", Vector2(249.5, 30.0))
	if not await until(func() -> bool: return saw.tick_count() % saw.lap_ticks() == PIT_START_TICK, 2000):
		return fail("pit: wait for the saws")
	if not await run_to(227.6, 1):
		return false
	var rows := [15.0, 21.0, 27.0, 33.0, 39.0, 45.0, 52.0]
	for i in rows.size():
		var right: bool = i % 2 == 0
		var edge := 233.9 if right else 255.1
		var lo := 259.0 if right else 230.0
		var hi := 262.0 if right else 233.0
		if i == rows.size() - 1:
			lo = 258.5
			hi = 264.5
		if not await glide_lane(1 if right else -1, edge, rows[i], lo, hi):
			return false
	return true


func _press() -> bool:
	return await play_press() and await play_dash_bay() and await run_on_to_the_checkpoint(1)


func play_press() -> bool:
	if not await stand_at(264.5):
		return false
	for k in PRESS_BAYS:
		var bx := 268 + 15 * k
		var press: Crusher = nearest("Crusher", Vector2(bx + 5.0, 47.0))
		var ready: bool = k in NARROW_REFUGES and press.state == Crusher.State.IDLE
		if not ready and (not await until(func() -> bool: return press.state == Crusher.State.RETURN, 600) or not await until(func() -> bool: return press.state == Crusher.State.IDLE, 600)):
			return fail("press %d: wait" % k)
		if not await run_to(bx + (14.95 if k + 1 in NARROW_REFUGES else 16.5), 1):
			return false
		hold(0)
	return true


func play_dash_bay() -> bool:
	var wide: Crusher = nearest("Crusher", Vector2(426.0, 47.0))
	if not await until(func() -> bool: return wide.state == Crusher.State.RETURN, 600) or not await until(func() -> bool: return wide.state == Crusher.State.IDLE, 600):
		return fail("wide press: wait")
	hold(1)
	for q in 140:
		await step()
		if q == dash_at:
			await dash(Vector2i(1, 0))
		if deaths > 0 or cell().x > 461.0:
			break
	hold(0)
	return deaths == 0


func _rotunda() -> bool:
	hold(1)
	await until(func() -> bool: return cell().x >= 471.0 and player().is_on_floor(), 240)
	if not await stand_at(465.5):
		return false
	hold(0)
	for i in swings.size():
		if swings[i].has("stand"):
			await stand_at(swings[i].stand)
		if (swings[i].get("relight", true) and not await light_from_afar(476.5, 50.5)) or not await play_swing(swings[i]):
			return false
	return await walk_on_to(494.5)


func play_swing(s: Dictionary) -> bool:
	if not await shoot(bite(point_near(s.hook))) or not await hooked_within(45):
		return fail("swing: no hook at %s" % [s.hook])
	hold(s.d)
	await wait(s.t)
	await let_go()
	hold(s.dir)
	await wait(s.w)
	if s.dash != 0:
		await dash(Vector2i(s.dash, s.get("dy", 0)))
	var inner: float = s.hi if s.dir < 0 else s.lo
	for i in 260:
		var gliding: bool = s.glide and (inner - cell().x) * s.dir > 0.0
		if gliding:
			press("move_up")
		else:
			release("move_up")
		if player().is_on_floor() or player().is_dead:
			break
		await step()
	release("move_up")
	hold(0)
	return landed_on(s.row, s.lo, s.hi) or fail("swing: landed wrong at %s" % cell())


func slam() -> void:
	press("slam")
	await step()
	release("slam")


func drop_through(patch_x: float, lead: float, floor_row: float, plate: Vector2) -> bool:
	if not await run_to(patch_x - lead):
		return false
	await jump()
	if not await until(func() -> bool: return cell().x >= patch_x, 60):
		return fail("reliquary: reach the patch %s" % cell())
	hold(0)
	await slam()
	if not await until(func() -> bool: return cell().y > floor_row + 0.6, 40):
		return fail("reliquary: the patch holds %s" % cell())
	await slam()
	return await until(func() -> bool: return nearest("SwitchPlate", plate).is_on(), 120) or fail("reliquary: the plate %s" % cell())


func _reliquary() -> bool:
	if not await drop_through(512.5, 3.0, 26.0, Vector2(512.5, 41.5)):
		return false
	if not await drop_through(526.5, 3.0, 42.0, Vector2(526.5, 57.5)):
		return false
	await wait(10)
	if not await light_from_afar(538.5, 57.5):
		return false
	if not await drop_through(540.5, 3.0, 58.0, Vector2(540.5, 73.5)):
		return false
	return await walk_on_to(552.5)


func _tower() -> bool:
	if not await play_chimney():
		return false
	if not await run_to(563.5):
		return fail("shaft A: reach the pad %s" % where())
	await jump()
	await until(func() -> bool: return cell().x >= 565.0, 60)
	hold(0)
	if not await play_shaft(Vector2(561.5, 27.5), 566.7, 570.5):
		return false
	hold(1)
	await until(func() -> bool: return cell().x >= 574.9, 60)
	hold(0)
	if not await play_shaft(Vector2(571.5, 4.5), 575.4, 580.5):
		return false
	return await walk_on_to(582.5)


func play_chimney() -> bool:
	if not await run_to(555.5):
		return fail("chimney: reach the slit")
	await stand_at(555.6)
	await jump()
	await wait(8)
	hold(-1)
	if not await until(lantern(554.5, 69.5).is_lit, 60):
		return fail("chimney: the first lantern")
	if not await slit_climb(func() -> bool: return cell().y < 50.6):
		return false
	hold(1)
	if not await until(func() -> bool: return player().is_on_floor() and cell().x > 558.5, 90):
		return fail("chimney: the top %s" % cell())
	hold(0)
	return true


func play_shaft(lantern_at: Vector2, jump_x: float, door_x: float) -> bool:
	await slam()
	await until(func() -> bool: return player().velocity.y < -200.0, 120)
	if not await until(func() -> bool: return player().velocity.y > -150.0 and cell().y < 40.0, 200):
		return fail("shaft: the launch %s" % where())
	await dash(Vector2i(0, -1))
	await until(func() -> bool: return absf(cell().y - lantern_at.y) < 8.0 or player().velocity.y > 0.0, 120)
	if not await light_from_afar(lantern_at.x, lantern_at.y):
		return false
	if not await until(func() -> bool: return player().is_on_floor(), 200):
		return fail("shaft: the landing %s" % where())
	await run_to(jump_x)
	await jump()
	await apex()
	await dash(Vector2i(0, -1))
	hold(1)
	press("move_up")
	if not await until(func() -> bool: return player().is_on_floor() and cell().x > door_x, 120):
		return fail("shaft: the door %s" % where())
	release("move_up")
	hold(0)
	return true


func play_shaft_unlit() -> bool:
	await slam()
	await until(func() -> bool: return player().velocity.y < -200.0, 120)
	await until(func() -> bool: return player().velocity.y > -150.0 and cell().y < 40.0, 200)
	await dash(Vector2i(0, -1))
	await wait(ticks(2.0))
	return true


func slit_climb(top_reached: Callable, max_frames := 900) -> bool:
	release("move_up")
	for i in max_frames:
		await step()
		if interrupted():
			return false
		if top_reached.call():
			release("move_up")
			return true
		if player().is_on_wall_only():
			var normal := signi(roundi(player().get_wall_normal().x))
			release("move_up")
			hold(0)
			await between_ticks()
			press("move_up")
			hold(normal)
			await wait(2)
		elif player().velocity.y >= 0.0:
			release("move_up")
	return fail("slit climb %s" % where())


func lantern(cell_x: float, row := 29.0) -> Node2D:
	return nearest("Lantern", Vector2(cell_x, row))


func shoot_lantern(cell_x: float, row := 29.0) -> bool:
	var target := nearest("Lantern", Vector2(cell_x, row)).global_position + HOOK_AIM
	return await shoot(target)


func light_from_afar(cell_x: float, row: float) -> bool:
	if not await shoot_lantern(cell_x, row):
		return false
	await wait(20)
	if not lantern(cell_x, row).is_lit():
		return fail("the hook did not light the lantern")
	await let_go()
	return true


func play_hook() -> bool:
	if not await run_and_jump_at(24.0, 1):
		return false
	await apex()
	await dash(Vector2i(1, 0))
	hold(1)
	if not await until_landed(30.0, 33.0, 70.0, 120):
		return fail("the alcove was not cleared")
	if not await walk_on_to(70.5):
		return false
	if not await shoot_lantern(84.5):
		return false
	if not await until(lantern(84.5).is_lit, 60):
		return fail("the hook did not light the lantern")
	await let_go()
	hold(1)
	return await until(func() -> bool: return cell().x > 84.0, 300)


func play_relay() -> bool:
	if not await run_to(relay_shot_at, 1, 600):
		return false
	if not await shoot_lantern(138.5):
		return false
	hold(1)
	if not await until(lantern(138.5).is_lit, 60):
		return fail("the hook did not light the second lantern")
	await let_go()
	return await until(func() -> bool: return cell().x > 138.0, 300)


func leap(runway_x: float, jump_x: float, target_x: float, row: float, min_x: float, max_x: float, max_frames := 150) -> bool:
	var direction := 1 if jump_x > runway_x else -1
	if not await run_to(runway_x, 0, 300):
		return false
	if not await run_to(jump_x, direction, 300):
		return false
	await jump()
	var landed := await steer_to(target_x, row, min_x, max_x, max_frames)
	release("move_up")
	return landed or fail("missed the ledge at row %s" % row)


## waits for the yo-yo spider at cell x to be hanging quietly at the top, then `delay` more ticks
func after_spider(cell_x: float, delay: int) -> void:
	var spider := nearest("Spider", Vector2(cell_x, 12.0))
	await until(func() -> bool: return spider.state_name() != &"STAND", 400)
	await until(func() -> bool: return spider.state_name() == &"STAND", 400)
	await wait(delay)


func play_well() -> bool:
	await after_spider(217.5, first_spider_delay)
	if not await run_to(216.6, 1, 600) or not await leap(216.6, 215.8, 211.0, 27.0, 209.0, 214.0):
		return false
	if not await leap(209.5, 212.25, 218.0, 24.0, 216.0, 221.0) or not await leap(220.0, 218.5, 211.0, 21.0, 209.0, 214.0):
		return false
	return await leap(209.5, 212.25, 218.5, 18.0, 217.0, 221.0)


func play_upper_well() -> bool:
	await after_spider(215.5, second_spider_delay)
	if not await leap(220.0, 217.75, 211.0, 15.0, 209.0, 214.0):
		return false
	if not await leap(209.5, 211.5, 218.0, 12.0, 216.0, 221.0):
		return false
	return await leap(217.0, 218.5, 224.0, 9.0, 221.0, 228.0)


## waits for the blade of a vertical saw to climb through `level`
func until_rising_through(saw: RailSaw, level_y: float) -> void:
	var last := saw.blade_position().y
	for i in 400:
		await step()
		var now := saw.blade_position().y
		if last > level_y and now <= level_y:
			return
		last = now


func play_gallery() -> bool:
	if not await run_to(151.4, 1, 300):
		return false
	await stand_at(151.4)
	if not await light_from_afar(158.5, 24.0):
		return false
	if not await leap(146.5, 150.0, 155.5, 27.0, 153.0, 158.0) or not await leap(153.8, 155.3, 159.5, 25.0, 158.0, 162.0):
		return false
	if not await leap(159.6, 160.3, 166.5, 26.0, 164.0, 170.0):
		return false
	await stand_at(169.3)
	if not await light_from_afar(182.5, 24.0):
		return false
	if not await leap(166.0, 167.5, 174.5, 24.0, 172.0, 178.0):
		return false
	var saw := nearest("RailSaw", Vector2(179.0, 20.0)) as RailSaw
	hold(0)
	await until_rising_through(saw, saw_level)
	if not await leap(173.0, 175.8, 183.5, 25.0, 182.0, 186.0) or not await leap(183.5, 185.0, 190.5, 28.0, 188.0, 194.0):
		return false
	if not await light_from_afar(195.5, 25.0):
		return false
	hold(0)
	var saw2 := nearest("RailSaw", Vector2(192.0, 20.0)) as RailSaw
	await until_rising_through(saw2, saw_level)
	if not await leap(189.5, 191.3, 196.5, 26.0, 195.5, 198.0):
			return false
	return await leap(196.5, 197.2, 201.0, 30.0, 199.0, 207.0, 240)


func _candle() -> bool:
	return await cross_the_candles() and await run_on_to_the_checkpoint(1)


func cross_the_candles() -> bool:
	if not await stand_at(582.5):
		return false
	var saw := nearest("RailSaw", Vector2(587.0, -5.0)) as RailSaw
	var per_tick := saw.speed / float(Engine.physics_ticks_per_second)
	await until(func() -> bool: return fposmod(per_tick * float(saw.tick_count() - candle_tick), saw.cycle_length()) < per_tick, 400)
	hold(1)
	await until(func() -> bool: return cell().x >= 587.0, 120)
	await jump()
	await until(func() -> bool: return cell().x >= 596.0, 120)
	await jump()
	await apex()
	await dash(Vector2i(1, 0))
	return await until(func() -> bool: return player().is_on_floor() and cell().x > 605.0, 120)
