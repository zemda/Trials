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
const DESCENT_LAP := 480
const DESCENT_SYNC_TICK := 199
const DESCENT_LEFT := 552.0
const DESCENT_RIGHT := 567.0
const DESCENT_CROSS_ROW := 63.0
const KITE_RELEASE_DEG := 40.0
const SHOT_REACH := 230.0
var dive_ticks := DIVE_TICKS
const KITE_LETGO := 17.0
const GALLERY_LANDING := Vector2(393.5, 12.0)
const DIVE_TICKS := 14
const RIVER_CURTAINS: Array[Vector4] = [Vector4(607.0, 72.0, 622.0, 630.0), Vector4(639.0, 72.0, 648.5, 660.0), Vector4(669.0, 72.0, 678.5, 688.0)]
const RIVER_ISLAND := Vector2(701.0, 89.0)
const DIVE_FLOOR := 81.0
const RIVER_UPRIGHTS: Array[Vector4] = [Vector4(727.0, 70.0, 735.4, 731.0), Vector4(755.0, 69.0, 999.0, 759.0)]
const GUST_PROBE := Vector2(168.0, -24.0)
const GUST_OFFSET := 6
const HEIGHT_LEAD := 0.2
const RELAY_DEG := 45.0
const RELAY_PUMP := 300
const CONVOY_PITS: Array[float] = [713.0, 691.0, 669.0]
const RELAY_LETGO := Vector2(716.0, 1.0)
const THERMAL_X := 382.0
const THERMAL_EXIT_ROW := 8.0
const PLANK_ROW := 10.45
const DECK_HALF := 1.5
## deck centre window and direction (1 right, -1 left) to leave the ledge and each deck at
const FERRY_WINDOWS: Array[Vector3] = [Vector3(218.0, 222.0, -1.0), Vector3(228.0, 230.0, 1.0), Vector3(250.0, 252.0, -1.0), Vector3(282.0, 283.0, 1.0)]

var _deck_last := 0.0
var _seen_shots: Array[int] = []
var _dive_left := 0


func _init() -> void:
	super("res://levels/level10/Level10.tscn")
	leg("first thermals", _first_thermals)
	leg("gallery and kites", _gallery_and_kites, Vector2(320.5, 16))
	leg("descent and ferryman", _descent_and_ferryman, Vector2(527.5, 40))
	new_leg("the loop opens", _to_the_lamps, Vector2(866.5, 84))
	new_leg("lamps to kite relay", _to_the_wells, Vector2(806.5, 44))
	new_leg("wells and needle", _to_the_thermals, Vector2(737.5, 4))
	new_leg("flight home", _flight_home, Vector2(1036.5, 10))


## a respawn skips the shrine, which the player has long passed
func respawn_at(index: int) -> void:
	await super(index)
	if index > 0:
		player().abilities.grant(AbilityCatalog.flag(PlayerAbilities.GLIDE))


func _first_thermals() -> bool:
	return await play_shrine() and await play_first_glides() and await play_chimney() and await run_to(142.5, 1, 300) \
		and await play_crosswind() and await run_to(188.5, 1, 300) and await play_ferry() and await walk_to_the_checkpoint()


func _gallery_and_kites() -> bool:
	return await play_gallery() and await run_to(404.5, 1, 300) \
		and await play_kite(Vector2(418, 24), Vector2(446, 20), 411.0, 473.0, 34) and await run_to(473.5, 1, 300) \
		and await play_kite(Vector2(484, 20), Vector2(506, 16), 475.3, 531.5, 40) and await walk_to_the_checkpoint()


func _descent_and_ferryman() -> bool:
	return await play_descent(DESCENT_WAIT) and await stand_at(588.0, 600) \
		and await play_rivers() and await play_ferryman() and await walk_to_the_checkpoint()


func _to_the_lamps() -> bool:
	return await play_gale() and await play_flue() and await play_crossfire() and await play_stones() and await walk_to_the_checkpoint()


func _to_the_wells() -> bool:
	return await play_lamps() and await play_convoy() and await play_lung() and await play_kite_relay() \
		and await walk_to_the_checkpoint()


func _to_the_thermals() -> bool:
	return await play_wells() and await play_under_stones() and await play_needle() and await walk_to_the_checkpoint()


func _flight_home() -> bool:
	return await play_first_flight() and await play_second_flight() and await play_plunge()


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
func pump_and_let_go(rope: Rope, release_at := KITE_RELEASE_DEG, pumped := 0, max_frames := 900) -> bool:
	var previous := INF
	for i in max_frames:
		var moving := signi(roundi(player().velocity.x / 5.0))
		hold(moving if moving != 0 else 1)
		var angle := swing_angle(rope)
		if moving == 1 and absf(previous) < 90.0 and previous < release_at and angle >= release_at and i >= pumped:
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
	var ready := func() -> bool: return first._tick % DESCENT_LAP == DESCENT_SYNC_TICK
	await until(ready, 600)
	await wait(wait_ticks)
	if not await step_off_and_glide(547.6):
		return fail("descent: step off the ledge %s" % where())
	var target := func() -> float: return lane_at(cell().y)
	var landed := await fly(target, func() -> bool: return player().is_on_floor(), 1500)
	hold(0)
	release("move_up")
	return landed and landed_on(85, 564.0, 574.0) or fail("descent: land on the ledge %s" % where())


func soar(target_x: Variant, done: Callable, folded := Callable(), max_frames := 900) -> bool:
	var cloak := func() -> bool:
		if folded.is_valid() and folded.call():
			release("move_up")
		else:
			press("move_up")
		return false
	return await fly(target_x, done, max_frames, cloak)


func keeps_under(row: float) -> Callable:
	return func() -> bool: return cell().y + player().velocity.y * HEIGHT_LEAD / T < row


func under_a_curtain(row: float, dive_x: float, left: float) -> Callable:
	return func() -> bool:
		if cell().x > dive_x:
			return cell().x < left + 3.9 and cell().y < DIVE_FLOOR
		return keeps_under(row).call()


func ride(x: float, row: float, max_frames := 900) -> bool:
	return await soar(x, func() -> bool: return cell().y < row, Callable(), max_frames) \
			or fail("ride the updraft at %d %s" % [x, where()])


func play_rivers() -> bool:
	if not await run_to(599.0, 1, 300):
		return fail("rivers: walk through the tunnel %s" % where())
	await jump()
	for curtain: Vector4 in RIVER_CURTAINS:
		if not await ride(curtain.x, curtain.y + 4.0):
			return false
		var past := func() -> bool: return cell().x > curtain.w + 4.0
		if not await soar(curtain.w + 12.0, past, under_a_curtain(curtain.y, curtain.z, curtain.w)):
			return fail("rivers: pass under the curtain %s" % where())
		press("move_up")
	if not await glide_onto(RIVER_ISLAND.x, RIVER_ISLAND.y, 697.0, 706.0):
		return fail("rivers: reach the island %s" % where())
	if not await run_to(705.0, 1, 200):
		return fail("rivers: cross the island %s" % where())
	await jump()
	for upright: Vector4 in RIVER_UPRIGHTS:
		if not await ride(upright.x, upright.y + 4.0):
			return false
		var past := func() -> bool: return cell().x > upright.w + 4.4
		if not await soar(upright.w + 12.0, past, under_a_curtain(upright.y, upright.z, upright.w + 0.5)):
			return fail("rivers: pass over the upright %s" % where())
		if upright == RIVER_UPRIGHTS[0] and not await soar(750.0, func() -> bool: return cell().y > 77.0, func() -> bool: return true):
			return fail("rivers: drop into the stream below %s" % where())
	press("move_up")
	return await glide_onto(769.0, 72, 765.0, 773.0) or fail("rivers: land on the dock %s" % where())


func top_raft(low: float, high: float) -> Node2D:
	for platform in all_of("MovingPlatform"):
		var deck: Node2D = platform.get_node("base")
		var at := deck.global_position / T
		if absf(at.y - 72.0) < 1.5 and at.x >= low and at.x <= high:
			return deck
	return null


func raft_comes(low: float, high: float) -> Node2D:
	await until(func() -> bool: return top_raft(low, high) != null, 600)
	return top_raft(low, high)


func play_ferryman() -> bool:
	if not await run_to(771.0, 1, 400):
		return fail("ferryman: walk to the end of the dock %s" % where())
	hold(0)
	var deck: Node2D = await raft_comes(773.0, 774.6)
	if deck == null:
		return fail("ferryman: no raft at the dock")
	hold(1)
	await until(func() -> bool: return cell().x >= 772.3, 60)
	await jump()
	if not await fly(func() -> float: return deck_x(deck) + 0.4, func() -> bool: return player().is_on_floor(), 120):
		return fail("ferryman: hop onto the raft %s" % where())
	hold(0)
	await until(func() -> bool: return deck.global_position.x / T >= 778.0, 200)
	if not landed_on(72, 773.0, 784.0):
		return fail("ferryman: ride the raft %s" % where())
	hold(1)
	await until(func() -> bool: return cell().x >= deck.global_position.x / T + DECK_HALF * 2.0 + 0.3, 60)
	var past_wall := func() -> bool: return cell().y < 66.0 and cell().x > 790.0
	var dive := func() -> bool: return cell().x < 785.0 and cell().y < 82.0
	if not await soar(793.8, past_wall, dive):
		return fail("ferryman: dive under the wall %s" % where())
	var coming := func() -> bool: return top_raft(789.0, 794.5) != null
	if not await soar(793.8, coming, keeps_under(64.0)):
		return fail("ferryman: wait for a raft in the draught %s" % where())
	deck = top_raft(789.0, 794.5)
	var on_raft := func() -> bool: return player().is_on_floor()
	if not await soar(func() -> float: return deck_x(deck) + 1.0, on_raft, func() -> bool: return cell().y < 69.3):
		return fail("ferryman: come down on the raft %s" % where())
	release("move_up")
	hold(0)
	await until(func() -> bool: return deck.global_position.x / T >= 828.5, 600)
	if not landed_on(72, 795.0, 833.0):
		return fail("ferryman: stand through the gallery %s" % where())
	hold(1)
	await until(func() -> bool: return cell().x >= deck.global_position.x / T + DECK_HALF * 2.0 - 0.5, 60)
	await jump()
	if not await ride(837.5, 62.5):
		return false
	press("move_up")
	if not await glide_onto(857.0, 65, 841.0, 851.5):
		return fail("ferryman: onto the pillar %s" % where())
	if not await run_and_jump_at(850.5, 1, 200):
		return fail("ferryman: leave the pillar %s" % where())
	var down := func() -> bool: return player().is_on_floor()
	if not await soar(857.0, down, func() -> bool: return cell().y < 79.0) or not landed_on(84, 851.0, 873.0):
		return fail("ferryman: over the pillar to the second dock %s" % where())
	return await run_to(867.0, 1, 300) or fail("ferryman: walk to the flag %s" % where())


func folded_in(belts: Array[float]) -> Callable:
	return func() -> bool:
		return belts.any(func(left: float) -> bool: return cell().x > left - 0.6 and cell().x < left + 2.6)


func play_gale() -> bool:
	if not await run_to(872.2, 1, 400):
		return fail("gale: walk to the dock's end %s" % where())
	await jump()
	if not await ride(877.0, 64.0):
		return false
	var high := func() -> bool: return cell().x > 911.0
	if not await soar(914.0, high, folded_in([884.0, 894.0, 904.0])):
		return fail("gale: through the belts %s" % where())
	if not await ride(914.0, 64.0):
		return false
	var down := func() -> bool: return player().is_on_floor()
	if not await soar(930.0, down, folded_in([918.0])):
		return fail("gale: onto the ledge %s" % where())
	release("move_up")
	hold(0)
	return landed_on(84, 925.0, 937.0) or fail("gale: ledge %s" % where())


func drift(x: float, level: float) -> bool:
	var there := func() -> bool: return absf(cell().x - x) < 0.4 and absf(player().velocity.x) < 60.0
	return await soar(x, there, keeps_under(level)) or fail("flue: drift to column %d %s" % [x, where()])


func rise(x: float, level: float) -> bool:
	return await soar(x, func() -> bool: return cell().y < level + 1.0, keeps_under(level)) or fail("flue: rise to row %d %s" % [level, where()])


func play_flue() -> bool:
	if not await run_to(934.0, 1, 300):
		return fail("flue: walk into the shaft %s" % where())
	await jump()
	if not await drift(949.0, 82.0):
		return false
	for storey: Vector2 in [Vector2(939.0, 73.5), Vector2(949.0, 64.5), Vector2(940.8, 55.2)]:
		var hole := 949.0 if storey.x < 945.0 else 939.0
		if not await rise(hole, storey.y) or not await drift(storey.x, storey.y):
			return false
	var saw: RailSaw = nearest("RailSaw", Vector2(939.0, 48.0))
	var last: Array[float] = [0.0]
	var away := func() -> bool:
		var at := saw.blade_position().x / T
		var leaving: bool = at < last[0] and at < 938.6
		last[0] = at
		return leaving
	await soar(941.1, away, keeps_under(55.2))
	if not await rise(941.1, 44.0) or not await drift(949.0, 44.0) or not await rise(949.0, 38.0):
		return false
	return true


func play_crossfire() -> bool:
	var at := func(x: float) -> Callable: return func() -> bool: return cell().x < x
	if not await soar(921.0, at.call(923.0), keeps_under(38.5)):
		return fail("crossfire: out of the flue %s" % where())
	if not await ride(921.0, 33.5):
		return false
	for leg: Array in [[909.5, 900.0], [888.5, 879.0]]:
		if not await soar(leg[0], at.call(leg[0] + 0.7)):
			return fail("crossfire: over the upright %s" % where())
		var low := func() -> bool: return cell().y > 48.3
		if not await soar(leg[0], low, func() -> bool: return cell().y < 43.0):
			return fail("crossfire: drop between the walls %s" % where())
		if not await soar(leg[1] - 2.0, at.call(leg[1] + 1.0)):
			return fail("crossfire: under the hanging wall %s" % where())
		if not await ride(leg[1], 34.0):
			return false
	press("move_up")
	return await glide_onto(867.0, 40, 862.0, 871.0) or fail("crossfire: land on the ledge %s" % where())


func hop_left(target: float, row: float, fold_at := -INF) -> bool:
	await jump()
	var down := func() -> bool: return player().is_on_floor()
	if not await soar(target, down, func() -> bool: return cell().x < fold_at) or absf(cell().y - row) > 0.3:
		return false
	hold(0)
	release("move_up")
	return true


func play_stones() -> bool:
	var gust: WindZone = nearest("WindZone", Vector2(831.0, 31.0))
	var at_tick := func(tick: int) -> void:
		var there := func() -> bool: return posmod(Engine.get_physics_frames() - gust._base - tick, gust._cycle_ticks) < 6
		await until(there, 300)
	if not await run_to(862.2, -1, 300):
		return fail("stones: run along the ledge %s" % where())
	if not await hop_left(845.5, 42):
		return fail("stones: under the first stone %s" % where())
	await at_tick.call(-30)
	if not await run_to(844.3, -1, 100) or not await hop_left(831.5, 42, 838.8):
		return fail("stones: under the second stone %s" % where())
	await at_tick.call(135)
	if not await run_to(830.3, -1, 100) or not await hop_left(815.5, 44):
		return fail("stones: under the third stone %s" % where())
	await wait(120)
	return await run_to(805.5, -1, 300) or fail("stones: through the gate %s" % where())


func fly_line(line: Array[Vector2], done: Callable, ahead := 2.0) -> bool:
	var above := func() -> bool:
		var x := cell().x + (ahead if line[0].x < line[-1].x else -ahead)
		var row := line[0].y
		for i in line.size() - 1:
			var share := inverse_lerp(line[i].x, line[i + 1].x, x)
			if share >= 0.0:
				row = lerpf(line[i].y, line[i + 1].y, minf(share, 1.0))
		return cell().y + player().velocity.y * HEIGHT_LEAD / T < row
	return await soar(line[-1].x + (3.0 if line[0].x < line[-1].x else -3.0), done, above, 1500)


func play_needle() -> bool:
	var line: Array[Vector2] = [Vector2(900, 16), Vector2(908, 15.5), Vector2(916, 13.5), Vector2(924, 9.5), Vector2(930, 8.5), Vector2(936, 9.5), Vector2(944, 13.5), Vector2(952, 16.3), Vector2(958, 16), Vector2(968, 11.5), Vector2(976, 7.5), Vector2(982, 5), Vector2(988, 4.5), Vector2(993, 5.5), Vector2(1001, 9.5), Vector2(1005, 9.5), Vector2(1012, 6.8), Vector2(1020, 5.8), Vector2(1025, 7), Vector2(1032, 9)]
	var down := func() -> bool: return player().is_on_floor() and cell().x > 1025.0
	if not await fly_line(line, down):
		return fail("needle: %s" % where())
	release("move_up")
	return await run_to(1036.5, 1, 300) or fail("needle: walk to the flag %s" % where())


func convoy_saw_gap() -> float:
	var gap := INF
	for saw: RailSaw in all_of("RailSaw"):
		var at := saw.blade_position() / T
		if at.y > 46.0 and at.y < 55.0 and at.x < cell().x + 1.0 and at.x > 640.0:
			gap = minf(gap, cell().x - at.x)
	return gap


func saw_in_the_corner() -> bool:
	for saw: RailSaw in all_of("RailSaw"):
		var at := saw.blade_position() / T
		if at.x > 732.0 and at.x < 738.0 and at.y > 49.0 and at.y < 52.0:
			return true
	return false


func play_convoy() -> bool:
	if not await stand_at(741.5):
		return fail("convoy: reach the niche %s" % where())
	await until(func() -> bool: return not saw_in_the_corner(), 600)
	if not await until(saw_in_the_corner, 600):
		return fail("convoy: see a saw come down")
	await wait(30)
	for tick in 1500:
		var x := cell().x
		if x < 650.0:
			break
		var gap := convoy_saw_gap()
		var way := -1
		if player().is_on_floor():
			release("move_up")
			var edge := 0.0
			for right: float in CONVOY_PITS:
				if x > right - 1.0 and x < right + 2.5:
					edge = right
			if edge > 0.0 and gap < 6.5:
				way = 0 if x < edge + 2.0 else way
			elif edge > 0.0 and x < edge + 0.6:
				press("move_up")
			elif gap < 4.5:
				way = 0
		else:
			press("move_up")
		hold(way)
		await step()
		if interrupted():
			return fail("convoy: die on the way %s" % where())
	press("move_up")
	var out := false
	for tick in 900:
		var near := false
		for saw: RailSaw in all_of("RailSaw"):
			var at := saw.blade_position() / T
			if absf(at.x - cell().x) < 3.5 and at.y < cell().y and cell().y - at.y < 6.0:
				near = true
		if near:
			release("move_up")
		else:
			press("move_up")
		out = out or cell().y < 36.0
		hold(-1 if out else int(signf(645.5 - cell().x)) if absf(645.5 - cell().x) > 0.6 else 0)
		if out and player().is_on_floor() and cell().x < 641.5:
			break
		await step()
		if interrupted():
			return fail("convoy: die in the updraft %s" % where())
	hold(0)
	release("move_up")
	return landed_on(38, 630.0, 643.5) or fail("convoy: get out %s" % where())


func breath(column: float) -> bool:
	return WindZone.wind_at(Vector2(column, 30.0) * T).y < -1.0


func next_breath(column: float) -> bool:
	hold(0)
	await until(func() -> bool: return not breath(column), 600)
	return await until(breath.bind(column), 600)


func to_sill(half: float, sill: float) -> bool:
	if not await next_breath(half):
		return fail("lung: wait for the breath %s" % where())
	press("move_up")
	var risen := false
	for tick in 420:
		risen = risen or cell().y < sill - 0.7
		var to := 618.0 if risen else half
		hold(0 if absf(to - cell().x) < 0.5 else int(signf(to - cell().x)))
		if risen and (cell().y < sill - 2.5 or absf(cell().x - 618.0) < 1.5):
			release("move_up")
		else:
			press("move_up")
		await step()
		if interrupted():
			break
		if risen and player().is_on_floor() and absf(cell().x - 618.0) < 2.5:
			hold(0)
			release("move_up")
			return true
	return fail("lung: reach the sill at row %d %s" % [sill, where()])


func play_lung() -> bool:
	if not await run_to(632.5, -1, 300):
		return fail("lung: walk to the lip %s" % where())
	if not await to_sill(625.0, 36.0) or not await to_sill(610.0, 24.0) or not await to_sill(625.0, 12.0):
		return false
	if not await next_breath(610.0):
		return fail("lung: wait at the last sill %s" % where())
	press("move_up")
	var over := false
	var high := false
	for tick in 900:
		over = over or cell().y < -2.6
		high = high or (over and cell().x > 619.0 and cell().y < -4.0)
		var to := 636.0 if high else (624.0 if over else 610.0)
		if over and player().is_on_floor() and cell().x < 631.0:
			release("move_up")
			await run_to(624.8, int(signf(624.8 - cell().x)), 60)
			await next_breath(625.0)
			high = true
			hold(1)
			await jump()
			to = 636.0
		hold(0 if absf(to - cell().x) < 0.5 else int(signf(to - cell().x)))
		press("move_up")
		await step()
		if interrupted():
			break
		if player().is_on_floor() and cell().x > 631.0:
			hold(0)
			release("move_up")
			return landed_on(-3, 630.0, 642.0)
	return fail("lung: over the top %s" % where())


func lamp(at: Vector2) -> bool:
	var target: SwitchTarget = nearest("SwitchTarget", at)
	if not await shoot(target.global_position):
		return false
	var lit := await until(target.is_on, 40)
	await let_go()
	return lit


func play_lamps() -> bool:
	if not await stand_at(805.5):
		return fail("lamps: reach the start ledge %s" % where())
	await jump()
	var landed := func() -> bool: return player().is_on_floor()
	var high := func() -> bool: return cell().y < 37.5
	if not await soar(783.0, func() -> bool: return cell().y < 37.8 and cell().x < 786.0, high):
		return fail("lamps: rise over the near draught %s" % where())
	if not await soar(756.0, landed, high) or not await stand_at(753.0):
		return fail("lamps: land on the shelf %s" % where())
	if not await lamp(Vector2(746.0, 31.0)):
		return fail("lamps: light the far lamp %s" % where())
	if not await run_and_jump_at(764.0, 1):
		return fail("lamps: jump off the shelf %s" % where())
	var under := func() -> bool: return cell().y < 39.5
	if not await soar(785.0, func() -> bool: return cell().x > 771.0, under):
		return fail("lamps: ride the first draught %s" % where())
	if not await lamp(Vector2(776.0, 25.0)):
		return fail("lamps: light the middle lamp %s" % where())
	if not await soar(785.0, func() -> bool: return cell().x > 779.0, under):
		return fail("lamps: ride the second draught %s" % where())
	if not await lamp(Vector2(788.0, 25.0)):
		return fail("lamps: light the near lamp %s" % where())
	var deep := func() -> bool: return cell().y < 46.0
	if not await soar(730.0, func() -> bool: return player().is_on_floor() and cell().x < 758.0, deep, 900):
		return fail("lamps: glide under the shelf %s" % where())
	hold(0)
	release("move_up")
	return await run_to(739.0, -1, 300) or fail("lamps: through the gate %s" % where())


func weave(goal: Vector2, box: Rect2, slack := Vector2.ONE, max_frames := 900) -> bool:
	var saws: Array = all_of("RailSaw").filter(
		func(saw: RailSaw) -> bool: return saw.global_position.x > (box.position.x - 8.0) * T and saw.global_position.x < (box.end.x + 8.0) * T)
	for tick in max_frames:
		var off := goal - cell()
		if absf(off.x) < slack.x and absf(off.y) < slack.y:
			return true
		var best := Vector2i.ZERO
		var best_score := -INF
		for first in 6:
			for second in 6:
				var score := plan_score(goal, box, saws, first, second)
				if score > best_score:
					best_score = score
					best = Vector2i(first, second)
		hold(best.x % 3 - 1)
		if best.x < 3:
			press("move_up")
		else:
			release("move_up")
		await step()
		if interrupted():
			return false
	return false


func plan_score(goal: Vector2, box: Rect2, saws: Array, first: int, second: int) -> float:
	var dt := 1.0 / Engine.physics_ticks_per_second
	var at := player().global_position
	var speed := player().velocity
	var lift := cell().y * T - at.y
	var cost := 0.0
	for k in 36:
		var action := first if k < 12 else second
		var way := float(action % 3 - 1)
		if action < 3:
			if WindZone.wind_at(at).y < -1.0:
				speed.y = move_toward(speed.y, -240.0, 1500.0 * dt)
			elif speed.y > 60.0:
				speed.y = maxf(speed.y - 2400.0 * dt, 60.0)
			else:
				speed.y = minf(speed.y + 343.0 * dt, 60.0)
			speed.x = move_toward(speed.x, 200.0 * way, (900.0 if way != 0.0 else 500.0) * dt)
		else:
			speed.y += 980.0 * dt
			speed.x = move_toward(speed.x, 220.0 * way, 300.0 * dt)
		at += speed * dt
		var feet := at + Vector2(0.0, lift)
		if feet.y > box.end.y * T + 2.0:
			cost += 30000.0 / (k + 1.0)
		feet = Vector2(clampf(feet.x, box.position.x * T, box.end.x * T), maxf(feet.y, box.position.y * T))
		if feet.x != at.x:
			speed.x = 0.0
		if feet.y != at.y + lift:
			speed.y = 0.0
		at = feet - Vector2(0.0, lift)
		for saw: RailSaw in saws:
			var centre := saw.global_position + saw.point_at_distance(saw.distance_at(float(saw._tick + k + 1)))
			var near := centre.clamp(feet + Vector2(-7.0, -31.0), feet + Vector2(7.0, 0.0))
			var room := centre.distance_to(near) - saw.blade_radius * RailSaw.HIT_RATIO
			if room < 3.0:
				cost += 100000.0 / (k + 1.0)
			elif room < 14.0:
				cost += (14.0 - room) * 0.3
		if k == 17 or k == 35:
			cost += feet.distance_to(goal * T)
	return -cost


func to_sill_at(column: float) -> bool:
	for tick in 120:
		var aim := column - cell().x - player().velocity.x / T * 0.12
		hold(0 if absf(aim) < 0.3 else int(signf(aim)))
		if cell().x > column - 0.9:
			release("move_up")
		await step()
		if interrupted():
			return false
		if player().is_on_floor():
			hold(0)
			release("move_up")
			await step()
			await jump()
			return true
	return false


func play_wells() -> bool:
	if not await weave(Vector2(750.0, 19.3), Rect2(740.0, -5.0, 11.5, 25.2), Vector2(1.0, 0.35)):
		return fail("wells: down the first well %s" % where())
	if not await to_sill_at(753.3):
		return fail("wells: onto the first sill %s" % where())
	if not await weave(Vector2(758.5, -2.5), Rect2(752.5, -4.0, 10.0, 26.2)) or not await weave(Vector2(769.5, -2.5), Rect2(755.5, -4.0, 18.0, 3.0)):
		return fail("wells: up the second well %s" % where())
	if not await weave(Vector2(772.0, 19.3), Rect2(766.5, -4.0, 7.0, 24.2), Vector2(1.0, 0.35)):
		return fail("wells: down the third well %s" % where())
	if not await to_sill_at(775.3):
		return fail("wells: onto the second sill %s" % where())
	if not await weave(Vector2(780.5, -2.5), Rect2(774.5, -4.0, 10.0, 26.2)) or not await weave(Vector2(791.5, -2.5), Rect2(777.5, -4.0, 18.0, 3.0)):
		return fail("wells: up the fourth well %s" % where())
	if not await weave(Vector2(791.5, 19.3), Rect2(788.5, -4.0, 7.0, 24.2), Vector2(1.0, 0.35)):
		return fail("wells: down the fifth well %s" % where())
	for tick in 240:
		var aim := 797.8 - cell().x - player().velocity.x / T * 0.12
		hold(0 if absf(aim) < 0.3 else int(signf(aim)))
		if cell().x > 795.0:
			release("move_up")
		else:
			press("move_up")
		await step()
		if interrupted():
			return fail("wells: out of the last well %s" % where())
		if player().is_on_floor() and cell().x > 795.5:
			hold(0)
			release("move_up")
			return true
	return fail("wells: reach the floor %s" % where())


func play_under_stones() -> bool:
	if not await run_to(798.6, 1, 200):
		return fail("under stones: walk to the edge %s" % where())
	await jump()
	# column, row to clear the pillar, side its stone leaves free
	for draught: Vector3 in [Vector3(806.0, -1.6, 3.2), Vector3(829.0, -2.6, 0.9), Vector3(852.0, -3.2, 3.2), Vector3(875.0, -3.2, 0.9)]:
		var up := func() -> bool: return cell().y < draught.y and cell().x > draught.x + draught.z - 1.2
		if not await soar(draught.x + draught.z, up, func() -> bool: return false, 600):
			return fail("under stones: ride the draught at %d %s" % [draught.x, where()])
	var deep := func() -> bool: return cell().x > 888.0 and cell().y < 9.0
	if not await soar(903.0, func() -> bool: return cell().x > 899.0, deep, 600):
		return fail("under stones: down to the needle %s" % where())
	return true


func via(points: Array[Vector3]) -> bool:
	for point in points:
		var way := signf(point.x - cell().x)
		var climbs := point.z == 1.0
		var there := func() -> bool:
			if climbs:
				return cell().y <= point.y + 0.7 and absf(cell().x - point.x) < 2.5
			return way * (cell().x - point.x) >= -0.3
		var closed := (func() -> bool: return true) if point.z == 2.0 else keeps_under(point.y)
		if not await soar(point.x + (1.0 if climbs else way * 8.0), there, closed):
			return fail("fly to %d,%d %s" % [point.x, point.y, where()])
	return true


func play_first_flight() -> bool:
	if not await run_to(1038.0, 1, 300):
		return fail("flight: walk into the draught %s" % where())
	await jump()
	if not await via([Vector3(1043, -36, 1), Vector3(1031, -37, 0), Vector3(1019, -31, 0), Vector3(1013, -36, 1), Vector3(1004, -21, 0), Vector3(995, -20, 0), Vector3(985, -36, 1), Vector3(974, -40, 0), Vector3(966, -37, 0), Vector3(956, -36, 1)]):
		return false
	var saw: RailSaw = nearest("RailSaw", Vector2(944.0, -38.0))
	var last: Array[float] = [INF]
	var sinking := func() -> bool:
		var at := saw.blade_position().y / T
		var fits := at > last[0] and at > -26.0 and at < -22.0
		last[0] = at
		return fits
	if not await soar(956.0, sinking, keeps_under(-36.0), 600):
		return fail("flight: wait for the two saws %s" % where())
	if not await via([Vector3(933, -38, 0), Vector3(928, -36, 1), Vector3(915, -30, 0), Vector3(906, -26, 0)]):
		return false
	press("move_up")
	return await glide_onto(901.0, -22, 898.0, 905.0) or fail("flight: land on the perch %s" % where())


func play_second_flight() -> bool:
	await run_to(898.5, -1, 100)
	await jump()
	if not await via([Vector3(886, -34, 1), Vector3(877, -33, 0)]):
		return false
	var through := func() -> bool: return cell().x < 862.0
	if not await soar(852.0, through, folded_in([864.0, 872.0])):
		return fail("flight: through the two headwinds %s" % where())
	if not await via([Vector3(856, -36, 1), Vector3(841, -36, 0), Vector3(828, -36, 1), Vector3(813, -37, 0), Vector3(799, -36, 1), Vector3(787, -26, 0), Vector3(770, -36, 1), Vector3(755, -38, 0), Vector3(740, -36, 1)]):
		return false
	return await through_the_stream()


func through_the_stream() -> bool:
	if not await via([Vector3(722, -37, 0), Vector3(709, -37, 0), Vector3(690, -28, 0), Vector3(682, -28, 0), Vector3(662, -30, 0), Vector3(652, -30, 0), Vector3(634, -22, 0), Vector3(624, -22, 0)]):
		return false
	press("move_up")
	return await glide_onto(604.0, -13, 598.0, 610.0) or fail("flight: land on the crown %s" % where())


func play_kite_relay() -> bool:
	var rope: Rope = nearest("Rope", Vector2(653.0, 3.0))
	if not await run_and_jump_at(641.6, 1):
		return fail("kite relay: jump off the ledge %s" % where())
	press("move_up")
	if not await grab(rope):
		return fail("kite relay: catch the rope %s" % where())
	if not await pump_and_let_go(rope, RELAY_DEG, RELAY_PUMP):
		return fail("kite relay: let go of the rope %s" % where())
	press("move_up")
	var body := hook_body(Vector2(707.0, 1.0))
	var in_reach := func() -> bool: return cell().x > 694.8 and player().global_position.distance_to(body) < SHOT_REACH + 90.0
	if not await soar(707.0, in_reach, keeps_under(7.5), 600):
		return fail("kite relay: glide under the curtain to the hook point %s" % where())
	if not await shoot(body) or not await hooked_within(60):
		await let_go()
		return fail("kite relay: shoot the hook point %s" % where())
	var over := func() -> bool:
		hold(1)
		return cell().x > RELAY_LETGO.x and cell().y < RELAY_LETGO.y and player().velocity.y < 0.0
	if not await until(over, 600):
		return fail("kite relay: swing out %s" % where())
	await let_go()
	release("move_up")
	await step()
	press("move_up")
	if not await glide_onto(735.0, 4, 731.0, 742.0, 600):
		return fail("kite relay: land beyond the upright %s" % where())
	return await run_to(737.6, 1, 200) or fail("kite relay: walk to the flag %s" % where())


func play_plunge() -> bool:
	if not await run_to(598.0, -1, 300):
		return fail("plunge: step into the shaft %s" % where())
	press("move_up")
	release("move_up")
	for gap: Vector2 in [Vector2(596.5, 2.0), Vector2(585.5, 24.0), Vector2(596.5, 46.0)]:
		var past := func() -> bool:
			hold(0 if absf(gap.x - cell().x) < 1.0 else int(signf(gap.x - cell().x)))
			return cell().y > gap.y + 3.0
		if not await until(past, 600):
			return fail("plunge: fall past row %d %s" % [gap.y, where()])
	hold(-1)
	if not await until(func() -> bool: return player().is_on_floor() and cell().y > 70.0, 600):
		return fail("plunge: reach the floor %s" % where())
	return await run_to(590.0, 0, 300) or fail("plunge: go to the door %s" % where())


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
