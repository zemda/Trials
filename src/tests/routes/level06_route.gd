extends LevelRoute
## Level 6 "Updraft"

const GRAVITY := 980.0
const AIR_ACCEL := 300.0
const AIR_DRAG := 300.0
const RUN := 220.0
const JUMP := -370.0
const START_TICKS := 420
const RUNGS := [[19.4, 22.6, 35.5, -70, 1.0], [37.6, 34.4, 22.3, -73, -1.0], [22.6, 20.8, 5.5, -76, -1.0], [4.4, 7.6, 20.5, -79, 1.0], [19.4, 22.6, 35.5, -82, 1.0]]
const CLIMBS := [[12.0, 16.5, -125, 14.0, 20.0], [14.6, 5.5, -132, 2.0, 9.8], [9.4, 16.5, -139, 14.0, 20.0], [14.6, 5.5, -146, 2.0, 9.8], [9.4, 16.5, -153, 14.0, 20.0]]

var ctl: PhaseController
var swaps := 0
var jumps := 0
var longest_wait := 0


func _init() -> void:
	super("res://levels/level06/Level06.tscn")
	leg("breath", _breath)
	leg("two colours", _two_colours, Vector2(42.5, -16))
	leg("silk gate", _silk_gate, Vector2(6.5, -31))
	leg("weathervane", _weathervane, Vector2(40.5, -64))
	leg("lock", _lock, Vector2(48.5, -85))
	leg("thermal", _thermal, Vector2(30.5, -118))
	leg("two lids", _two_lids, Vector2(40.5, -182))
	leg("summit", _summit, Vector2(17.5, -201))


func enter(loaded: Node) -> void:
	await super(loaded)
	ctl = level.get_node("PhaseController")
	swaps = 0
	if not ctl.swapped.is_connected(_count_swap):
		ctl.swapped.connect(_count_swap)
	if not player().jumped.is_connected(_count_jump):
		player().jumped.connect(_count_jump)


func _count_swap(_group: int) -> void:
	swaps += 1


func _count_jump() -> void:
	jumps += 1


func _breath() -> bool:
	await wait_at_the_start(START_TICKS)
	return await play_breath() and await walk_to_the_checkpoint()


func _two_colours() -> bool:
	return await play_two_colours() and await walk_to_the_checkpoint()


func _silk_gate() -> bool:
	return await play_silk_gate() and await walk_to_the_checkpoint()


func _weathervane() -> bool:
	return await play_weathervane() and await run_on_to_the_checkpoint(1)


func _lock() -> bool:
	return await play_lock() and await play_lock_exit() and await walk_to_the_checkpoint()


func _thermal() -> bool:
	return await play_thermal() and await play_kite() and await play_kite_exit() and await walk_to_the_checkpoint()


func _two_lids() -> bool:
	return await play_two_lids() and await walk_to_the_checkpoint()


func _summit() -> bool:
	return await play_summit() and await run_to_the_exit()


func until_dead(max_frames := 400) -> bool:
	for i in max_frames:
		if player().is_dead:
			return true
		await step()
	return player().is_dead


## Where the feet come down on `row` when `input` is held from now on, following the wind; INF when they never do.
func predict_landing(input: int, row: float, frame_offset := 0) -> float:
	var p := player().global_position
	var vx := player().velocity.x
	var vy := player().velocity.y
	if player().is_on_floor():
		vy = JUMP
	var wind_vx: float = player().wind.air_speed
	var floor_y := row * T - FEET
	var dt := 1.0 / Engine.physics_ticks_per_second
	var frame := Engine.get_physics_frames() + frame_offset
	var rising_through := p.y > floor_y
	for i in 240:
		var wind := WindZone.wind_at(p + Vector2(0.0, -13.0), frame + i)
		if wind.x == 0.0:
			wind_vx = move_toward(wind_vx, 0.0, AIR_DRAG * dt)
		else:
			wind_vx += wind.x * dt
		vy += wind.y * dt
		var next := p + Vector2(vx + wind_vx, vy) * dt
		vy += GRAVITY * dt
		if input != 0:
			vx = move_toward(vx, RUN * input, AIR_ACCEL * dt)
		else:
			vx = move_toward(vx, 0.0, AIR_DRAG * dt)
		if vy > 0.0 and p.y <= floor_y and next.y >= floor_y and not rising_through:
			return next.x / T
		if p.y < floor_y:
			rising_through = false
		p = next
	return INF


func steer_onto(target_x: float, row: float) -> void:
	var best := 0
	var best_miss := INF
	for input in [0, 1, -1]:
		var miss := absf(predict_landing(input, row) - target_x)
		if miss < best_miss - 0.05:
			best_miss = miss
			best = input
	hold(best)


## Jumps (a real jump, so the phase blocks swap) and steers onto `row` near target_x; with rise_above it first goes straight up.
func leap(target_x: float, row: float, min_x := -INF, max_x := INF, max_frames := 200, rise_above := INF) -> bool:
	await between_ticks()
	press("move_up")
	var before := jumps
	var left_ground := false
	var rising := rise_above != INF
	for i in max_frames:
		if rising and (cell().y < rise_above or (left_ground and player().velocity.y > 0.0)):
			rising = false
		if rising:
			hold(0)
		else:
			steer_onto(target_x, row)
		await step()
		if jumps > before:
			release_jump_after_the_peak()
		if deaths > 0:
			return false
		if not player().is_on_floor():
			left_ground = true
		elif left_ground or i > 8:
			release("move_up")
			if landed_on(row, min_x, max_x):
				return true
			if i > 8:
				return false
	release("move_up")
	return false


## the jump is pressed a little before edge_x, as it takes effect a tick or two later
func run_leap(edge_x: float, target_x: float, row: float, min_x := -INF, max_x := INF) -> bool:
	var direction := 1 if edge_x > cell().x else -1
	if not await run_to(edge_x - 0.4 * direction, direction, 120):
		return false
	return await leap(target_x, row, min_x, max_x)


## steers an airborne player (sprung, blown or falling) onto `row` near target_x
func glide(target_x: float, row: float, min_x := -INF, max_x := INF, max_frames := 300) -> bool:
	for i in max_frames:
		if level.is_completed():
			return true
		steer_onto(target_x, row)
		await step()
		if deaths > 0:
			return false
		if i > 5 and player().is_on_floor():
			hold(0)
			return landed_on(row, min_x, max_x)
	hold(0)
	return false


## a hop straight up on plain ground
func hop() -> bool:
	hold(0)
	await between_ticks()
	press("move_up")
	var left := false
	for i in 20:
		await step()
		if not player().is_on_floor():
			left = true
			break
	release("move_up")
	return left and await until(func() -> bool: return player().is_on_floor(), 120)


func set_colour(group: int) -> bool:
	if ctl.group == group:
		return true
	if not await hop():
		return false
	await wait(2)
	return ctl.group == group


func wind_near(at: Vector2) -> WindZone:
	var best: WindZone = null
	for node in level.get_children():
		if node is WindZone and (best == null or node.global_position.distance_to(at * T) < best.global_position.distance_to(at * T)):
			best = node
	return best


func spider_near(at: Vector2) -> Spider:
	var best: Spider = null
	for enemy in level.get_node("Enemies").get_children():
		if enemy is Spider and (best == null or enemy.home.distance_to(at * T) < best.home.distance_to(at * T)):
			best = enemy
	return best


func rope_near(at: Vector2) -> Rope:
	return nearest("Rope", at)


## ticks until a yo-yo spider starts its next tell, 0 while it is down or tensing
func yoyo_quiet_ticks(spider: Spider) -> int:
	if spider.state != Spider.State.STAND:
		return 0
	var due := posmod(spider._yoyo_ticks - spider._ticks(spider.warn_time), spider._yoyo_ticks)
	return posmod(due - (spider._tick + spider._yoyo_offset), spider._yoyo_ticks)


## ticks the gust keeps blowing at least `share` of full strength along `direction` from now on
func gust_left(zone: WindZone, direction: float, share := 0.95, horizon := 240) -> int:
	var now := Engine.get_physics_frames()
	for k in horizon:
		if zone._signed_envelope(now + k) * direction < share:
			return k
	return horizon


func lull_starts(zone: WindZone) -> bool:
	var now := Engine.get_physics_frames()
	return zone._signed_envelope(now) < 0.05 and zone._signed_envelope(now - 2) >= 0.05


func abseiler_clear(spider: Spider) -> bool:
	return abseil_up_ticks(spider) > 25


func abseil_up_ticks(spider: Spider) -> int:
	if spider.surface_normal.y < Spider.CEILING or not spider.state in [Spider.State.STAND, Spider.State.WALK, Spider.State.PAUSE]:
		return 0
	return maxi(spider._ticks(spider.abseil_wait) - spider._perch_ticks, 0) + spider._ticks(spider.warn_time)


func spider_hit(spider: Spider) -> Vector2:
	return spider.body_transform() * Spider.HIT_CENTER / T


func spiders() -> Array:
	return level.find_children("*", "Spider", true, false)


## rides the swing without pumping and jumps off where it turns on the `direction` side
func let_go_at_the_turn(rope: Rope, direction: int, max_frames := 600) -> bool:
	hold(0)
	var anchor_x := rope.global_position.x
	for i in max_frames:
		var side := (player().global_position.x - anchor_x) * direction
		if side > 8.0 and player().velocity.x * direction <= 0.0:
			press("jump_off_rope")
			hold(direction)
			await step()
			release("jump_off_rope")
			return true
		await step()
		if deaths > 0 or not rope.is_held():
			return false
	return false


func rope_tip(rope: Rope) -> Vector2:
	var points := rope.point_positions()
	return points[points.size() - 1] / T


func ride_to(rope: Rope, direction: int, min_x: float, max_row: float, max_frames := 1200) -> bool:
	var last := 0
	for i in max_frames:
		var moving := signi(roundi(player().velocity.x / 5.0))
		if last == direction and moving != direction and (cell().x - min_x) * direction >= 0.0 and cell().y <= max_row:
			press("jump_off_rope")
			hold(direction)
			await step()
			release("jump_off_rope")
			return true
		if moving != 0:
			last = moving
		hold(moving)
		await step()
		if deaths > 0 or not rope.is_held():
			return false
	return false


func run_to_the_exit() -> bool:
	hold(1)
	var done := await until(func() -> bool: return level.is_completed(), 240)
	return done or fail("summit: the exit is not reached %s" % where())


func hook_point_body() -> Vector2:
	var hook_point: Node2D = level.find_children("*", "HookPoint", true, false).back()
	var body: Vector2 = hook_point.get_node("CollisionShape2D").global_position
	var from := player().global_position
	var view := screen_rect().grow(-8.0)
	var along := (body - from).normalized()
	var reach := from.distance_to(body)
	for edge in [view.position, view.end]:
		for axis in 2:
			var t: float = (edge[axis] - from[axis]) / along[axis] if along[axis] != 0.0 else INF
			if t > 0.0:
				reach = minf(reach, t)
	return from + along * reach


func play_breath() -> bool:
	if not await stand_at(18.2):
		return fail("breath: stand at the start %s" % where())
	if not await leap(21.5, -6, 19.0, 28.0, 200, -6.6):
		return fail("breath: up the first updraught %s" % where())
	if not await run_to(27.2, 1, 120):
		return fail("breath: run to the edge %s" % where())
	if not await leap(42.0, -9, 39.0, 52.0):
		return fail("breath: across to row -9 %s" % where())
	if not await stand_at(45.7):
		return fail("breath: stand under the second updraught %s" % where())
	var gust := wind_near(Vector2(48, -17))
	var blowing := func() -> bool:
		var now := Engine.get_physics_frames()
		return gust._signed_envelope(now) > 0.95 and gust._signed_envelope(now + 40) > 0.95
	if not await until(blowing, 400):
		return fail("breath: the gust never comes")
	return await leap(42.5, -16, 8.0, 45.0, 200, -16.6) or fail("breath: onto the first flag %s" % where())


func play_two_colours() -> bool:
	if not await stand_at(42.5):
		return fail("two colours: stand at the flag %s" % where())
	if not await set_colour(1):
		return fail("two colours: amber turns solid on the first jump")
	for s: Array in [[41.0, 37.2, -19], [34.2, 30.2, -22], [27.2, 23.2, -25], [20.2, 16.2, -28], [13.2, 8.5, -31]]:
		if not await run_leap(s[0], s[1], s[2], s[1] - 8.0, s[1] + 1.0):
			return fail("two colours: the step up to row %.0f %s" % [s[2], where()])
	return true


func play_spring() -> bool:
	if not await set_colour(1):
		return fail("silk gate: cyan made solid before the spring")
	hold(-1)
	if not await until(func() -> bool: return player().velocity.y < -500.0, 200):
		return fail("silk gate: the spring launches %s" % where())
	return await glide(5.8, -43, 5.0, 10.0) or fail("silk gate: land on the cyan ledge %s" % where())


func play_silk_gate() -> bool:
	if not await play_spring():
		return false
	if not await run_leap(9.7, 14.5, -46, 13.0, 18.0):
		return fail("silk gate: onto the first gallery ledge %s" % where())
	for h: Array in [[17.5, 23.0, -48, Vector2(19, -54)], [25.5, 31.0, -50, Vector2(27, -56)], [33.5, 39.0, -52, Vector2(35, -58)]]:
		if not await stand_at(h[0] - 1.0):
			return fail("silk gate: wait before the gap %s" % where())
		var spider := spider_near(h[3])
		if not await until(func() -> bool: return yoyo_quiet_ticks(spider) > 20, 400):
			return fail("silk gate: the spider at %.0f climbs back" % h[3].x)
		if not await run_to(h[0], 1, 60):
			return fail("silk gate: run to the gap %s" % where())
		if not await leap(h[1], h[2], h[1] - 2.5, h[1] + 8.0):
			return fail("silk gate: over the gap to %.0f %s" % [h[1], where()])
	hold(1)
	if not await until(func() -> bool: return player().velocity.y < -500.0, 200):
		return fail("valve: the springs launch %s" % where())
	hold(0)
	await until(func() -> bool: return cell().y < -65.0, 120)
	return await glide(42.0, -64, 2.0, 44.5) or fail("valve: land on the deck %s" % where())


## up the rungs, each jump on the gust that blows towards the next rung; the abseiler must be up before the middle rung
func play_weathervane() -> bool:
	var vane := wind_near(Vector2(20, -74))
	var spider := spider_near(Vector2(19.5, -78))
	if not await stand_at(30.0):
		return fail("weathervane: stand on the deck %s" % where())
	var calm := func() -> bool: return gust_left(vane, 1.0, 0.1) == 0 and gust_left(vane, -1.0, -0.1) > 50
	if not await until(calm, 600):
		return fail("weathervane: the vane never calms")
	if not await run_leap(25.8, 21.0, -67, 18.5, 23.5):
		return fail("weathervane: onto the first rung %s" % where())
	longest_wait = 0
	for r: Array in RUNGS:
		if not await stand_at(r[0]):
			return fail("weathervane: stand on the rung %s" % where())
		var crossing_middle := absf(cell().y + 73.0) < 0.3
		var waited := Engine.get_physics_frames()
		var ready := func() -> bool: return gust_left(vane, r[4], 0.6) >= 45 and (not crossing_middle or abseiler_clear(spider))
		if not await until(ready, 1200):
			return fail("weathervane: no gust towards row %d" % r[3])
		longest_wait = maxi(longest_wait, Engine.get_physics_frames() - waited)
		if not await run_leap(r[1], r[2], r[3], r[2] - 2.5, r[2] + 2.5):
			return fail("weathervane: the jump to row %d %s" % [r[3], where()])
	if not await stand_at(34.5):
		return fail("weathervane: stand on the top rung %s" % where())
	return await run_leap(36.0, 41.0, -85, 39.0, 52.0) or fail("weathervane: onto the landing %s" % where())


func play_lock() -> bool:
	if not await stand_at(50.5):
		return fail("lock: stand at the flag %s" % where())
	if not await set_colour(0):
		return fail("lock: amber made solid")
	for s: Array in [[48.8, 44.0, -88, 41.5, 46.0], [45.6, 49.5, -91, 47.5, 52.0], [48.4, 44.5, -94, 41.5, 46.0]]:
		if not await run_leap(s[0], s[1], s[2], s[3], s[4]):
			return fail("lock: the step up to row %d %s" % [s[2], where()])
	var rope := rope_near(Vector2(39, -103))
	var before := swaps
	if not await run_to(41.8, -1, 60):
		return fail("lock: run to the rope %s" % where())
	if not await grab(rope):
		return fail("lock: grab the rope %s" % where())
	if swaps != before or ctl.group != 1:
		return fail("lock: grabbing the rope must not swap the colour")
	if not await climb(rope, 40.0):
		return fail("lock: climb the rope %s" % where())
	if not await let_go_at_the_turn(rope, -1):
		return fail("lock: let go at the turn %s" % where())
	return await glide(35.0, -100, 33.0, 37.0) or fail("lock: land past the rope %s" % where())


func play_lock_exit() -> bool:
	if not await stand_at(36.6):
		return fail("lock exit: stand at the end %s" % where())
	if not await run_leap(34.6, 26.0, -104, 20.0, 28.0):
		return fail("lock exit: onto row -104 %s" % where())
	hold(-1)
	if not await until(func() -> bool: return player().velocity.y < -500.0, 200):
		return fail("lock exit: the valve launches %s" % where())
	hold(0)
	await until(func() -> bool: return cell().y < -119.0, 120)
	return await glide(30.0, -118, 26.5, 51.0) or fail("lock exit: land on the ledge %s" % where())


func play_thermal() -> bool:
	var zone := wind_near(Vector2(12, -135))
	if not await run_leap(26.2, 19.0, -118, 16.0, 21.5):
		return fail("thermal: onto the foot of the thermal %s" % where())
	if not await stand_at(19.0):
		return fail("thermal: stand at the foot %s" % where())
	if not await set_colour(0):
		return fail("thermal: amber made solid")
	for c: Array in CLIMBS:
		if not await stand_at(c[0]):
			return fail("thermal: stand at the jump %s" % where())
		if not await until(func() -> bool: return gust_left(zone, 1.0) >= 50, 400):
			return fail("thermal: no gust to ride")
		if not await leap(c[1], c[2], c[3], c[4]):
			return fail("thermal: the climb to row %d %s" % [c[2], where()])
	return true


func play_kite() -> bool:
	var rope := rope_near(Vector2(34, -166))
	if not await stand_at(18.0):
		return fail("kite: stand at the ledge %s" % where())
	if not await until(func() -> bool: return rope_tip(rope).x < 19.0, 600):
		return fail("kite: the kite never comes over the ledge")
	press("move_up")
	if not await grab(rope):
		return fail("kite: grab the rope %s" % where())
	if not await climb(rope, 160.0):
		return fail("kite: climb the rope %s" % where())
	if not await ride_to(rope, 1, 44.0, -159.5):
		return fail("kite: ride the kite across %s" % where())
	return await glide(46.5, -160, 45.0, 48.0) or fail("kite: land on the ledge %s" % where())


func play_kite_exit() -> bool:
	hold(1)
	if not await until(func() -> bool: return player().velocity.y < -500.0, 200):
		return fail("kite exit: the valve launches %s" % where())
	hold(0)
	await until(func() -> bool: return player().velocity.y > 0.0, 120)
	return await glide(45.0, -182, 36.0, 48.4) or fail("kite exit: land on the ledge %s" % where())


func play_two_lids() -> bool:
	if not await stand_at(39.0):
		return fail("two lids: stand on the ledge %s" % where())
	if not await set_colour(1):
		return fail("two lids: cyan made solid")
	if not await stand_at(41.0):
		return fail("two lids: back to the corner %s" % where())
	if not await run_to(36.8, -1, 120):
		return fail("two lids: run to the wall %s" % where())
	press("move_up")
	if not await until(func() -> bool: return not player().is_on_floor(), 60):
		return fail("two lids: the jump did not start")
	if not await until(func() -> bool: return cell().y < -191.4 and player().is_on_wall_only(), 150):
		return fail("two lids: no wall to push off %s" % where())
	var before := swaps
	release("move_left")
	press("move_right")
	await until(func() -> bool: return swaps > before, 4)
	if swaps != before + 1 or ctl.group != 1:
		return fail("two lids: the wall jump must swap the colour once")
	hold(0)
	await until(func() -> bool: return player().velocity.y > -150.0, 120)
	release("move_up")
	return await glide(20.0, -201, 14.0, 29.4) or fail("two lids: land on the shelf %s" % where())


func play_summit() -> bool:
	var spider := spider_near(Vector2(10, -213))
	var gust := wind_near(Vector2(37, -223))
	if not await stand_at(18.8):
		return fail("summit: stand on the shelf %s" % where())
	if not await set_colour(0):
		return fail("summit: amber made solid so the cyan ledge turns solid")
	if not await stand_at(23.0):
		return fail("summit: wait for the spider %s" % where())
	var away := func() -> bool: return spider.swing_angle_now > deg_to_rad(35.0) and spider._omega < 0.0
	if not await until(away, 400):
		return fail("summit: the spider never swings away")
	if not await run_leap(19.4, 12.0, -205, 10.0, 14.0):
		return fail("summit: onto the cyan ledge %s" % where())
	if not await run_leap(13.5, 22.0, -209, 20.0, 28.0):
		return fail("summit: up onto the roof %s" % where())
	if not await stand_at(27.0):
		return fail("summit: stand on the roof %s" % where())
	if not await until(lull_starts.bind(gust), 400):
		return fail("summit: the gust never dies down")
	return await swing_over_the_summit()


func swing_over_the_summit() -> bool:
	if not await shoot(hook_point_body()):
		return false
	if not await hooked_within(60):
		await let_go()
		return fail("summit: the hook misses the point")
	var over := func() -> bool: return cell().x > 46.4 and cell().y < -223.5
	if not await until(over, 240):
		await let_go()
		return fail("summit: the swing does not carry over %s" % where())
	await let_go()
	return await glide(48.0, -223, 46.0, 52.0) or fail("summit: land on the summit %s" % where())
