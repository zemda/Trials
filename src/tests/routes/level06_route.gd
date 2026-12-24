extends LevelRoute
## Level 6 "Updraft"

const GRAVITY := 980.0
const AIR_ACCEL := 300.0
const AIR_DRAG := 300.0
const RUN := 220.0
const JUMP := -370.0
const START_TICKS := 420
const KEYS := {"L": "move_left", "R": "move_right", "U": "move_up", "D": "move_down", "E": "attach_rope", "J": "jump_off_rope", "C": "climb_rope_up", "V": "climb_rope_down"}
## the three balls of the wind gauge pass one spot once in a third of their swing
const BALLS := 456.9 / 3.0
## the new rooms as keys: [column he starts from, clock tick it starts on, colour, period of the clocks it needs, goal cells, keys]
const LINK := [
	[47.50, 0, 0, 252, Rect2i(38, -249, 7, 0), "R36 L48 _11"],
]
const OVER_NOTHING := [
	[45.77, 96, 0, 0, Rect2i(6, -247, 7, 0), "L164 _11"],
	[8.67, 272, 0, 0, Rect2i(6, -261, 9, 0), "L12 LU20 RU32 L4 _11"],
	[10.35, 352, 0, 0, Rect2i(22, -266, 9, 0), "R30 _18 LU30 L6 _11"],
	[22.82, 448, 0, 0, Rect2i(43, -279, 8, 0), "R36 RU36 L12 R12 L54 RU24 L6 _11"],
	[50.70, 640, 0, 0, Rect2i(12, -279, 5, 0), "L8 LU48 L24 RU4 _20 L32 LU4 _20 L32 LU4 _20 L40 _11"],
	[16.80, 908, 0, 0, Rect2i(6, -297, 5, 0), "L24 LU20 L12 LU12 _4 LU32 U4 LU8 _16 LU8 L20 R8 _11"],
	[6.45, 1088, 1, 0, Rect2i(44, -298, 7, 0), "R8 RU8 L4 R16 L4 RU12 L12 LU4 L4 RD4 L32 RU24 _32 _11"],
	[44.74, 1264, 0, 0, Rect2i(37, -310, 8, 0), "U6 RU18 LU6 L36 _11"],
	[45.62, 1342, 1, 0, Rect2i(35, -337, 2, 0), "L42 RU12 LU6 RU6 LU6 RU6 LU6 RU6 L6 RU6 LU6 RU6 LU6 RU6 LU6 RU6 LU6 RU6 LU6 RD6 LD12 _11"],
	[36.34, 1528, 0, 0, Rect2i(6, -310, 10, 0), "L4 LU4 _28 RU36 LU32 U36 LU36 L4 _11"],
	[16.24, 1720, 1, 0, Rect2i(2, -318, 4, 0), "L20 LU44 L4 RU16 L4 _11"],
	[6.32, 1820, 0, 0, Rect2i(2, -323, 4, 0), "L16 U8 L4 RU16 L4 _11"],
	[6.32, 1880, 0, 0, Rect2i(2, -328, 4, 0), "L16 U8 L4 RU16 L4 _11"],
	[6.32, 1940, 0, 0, Rect2i(2, -333, 4, 0), "L16 U8 L4 RU16 L4 _11"],
	[6.32, 2000, 0, 0, Rect2i(2, -338, 4, 0), "L16 U8 L4 RU16 L4 _11"],
	[6.32, 2060, 0, 0, Rect2i(7, -342, 4, 0), "U4 RU28 L4 _11"],
	[7.47, 2108, 1, 192, Rect2i(41, -350, 10, 0), "R18 LU6 R138 _11"],
	[43.66, 2282, 0, 0, Rect2i(38, -355, 6, 0), "R20 RU20 LU28 L8 _11"],
	[43.72, 2370, 0, 192, Rect2i(21, -358, 1, 0), "L6 R6 U12 R24 L6 LU138 L6 _11"],
	[22.26, 2580, 1, 192, Rect2i(3, -355, 7, 0), "R24 L36 LU50 _11"],
	[8.59, 2702, 0, 192, Rect2i(10, -375, 3, 0), "_12 _102 R6 L6 _6 LU18 U24 RU18 R18 _12 _11"],
]
const GAUGE := [
	[13.23, 2936, 1, BALLS, Rect2i(27, -390, 2, 0), "R6 RU6 R18 LU12 R30 _6 LU60 L6 _11"],
	[28.45, 3092, 0, BALLS, Rect2i(8, -392, 5, 0), "L12 LU12 _30 _11"],
	[12.13, 3158, 1, 0, Rect2i(9, -407, 4, 0), "L12 R6 L6 R6 LU6 U12 RU12 R18 _11"],
	[9.46, 3248, 0, 120, Rect2i(43, -418, 3, 0), "_99 RU30 L6 R108 L30 R6 L24 R12 L12 RU6 L24 _11"],
	[46.47, 3617, 0, 120, Rect2i(38, -427, 4, 0), "RU6 LU18 L24 _11"],
	[41.98, 3677, 0, 102, Rect2i(8, -446, 3, 0), "_37 RU4 L24 LU52 _20 L36 _20 LU40 U4 L32 RU4 LU8 RU8 LU8 L4 R12 _11"],
	[9.11, 4002, 0, 264, Rect2i(41, -446, 10, 0), "R8 RU8 R32 LU8 R32 LU4 L4 R32 L4 R8 _11"],
	[42.05, 4154, 1, 312, Rect2i(40, -455, 5, 0), "R6 RU24 LU6 R18 L6 LU30 L6 _11"],
	[44.98, 4262, 0, 312, Rect2i(8, -467, 36, 0), "_74 L68 LU4 L92 _11"],
	[43.17, 4512, 1, 312, Rect2i(23, -469, 7, 0), "L18 LU6 L24 _11"],
	[30.32, 4572, 0, 312, Rect2i(38, -481, 5, 0), "L8 R48 L24 RU4 R72 _11"],
	[39.49, 4740, 1, 204, Rect2i(38, -487, 4, 0), "R?x>42 RU?x>46.5 LU20 L4 _11"],
	[41.15, 4812, 1, 204, Rect2i(39, -491, 2, 0), "L24 LU6 RU6 L18 _11"],
	[39.19, 4878, 1, 204, Rect2i(45, -495, 1, 0), "R6 RU30 L6 _11"],
	[46.82, 4932, 0, 204, Rect2i(39, -499, 2, 0), "L12 RU24 L18 RU18 L6 _11"],
	[39.77, 5022, 0, 204, Rect2i(45, -503, 1, 0), "R6 RU12 L24 _11"],
	[46.73, 5076, 1, 204, Rect2i(39, -507, 2, 0), "U6 _30 RU18 L18 _11"],
	[41.25, 5160, 1, 204, Rect2i(45, -511, 1, 0), "L6 R24 RU30 L6 _11"],
	[45.36, 5238, 0, 204, Rect2i(39, -515, 2, 0), "U6 _24 L6 LU30 L6 _11"],
	[40.57, 5322, 0, 204, Rect2i(29, -517, 8, 0), "LU6 L24 _11"],
	[35.87, 5364, 1, 0, Rect2i(20, -515, 5, 0), "L24 LU30 L6 _12 _11"],
	[22.06, 5448, 0, 0, Rect2i(20, -496, 5, 0), "R8 LU4 R36 L28 _11"],
	[25.38, 5536, 1, 0, Rect2i(3, -487, 15, 0), "R24 LU18 L36 _11"],
	[17.95, 5626, 1, 0, Rect2i(8, -523, 5, 0), "L6 LU6 U12 LU54 RU72 LD6 L66 RU30 LU30 RU24 L6 _11"],
]
const QUIET_HOUSE := [
	[8.70, 5950, 0, 0, Rect2i(44, -547, 5, 0), "R66 L24 R42 R41 _58"],
	[44.28, 6182, 0, 0, Rect2i(20, -548, 7, 0), "at?43.6 _6 L?x<43 LE?rope C60 L?x<33.6&vx<-150 J2 L?floor _10"],
	[25.25, 6393, 0, 0, Rect2i(8, -553, 5, 0), "L30 U36 L6 _11"],
	[13.66, 6477, 0, 0, Rect2i(14, -582, 13, 0), "L6 LU30 L6 U12 R66 _11"],
	[15.58, 6609, 1, 0, Rect2i(16, -570, 11, 0), "R90 RU6 L48 _11"],
	[23.98, 6765, 1, 240, Rect2i(28, -557, 2, 0), "LU18 U60 R66 _11"],
	[30.16, 6921, 0, 240, Rect2i(43, -593, 2, 0), "U42 R60 L6 RU12 LU42 L18 _11"],
	[45.07, 7113, 0, 120, Rect2i(36, -593, 3, 0), "L30 LU25 _23"],
	[38.02, 7192, 1, 120, Rect2i(26, -593, 5, 0), "RU8 L8 LU86 _23"],
	[28.70, 7318, 0, 120, Rect2i(8, -593, 10, 0), "LU23 L1 U42 L23 LU36 L10 _15"],
	[17.99, 7469, 1, 240, Rect2i(6, -597, 5, 0), "L12 LU25 L4 _15"],
	[9.38, 7526, 0, 240, Rect2i(8, -601, 5, 0), "U17 _23"],
	[9.38, 7567, 1, 240, Rect2i(13, -605, 5, 0), "R23 RU16 _31"],
	[16.86, 7638, 0, 240, Rect2i(18, -609, 5, 0), "RU18 R12 _15"],
	[18.30, 7684, 1, 240, Rect2i(16, -613, 5, 0), "U21 _23"],
	[20.65, 7729, 0, 240, Rect2i(12, -617, 5, 0), "LU62 U43 _23"],
	[14.37, 7858, 1, 240, Rect2i(8, -621, 5, 0), "U13 _15"],
	[13.46, 7887, 0, 960, Rect2i(14, -625, 4, 0), "RU20 R11 _15"],
	[15.17, 7934, 1, 192, Rect2i(4, -629, 3, 0), "RU7 L74 LU16 RU2 _39"],
	[4.68, 8073, 0, 192, Rect2i(11, -633, 3, 0), "L51 LU17 RU38 _23"],
	[13.32, 8203, 1, 192, Rect2i(4, -637, 3, 0), "L6 LU22 _23"],
	[5.30, 8255, 0, 192, Rect2i(11, -641, 3, 0), "_13 R9 L17 LU27 RU42 R16 _15"],
	[11.35, 8395, 1, 192, Rect2i(4, -645, 3, 0), "LU29 _15"],
	[7.68, 8440, 0, 192, Rect2i(11, -649, 3, 0), "_126 RU29 R1 _15"],
	[11.43, 8612, 1, 192, Rect2i(3, -653, 5, 0), "LU25 _23"],
	[8.19, 8661, 0, 192, Rect2i(12, -655, 6, 0), "R12 RU28 _15"],
	[12.16, 8717, 1, 240, Rect2i(19, -652, 14, 0), "R36 LU12 _23"],
	[23.38, 8789, 0, 240, Rect2i(19, -647, 7, 0), "U18 _31"],
	[19.44, 8839, 1, 240, Rect2i(26, -642, 7, 0), "_27 L29 RU31 _15"],
	[27.35, 8942, 0, 240, Rect2i(19, -637, 7, 0), "LU29 _15"],
	[26.44, 8987, 1, 240, Rect2i(26, -632, 7, 0), "U20 R14 _15"],
	[26.50, 9037, 0, 240, Rect2i(34, -625, 11, 0), "RU88 _23"],
	[34.66, 9149, 1, 240, Rect2i(38, -634, 11, 2), "R9 U75 _15"],
	[41.54, 9249, 0, 240, Rect2i(38, -643, 11, 2), "U23 RU42 _31"],
	[40.47, 9346, 1, 240, Rect2i(38, -652, 11, 2), "U55 LU23 _31"],
	[48.71, 9456, 0, 240, Rect2i(40, -663, 3, 0), "R7 RU15 L18 LU25 RU20 L25 LU26 _23"],
	[42.17, 9616, 0, 0, Rect2i(20, -666, 4, 0), "at?41.5 _6 LU12 aim?31,-675 L?x<30 free L?floor _12"],
	[22.83, 9751, 1, 0, Rect2i(4, -664, 4, 0), "at?20.8 _6 LU12 aim?12,-675 L?x<11 free S?6.5 _12"],
	[6.27, 9881, 0, 0, Rect2i(8, -689, 1, 0), "L46 R22 _23"],
]
const BEATS := [
	[9.52, 9973, 0, 0, Rect2i(15, -714, 7, 0), "RU92 LU36 RU39 LU39 RU19 _15"],
	[15.56, 10214, 1, 144, Rect2i(35, -689, 10, 0), "R40 L179 RU181 _15"],
	[42.56, 10630, 1, 0, Rect2i(38, -718, 5, 0), "R34 L93 R11 _39"],
	[40.50, 10808, 1, 0, Rect2i(34, -745, 4, 0), "R11 U43 LU28 L10 _39"],
	[37.01, 10940, 0, 0, Rect2i(8, -754, 4, 0), "L33 LU295 RU19 _31"],
	[9.10, 11319, 1, 0, Rect2i(24, -754, 7, 0), "U23 R155 _23"],
	[26.11, 11521, 0, 0, Rect2i(44, -762, 7, 0), "R15 RU6 R84 _27"],
	[51.04, 11654, 1, 0, Rect2i(38, -787, 5, 0), "RU56 LU25 _31"],
	[42.91, 11767, 1, 0, Rect2i(4, -790, 4, 0), "at?41.5 _6 aim?50.5,-789.85 _?hooked L?x<29.6 free _2 aim?30.5,-802.9 _?hooked L?x<14.6 free S?6.6 _12"],
	[6.62, 12139, 1, 0, Rect2i(9, -810, 5, 0), "L12 R38 _49"],
	[12.32, 12239, 1, 0, Rect2i(19, -810, 3, 0), "R15 RU4 R8 _27"],
	[21.45, 12294, 0, 0, Rect2i(27, -810, 3, 0), "R11 RU4 R8 _27"],
	[29.66, 12345, 1, 0, Rect2i(35, -810, 3, 0), "R10 RU4 R8 _27"],
	[37.63, 12395, 0, 0, Rect2i(43, -810, 5, 0), "R10 RU4 R8 _27"],
	[45.61, 12445, 1, 0, Rect2i(44, -818, 3, 0), "RU24 _19 LU24 _23"],
	[45.61, 12536, 1, 0, Rect2i(9, -832, 8, 0), "LU66 L29 R47 _31"],
	[12.98, 12710, 1, 0, Rect2i(17, -834, 6, 0), "RU12 R?floor _30"],
]
const LAST_WALL := [
	[40.71, 12861, 0, 0, Rect2i(40, -850, 5, 0), "R38 L43 _23"],
	[45.56, 12966, 0, 0, Rect2i(2, -853, 5, 0), "U10 _44 L4 LU14 L34 _2 LU5 L35 _2 LU5 L27 _2 LU5 L34 _2 LU5 L27 _2 LU5 L35 _2 LU5 L27 _2 LU5 L34 _2 LU5 L35 _2 LU5 L13 _31"],
	[5.74, 13434, 1, 0, Rect2i(9, -863, 5, 0), "L7 LU54 RD4 R18 U16 R18 _15"],
	[9.97, 13567, 0, 0, Rect2i(44, -866, 7, 0), "R4 RU14 R25 _2 RU5 R34 _2 RU5 R27 _2 RU5 R35 _2 RU5 R27 _2 RU5 R35 _2 RU5 R27 _2 RU5 R35 _2 RU5 R10 _39"],
	[44.56, 13936, 1, 0, Rect2i(37, -878, 5, 0), "RU84 LU20 U35 LU34 _39"],
	[41.03, 14149, 1, 0, Rect2i(8, -898, 5, 0), "L14 LU4 L15 _2 LU5 L29 _2 LU5 L29 _2 LU5 L29 _2 LU5 L29 _2 LU5 L29 _2 LU5 L30 _2 LU5 L29 _2 LU5 L35 _2 LU5 U6 R6 L30 RU24 L24 _23"],
	[12.81, 14598, 0, 0, Rect2i(42, -907, 9, 0), "RU22 R16 RU54 _39"],
]
const RUNGS := [[19.4, 22.6, 35.5, -70, 1.0], [37.6, 34.4, 22.3, -73, -1.0], [22.6, 20.8, 5.5, -76, -1.0], [4.4, 7.6, 20.5, -79, 1.0], [19.4, 22.6, 35.5, -82, 1.0]]
const CLIMBS := [[12.0, 16.5, -125, 14.0, 20.0], [14.6, 5.5, -132, 2.0, 9.8], [9.4, 16.5, -139, 14.0, 20.0], [14.6, 5.5, -146, 2.0, 9.8], [9.4, 16.5, -153, 14.0, 20.0]]

var ctl: PhaseController
var swaps := 0
var jumps := 0
var longest_wait := 0


func _init() -> void:
	super("res://levels/level06/Level06.tscn")
	leg("breath", _breath)
	leg("lock", _lock, Vector2(48.5, -85))
	new_leg("over nothing", play_keys.bind(OVER_NOTHING), Vector2(43.5, -249))
	new_leg("wind gauge", play_keys.bind(GAUGE), Vector2(12.5, -375))
	new_leg("quiet house", play_keys.bind(QUIET_HOUSE), Vector2(9.5, -523))
	new_leg("three beats", play_keys.bind(BEATS), Vector2(8.5, -689))
	new_leg("last wall", _last_wall, Vector2(19.5, -834))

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
	if not (await play_breath() and await play_two_colours()):
		return false
	if not (await stand_at(6.5) and await play_silk_gate()):
		return false
	return await play_weathervane() and await run_on_to_the_checkpoint(1)


func _lock() -> bool:
	if not (await play_lock() and await play_lock_exit() and await stand_at(30.5)):
		return false
	if not (await play_thermal() and await play_kite() and await play_kite_exit()):
		return false
	return await play_two_lids() and await play_summit() and await play_keys(LINK)


func _last_wall() -> bool:
	return await play_keys(LAST_WALL) and await run_to_the_exit()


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
		if zone.signed_envelope(now + k) * direction < share:
			return k
	return horizon


func lull_starts(zone: WindZone) -> bool:
	var now := Engine.get_physics_frames()
	return zone.signed_envelope(now) < 0.05 and zone.signed_envelope(now - 2) >= 0.05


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
	return done or fail("the exit is not reached %s" % where())


func hook_point_body() -> Vector2:
	var hook_point := nearest("HookPoint", Vector2(39, -229))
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
		return gust.signed_envelope(now) > 0.95 and gust.signed_envelope(now + 40) > 0.95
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
	var over := func() -> bool: return cell().x > 47.4 and cell().y < -223.5
	if not await until(over, 240):
		await let_go()
		return fail("summit: the swing does not carry over %s" % where())
	await let_go()
	return await glide(47.3, -223, 45.5, 48.4) or fail("summit: land on the summit %s" % where())


## every job starts from rest where and when it was found, then plays its keys
func play_keys(jobs: Array) -> bool:
	for job: Array in jobs:
		if not await _start_job(job[0], job[1], job[2], job[3]):
			return false
		var tick := 0
		for token: String in (job[5] as String).split(" "):
			tick = await _play_token(token, tick)
			if tick < 0:
				break
		_hold_keys("", 0)
		var goal := Rect2(job[4]).grow_individual(0.0, 0.5, 1.0, 0.5)
		if tick < 0 or not goal.has_point(cell() + Vector2.UP):
			return fail("keys %s missed %s" % [job[5], job[4]])
	return next_checkpoint_taken() or _leg == leg_count() - 1 or await walk_to_the_checkpoint()


func _start_job(column: float, tick: int, colour: int, period: float) -> bool:
	_hold_keys("", 0)
	if _mouse_down:
		_click(false)
	await _key_tick()
	if absf(cell().x - column) * T > 1.5 and await _walk_keys(column, 0) < 0:
		return fail("walk to column %.1f" % column)
	_hold_keys("", 0)
	if ctl.group != colour and not await set_colour(colour):
		return fail("colour %d" % colour)
	if period == 0.0:
		return true
	var zone: WindZone = level.find_children("*", "WindZone", true, false)[0]
	while fposmod(Engine.get_physics_frames() + 1 - zone._base - tick, period) >= 1.0:
		await _key_tick()
	return true


## letters held for a count of ticks (RU12) or until a condition (RU?x>30.5&floor), at? walks, S? steers in the air, aim? hooks
func _play_token(token: String, tick: int) -> int:
	if token == "free":
		_click(false)
		return tick
	if not token.contains("?"):
		var letters := token.rstrip("0123456789")
		for i in int(token.substr(letters.length())):
			tick = await _key_step(letters, tick)
			if tick < 0:
				break
		return tick
	var what := token.get_slice("?", 0)
	var rest := token.get_slice("?", 1)
	if what == "at":
		return await _walk_keys(float(rest), tick)
	if what == "aim":
		return tick if await shoot(Vector2(float(rest.get_slice(",", 0)), float(rest.get_slice(",", 1))) * T) else -1
	if what.begins_with("S"):
		return await _steer_keys(what.substr(1), float(rest), tick)
	for i in 900:
		if Array(rest.split("&")).all(_holds):
			return tick
		tick = await _key_step(what, tick)
		if tick < 0:
			break
	return -1


func _walk_keys(column: float, tick: int) -> int:
	for i in 900:
		var dx := (column - cell().x) * T
		var vx := player().velocity.x
		if absf(dx) < 1.5 and absf(vx) < 1.0:
			return tick
		if absf(dx) < 12.0 and absf(vx) < 1.0:
			for letters: String in ["R" if dx > 0.0 else "L", "R" if dx > 0.0 else "L", "R" if dx > 0.0 else "L", "", "", "", ""]:
				tick = await _key_step(letters, tick)
			continue
		var want := dx - vx * absf(vx) / 6000.0
		tick = await _key_step("R" if want > 3.0 else ("L" if want < -3.0 else ""), tick)
		if tick < 0:
			break
	return -1


func _steer_keys(letters: String, column: float, tick: int) -> int:
	for i in 400:
		var dx := (column - cell().x) * T
		var vx := player().velocity.x
		var braking := vx * absf(vx) / 600.0
		var up := "U" if player().velocity.y < 0.0 or i < 3 else ""
		tick = await _key_step(letters.replace("U", up) + ("R" if dx - braking > 2.0 else ("L" if dx - braking < -2.0 else "")), tick)
		if tick < 0 or (i > 3 and player().is_on_floor()):
			return tick
	return -1


func _holds(condition: String) -> bool:
	match condition:
		"floor": return player().is_on_floor()
		"rope": return player().is_attached_to_rope
		"hooked": return grappling_hook().is_hooked()
	var values := {"x": cell().x, "vx": player().velocity.x}
	var less := condition.contains("<")
	var sides := condition.split("<" if less else ">")
	var value: float = values[sides[0]]
	return value < float(sides[1]) if less else value > float(sides[1])


## the next tick of the job, -1 once he has died
func _key_step(letters: String, tick: int) -> int:
	_hold_keys(letters, tick)
	await _key_tick()
	return -1 if deaths > 0 else tick + 1


func _key_tick() -> void:
	await get_tree().physics_frame
	await get_tree().process_frame


## the two rope keys react to a fresh press, so they are tapped every other tick
func _hold_keys(letters: String, tick: int) -> void:
	for letter: String in KEYS:
		if letters.contains(letter) and not (letter in "EJ" and tick % 2 == 1):
			if not Input.is_action_pressed(KEYS[letter]):
				press(KEYS[letter])
		elif Input.is_action_pressed(KEYS[letter]):
			release(KEYS[letter])
