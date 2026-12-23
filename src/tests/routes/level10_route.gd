extends LevelRoute
## Level 10 "Thermal"

const GLIDE_SLACK := 3.0
const COYOTE_TICKS := 14
## the rows the first and the second column are left at
const CHIMNEY_EXITS := Vector2(0.0, -22.0)
const CHIMNEY_DELAY := 17
const CHIMNEY_SYNC_ROW := -9.0
const DESCENT_WAIT := 137
const DESCENT_SYNC_X := 561.0
const DESCENT_LEFT := 552.0
const DESCENT_RIGHT := 567.0
const DESCENT_CROSS_ROW := 63.0
const KITE_RELEASE_DEG := 40.0
const SHOT_REACH := 230.0
var dive_ticks := DIVE_TICKS
const KITE_LETGO := 17.0
const GALLERY_LANDING := Vector2(393.5, 12.0)
const DIVE_TICKS := 14
const GUST_PROBE := Vector2(168.0, -24.0)
const GUST_OFFSET := 6
const THERMAL_X := 382.0
const THERMAL_EXIT_ROW := 8.0
const PLANK_ROW := 10.35
const DECK_HALF := 1.5
## deck centre window and direction (1 right, -1 left) to leave the ledge and each deck at
const FERRY_WINDOWS: Array[Vector3] = [Vector3(218.0, 222.0, -1.0), Vector3(228.0, 230.0, 1.0), Vector3(250.0, 252.0, -1.0), Vector3(282.0, 283.0, 1.0)]

var _deck_last := 0.0
var _seen_shots: Array[int] = []
var _dive_left := 0


func _init() -> void:
	super("res://levels/level10/Level10.tscn")
	leg("shrine", _shrine)
	leg("first glides", _first_glides, Vector2(22.5, 0))
	leg("chimney", _chimney, Vector2(88.5, 11))
	leg("crosswind", _crosswind, Vector2(142.5, -24))
	leg("ferry", _ferry, Vector2(188.5, -14))
	leg("gallery", _gallery, Vector2(320.5, 16))
	leg("kite", _kite, Vector2(404.5, 30))
	leg("kite again", _kite_again, Vector2(473.5, 34))
	leg("descent", _descent, Vector2(527.5, 40))
	leg("exit", _exit, Vector2(568.5, 84))


## a respawn skips the shrine, which the player has long passed
func respawn_at(index: int) -> void:
	await super(index)
	if index > 0:
		player().abilities.grant(AbilityCatalog.flag(PlayerAbilities.GLIDE))


func _shrine() -> bool:
	return await play_shrine() and await run_on_to_the_checkpoint(1)


func _first_glides() -> bool:
	return await play_first_glides() and await walk_to_the_checkpoint()


func _crosswind() -> bool:
	return await play_crosswind() and await walk_to_the_checkpoint()


func _gallery() -> bool:
	return await play_gallery() and await walk_to_the_checkpoint()


func _kite() -> bool:
	return await play_kite(Vector2(418, 24), Vector2(446, 20), 411.0, 473.0, 34) and await walk_to_the_checkpoint()


func _kite_again() -> bool:
	return await play_kite(Vector2(484, 20), Vector2(506, 16), 475.3, 531.5, 40) and await walk_to_the_checkpoint()


func _descent() -> bool:
	return await play_descent(DESCENT_WAIT) and await run_on_to_the_checkpoint(1)


func _exit() -> bool:
	hold(0)
	await wait(60)
	return await run_on_to_the_checkpoint(1)


func _ferry() -> bool:
	return await play_ferry() and await walk_to_the_checkpoint()


func _chimney() -> bool:
	return await play_chimney() and await run_on_to_the_checkpoint(1)


func play_shrine() -> bool:
	return await run_to(14.0, 1, 300) or fail("shrine: reach it")


## holds the glide and steers toward target_x until done
func fly(target: Variant, done: Callable, max_frames := 600, each_tick := Callable()) -> bool:
	var data := player().movement_data
	for i in max_frames:
		var goal: float = target.call() if target is Callable else target
		var dx := (goal - cell().x) * T
		var vx := player().velocity.x
		var braking := vx * absf(vx) / (2.0 * data.glide_resistance)
		if not each_tick.is_valid() or not each_tick.call():
			hold(1 if dx - braking > GLIDE_SLACK else (-1 if dx - braking < -GLIDE_SLACK else 0))
		await step()
		if interrupted():
			return false
		if i > 5 and done.call():
			return true
	return false


func glide_onto(target_x: float, row: float, min_x := -INF, max_x := INF, max_frames := 600) -> bool:
	var landed := await fly(target_x, func() -> bool: return player().is_on_floor(), max_frames)
	hold(0)
	release("move_up")
	return landed and landed_on(row, min_x, max_x)


func play_chimney(delay := CHIMNEY_DELAY) -> bool:
	var saw: RailSaw = nearest("RailSaw", Vector2(104.0, -9.0))
	var high := func() -> bool: return saw.blade_position().y / T < CHIMNEY_SYNC_ROW
	await until(high, 600)
	await until(func() -> bool: return not high.call(), 600)
	await wait(delay)
	if not await run_to(96.4, 1, 120):
		return fail("chimney: reach the edge %s" % where())
	await jump()
	if not await fly(99.5, func() -> bool: return cell().y < CHIMNEY_EXITS.x):
		return fail("chimney: ride the first column %s" % where())
	if not await glide_onto(109.0, -6, 106.0, 114.0):
		return fail("chimney: land on the first ledge %s" % where())
	await release_inputs()
	if not await run_to(114.0, 1, 120):
		return fail("chimney: reach the second column")
	await jump()
	if not await fly(117.5, func() -> bool: return cell().y < CHIMNEY_EXITS.y):
		return fail("chimney: ride the second column %s" % where())
	if not await glide_onto(126.0, -24, 122.0, 139.0):
		return fail("chimney: land on the high ledge %s" % where())
	return true


## walks off the ledge and starts the glide once the coyote time is spent
func step_off_and_glide(edge_x: float) -> bool:
	if not await run_to(edge_x, 1, 200):
		return false
	await until(func() -> bool: return not player().is_on_floor(), 30)
	await wait(COYOTE_TICKS)
	press("move_up")
	return true


func gust_blowing() -> bool:
	return WindZone.wind_at(GUST_PROBE * T).x != 0.0


## stands at the edge until the headwind drops, then waits the given ticks before stepping off
func play_crosswind(offset := GUST_OFFSET) -> bool:
	if not await run_to(146.0, 1, 200):
		return fail("crosswind: walk to the edge %s" % where())
	hold(0)
	await until(gust_blowing, 300)
	await until(func() -> bool: return not gust_blowing(), 300)
	await wait(offset)
	if not await step_off_and_glide(148.6):
		return fail("crosswind: walk off the ledge %s" % where())
	return await glide_onto(186.0, -14, 181.0, 197.0) or fail("crosswind: land on the far ledge %s" % where())


func deck_near(cell_x: float, row: float) -> Node2D:
	return nearest("MovingPlatform", Vector2(cell_x, row)).get_node("base")


func deck_x(deck: Node2D) -> float:
	return deck.global_position.x / T + DECK_HALF


## glides after a moving deck, aiming where it will be when the glider arrives
func glide_onto_deck(deck: Node2D, row: float) -> bool:
	_deck_last = deck.global_position.x
	var aim := func() -> float:
		var speed := (deck.global_position.x - _deck_last) / T * Engine.physics_ticks_per_second
		_deck_last = deck.global_position.x
		var sink := maxf(row - cell().y, 0.0) * T / player().movement_data.glide_fall_speed
		return deck_x(deck) + speed * sink
	var landed := await fly(aim, func() -> bool: return player().is_on_floor())
	hold(0)
	release("move_up")
	return landed and absf(cell().y - row) < 0.3


## waits on the ledge until the deck is in [low, high] cells and moving that way (1 right, -1 left)
func wait_for_deck(deck: Node2D, low: float, high: float, direction: int) -> bool:
	hold(0)
	_deck_last = deck.global_position.x
	var ready := func() -> bool:
		var moved := deck.global_position.x - _deck_last
		_deck_last = deck.global_position.x
		return signf(moved) == direction and deck_x(deck) >= low and deck_x(deck) <= high
	return await until(ready, 600)


## stands on a deck until it is in the window, then runs off its right end and glides onto the next one
func ferry_hop(from: Node2D, to: Node2D, row: float, window: Vector3) -> bool:
	if not await wait_for_deck(from, window.x, window.y, int(window.z)):
		return fail("ferry: wait on the deck for row %d" % row)
	hold(1)
	var edge := func() -> bool: return cell().x >= from.global_position.x / T + DECK_HALF * 2.0 - 0.5
	if not await until(edge, 60):
		return fail("ferry: run to the deck's end")
	await jump()
	return await glide_onto_deck(to, row) or fail("ferry: land on the deck at row %d %s" % [row, where()])


func play_ferry(windows := FERRY_WINDOWS) -> bool:
	var first := deck_near(222.0, -6)
	if not await run_to(197.0, 1, 200):
		return fail("ferry: walk to the edge %s" % where())
	if not await wait_for_deck(first, windows[0].x, windows[0].y, int(windows[0].z)):
		return fail("ferry: wait for the first deck")
	if not await step_off_and_glide(198.6) or not await glide_onto_deck(first, -6):
		return fail("ferry: land on the first deck %s" % where())
	var second := deck_near(250.0, 0)
	var third := deck_near(282.0, 8)
	if not await ferry_hop(first, second, 0, windows[1]) or not await ferry_hop(second, third, 8, windows[2]):
		return false
	if not await wait_for_deck(third, windows[3].x, windows[3].y, int(windows[3].z)):
		return fail("seesaw: wait on the last deck")
	hold(1)
	await until(func() -> bool: return cell().x >= third.global_position.x / T + DECK_HALF * 2.0 - 0.5, 60)
	await jump()
	if not await glide_onto(302.5, PLANK_ROW, 301.5, 305.0):
		return fail("seesaw: land on the plank %s" % where())
	hold(1)
	await until(func() -> bool: return not player().is_on_floor(), 60)
	press("move_up")
	return await glide_onto(324.0, 16, 318.0, 334.0) or fail("seesaw: land on the exit ledge %s" % where())


## lets go of the glide for a few ticks whenever a new shot leaves a spitter
func dive_from_shots() -> bool:
	for node in level.get_children():
		if node is Projectile and not _seen_shots.has(node.get_instance_id()):
			_seen_shots.append(node.get_instance_id())
			_dive_left = dive_ticks
	if _dive_left > 0:
		_dive_left -= 1
		release("move_up")
	else:
		press("move_up")
	return false


func play_gallery(diving := true) -> bool:
	if not await run_to(336.0, 1, 200):
		return fail("gallery: walk to the edge %s" % where())
	await jump()
	var each_tick := dive_from_shots if diving else Callable()
	if not await fly(THERMAL_X, func() -> bool: return cell().y < THERMAL_EXIT_ROW, 900, each_tick):
		return fail("gallery: ride the thermal %s" % where())
	press("move_up")
	return await glide_onto(GALLERY_LANDING.x, GALLERY_LANDING.y, 388.0, 399.5, 600) or fail("gallery: land on the shelf %s" % where())


func swing_angle(rope: Rope) -> float:
	var offset: Vector2 = Rope.hands_of(player()) - rope.global_position
	return rad_to_deg(atan2(offset.x, offset.y))


## pumps with the swing and lets go moving right once past KITE_RELEASE_DEG
func pump_and_let_go(rope: Rope, max_frames := 900) -> bool:
	var previous := INF
	for i in max_frames:
		var moving := signi(roundi(player().velocity.x / 5.0))
		hold(moving if moving != 0 else 1)
		var angle := swing_angle(rope)
		if moving == 1 and absf(previous) < 90.0 and previous < KITE_RELEASE_DEG and angle >= KITE_RELEASE_DEG:
			await jump_off_rope(1)
			return true
		previous = angle
		await step()
		if interrupted():
			return false
	return false


func hook_body(point: Vector2) -> Vector2:
	return nearest("HookPoint", point).get_node("CollisionShape2D").global_position


## swing on the rope, let go on the rise, glide until the hook point is in reach, shoot it and swing on
func play_kite(rope_at: Vector2, hook_at: Vector2, jump_x: float, land_x: float, land_row: float) -> bool:
	var rope: Rope = nearest("Rope", rope_at + Vector2(0, 5))
	if not await run_and_jump_at(jump_x, 1) or not await grab(rope):
		return fail("kite: catch the rope %s" % where())
	if not await pump_and_let_go(rope):
		return fail("kite: let go of the rope %s" % where())
	press("move_up")
	var body := hook_body(hook_at)
	var in_reach := func() -> bool: return player().global_position.distance_to(body) < SHOT_REACH
	if not await fly(hook_at.x, in_reach, 300):
		return fail("kite: glide to the hook point %s" % where())
	if not await shoot(body) or not await hooked_within(60):
		await let_go()
		return fail("kite: shoot the hook point %s" % where())
	var over := func() -> bool: return cell().x > land_x - KITE_LETGO and player().velocity.x > 0.0
	if not await until(over, 240):
		await let_go()
		return fail("kite: swing out %s" % where())
	await let_go()
	press("move_up")
	return await glide_onto(land_x, land_row, land_x - 3.0, land_x + 3.0, 600) or fail("kite: land on the pillar %s" % where())


## the lane to steer for at each depth
func lane_at(row: float) -> float:
	return DESCENT_LEFT if row < DESCENT_CROSS_ROW else DESCENT_RIGHT


func play_descent(wait_ticks: int) -> bool:
	var first: RailSaw = nearest("RailSaw", Vector2(DESCENT_SYNC_X, 71.0))
	var second: RailSaw = nearest("RailSaw", Vector2(DESCENT_SYNC_X, 77.0))
	var left := func() -> bool: return first.blade_position().x / T < DESCENT_SYNC_X
	var ready := func() -> bool: return not left.call() and second.blade_position().x / T > DESCENT_SYNC_X
	await until(left, 600)
	await until(ready, 600)
	await wait(wait_ticks)
	if not await step_off_and_glide(547.6):
		return fail("descent: step off the ledge %s" % where())
	var target := func() -> float: return lane_at(cell().y)
	var landed := await fly(target, func() -> bool: return player().is_on_floor(), 1500)
	hold(0)
	release("move_up")
	return landed and landed_on(85, 564.0, 574.0) or fail("descent: land on the ledge %s" % where())


func play_first_glides() -> bool:
	if not await run_to(23.5, 1, 120):
		return fail("first glide: reach the edge %s" % where())
	await jump()
	if not await glide_onto(53.0, 6, 46.0, 61.0):
		return fail("first glide: land on the wide ledge %s" % where())
	if not await stand_at(61.0):
		return fail("first glide: cross the wide ledge")
	await jump()
	if not await glide_onto(90.0, 11, 85.0, 95.0):
		return fail("second glide: land on the narrow ledge %s" % where())
	return await stand_at(88.5)
