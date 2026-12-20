extends TrialsTest
## The spider's thread behaviours: yo-yo rhythm and reach, abseil between ceiling and floor, pendulum swing, the tells before descents, contact, respawn, cost.

const Arena := preload("res://tests/spider_arena.gd")
const Legs := preload("res://nodes/enemy/spider/spider_legs.gd")
const Silk := preload("res://nodes/enemy/spider/spider_thread.gd")
const ORIGIN := Vector2i(300, -400)
const FAR := Vector2i(-3000, 3000)
const INSIDE := 0.5
const TPS := 60
const CAVE := [
	"####################",
	"####################",
	"....................",
	"....................",
	"....................",
	"....................",
	"....................",
	"....................",
	"....................",
	"....................",
	"####################",
	"####################",
]
const BODY_POINTS: Array[Vector2] = [Vector2(5.5, 0.0), Vector2(0.0, -3.5), Vector2(-3.0, -6.0), Vector2(-16.0, -2.0), Vector2(-10.0, 2.5)]

var level: Node
var _deaths := 0


func _tall(pillar := false) -> Array:
	var rows: Array = []
	rows.append("##############################")
	for y in 20:
		var row := ".............................."
		if pillar and y >= 4 and y <= 12:
			row = "..................##.........."
		rows.append(row)
	rows.append("##############################")
	return rows


func _ceiling_y(origin: Vector2i, row := 2) -> float:
	return (origin.y + row) * TILE_SIZE


## Body, legs and every silk strand checked against the tiles on one tick.
class Watch:
	var crossings := 0
	var overlaps := 0
	var inside := 0
	var strand_inside := 0
	var where: Array[String] = []

	func look(spider: Spider, arena: Arena) -> void:
		if spider.state in [Spider.State.STAND, Spider.State.WALK, Spider.State.PAUSE]:
			_strands(spider, arena)
			return
		var joints: Array[PackedVector2Array] = spider.leg_joints()
		for leg in Legs.COUNT:
			var crossed := _crossings(arena, joints[0][leg], joints[1][leg]) + _crossings(arena, joints[1][leg], joints[2][leg])
			if crossed > 0 and where.size() < 4:
				where.append("%s leg %d hip %s knee %s foot %s" % [spider.state_name(), leg, joints[0][leg].round(), joints[1][leg].round(), joints[2][leg].round()])
			crossings += crossed
		if spider.on_thread and spider.state != Spider.State.REAR and spider.state != Spider.State.TENSE:
			var drawn := spider.body_transform()
			for point in BODY_POINTS:
				if arena.depth(drawn * point) > INSIDE:
					inside += 1
			if arena.depth(drawn * Spider.HIT_CENTER) > 0.0:
				overlaps += 1
		_strands(spider, arena)

	func _strands(spider: Spider, arena: Arena) -> void:
		var silk = spider.silk
		for k in Silk.COUNT:
			if silk.alpha[k] <= 0.0:
				continue
			for n in range(1, 16):
				var point: Vector2 = Silk.point_at(silk.from[k], silk.mid[k], silk.to[k], n / 16.0)
				if point.distance_to(silk.from[k]) < 1.5 or point.distance_to(silk.to[k]) < 1.5:
					continue
				if arena.depth(point) > INSIDE:
					strand_inside += 1
					if where.size() < 4:
						where.append("%s strand %d at %s" % [spider.state_name(), k, point.round()])

	func _crossings(arena: Arena, from: Vector2, to: Vector2) -> int:
		var samples := ceili(from.distance_to(to) * 2.0)
		for i in samples + 1:
			if arena.depth(from.lerp(to, float(i) / maxi(samples, 1))) > INSIDE:
				return 1
		return 0

	func report(test: TrialsTest, label: String) -> void:
		test.check(crossings == 0, "%s: no leg passes through a tile (%d): %s" % [label, crossings, "; ".join(where)])
		test.check(inside == 0 and overlaps == 0, "%s: the body stays out of the tiles on its thread (%d drawn points, %d hit centres)" % [label, inside, overlaps])
		test.check(strand_inside == 0, "%s: no strand passes through a tile (%d samples): %s" % [label, strand_inside, "; ".join(where)])


func test_yoyo_keeps_its_rhythm_for_a_minute() -> void:
	var arena := Arena.new(self, CAVE, FAR)
	var spider := arena.spawn(arena.face(Vector2i(10, 1), Vector2.DOWN), {"thread": "yoyo", "yoyo_period": 2.0, "yoyo_phase": 0.25, "yoyo_depth": 80.0, "yoyo_hold": 0.3})
	await physics_frames(2)
	check(spider.mode_name() == "yoyo", "it is a yo-yo (%s)" % spider.mode_name())
	var top := spider.body_center
	var period := 2 * TPS
	var warn := roundi(spider.warn_time * TPS)
	var tells: Array[int] = []
	var drops: Array[int] = []
	var depths: Array[float] = []
	var probe_ends: Array[float] = []
	var at_top := 0
	var watch := Watch.new()
	var last := spider.state
	var probe_end := 0.0
	for tick in 60 * TPS:
		await get_tree().physics_frame
		if spider.state != last:
			match spider.state:
				Spider.State.TENSE:
					tells.append(spider._tick)
					if spider.body_center.distance_to(top) < 0.01:
						at_top += 1
				Spider.State.DROP:
					drops.append(spider._tick)
					probe_ends.append(probe_end)
				Spider.State.HANG:
					depths.append(spider.body_center.y - top.y)
		if spider.state == Spider.State.TENSE and spider.silk.is_on(Silk.PROBE):
			probe_end = spider.silk.to[Silk.PROBE].y - top.y
		last = spider.state
		watch.look(spider, arena)
	check(drops.size() == 30, "it descends every 2 s for a minute (%d descents)" % drops.size())
	var steady := true
	for i in range(1, drops.size()):
		steady = steady and drops[i] - drops[i - 1] == period
	check(steady, "every descent starts exactly one period after the last: %s" % str(drops.slice(0, 6)))
	check(not drops.is_empty() and (drops[0] + roundi(0.25 * period)) % period == 0, "the phase sets where in the period it descends (first at tick %d)" % (drops[0] if not drops.is_empty() else -1))
	var told := tells.size() == drops.size()
	for i in mini(tells.size(), drops.size()):
		told = told and drops[i] - tells[i] == warn
	check(told, "every descent is told warn_time (%d ticks) before it starts" % warn)
	check(at_top == tells.size(), "it is back at its place before every tell (%d of %d)" % [at_top, tells.size()])
	var reach := true
	for depth in depths:
		reach = reach and absf(depth - 80.0) <= 1.0
	check(reach and depths.size() == drops.size(), "it reaches yoyo_depth every time: %s" % str(depths.slice(0, 4)))
	var shown := true
	for end in probe_ends:
		shown = shown and end >= 80.0 - 1.0
	check(shown, "a strand has fallen to the full depth before every descent: %s" % str(probe_ends.slice(0, 4)))
	watch.report(self, "yo-yo")
	metric("yoyo_climb_speed", snappedf(spider.descent.climb_speed, 0.1))
	arena.dispose()


func test_yoyo_stops_above_a_block_and_fits_a_short_period() -> void:
	var rows := CAVE.duplicate()
	rows[6] = ".........###........"
	var arena := Arena.new(self, rows, FAR)
	var spider := arena.spawn(arena.face(Vector2i(10, 1), Vector2.DOWN), {"thread": "yoyo", "yoyo_period": 1.0, "yoyo_depth": 120.0, "yoyo_hold": 0.5})
	await physics_frames(2)
	var top := spider.body_center
	var drops: Array[int] = []
	var depths: Array[float] = []
	var watch := Watch.new()
	var last := spider.state
	for tick in 10 * TPS:
		await get_tree().physics_frame
		if spider.state != last:
			if spider.state == Spider.State.DROP:
				drops.append(spider._tick)
			elif spider.state == Spider.State.HANG:
				depths.append(spider.body_center.y - top.y)
		last = spider.state
		watch.look(spider, arena)
	var block_gap := 4 * TILE_SIZE - Spider.BODY_HEIGHT - Spider.HIT_RADIUS
	check(not depths.is_empty() and depths.all(func(d: float) -> bool: return d <= block_gap and d >= block_gap - 1.0),
			"it stops on its thread just above the block (%s, room %.1f)" % [str(depths.slice(0, 3)), block_gap])
	var steady := drops.size() >= 9
	for i in range(1, drops.size()):
		steady = steady and drops[i] - drops[i - 1] == TPS
	check(steady, "a 1 s period still holds by climbing faster (%d descents, climb %.0f px/s)" % [drops.size(), spider.descent.climb_speed])
	watch.report(self, "yo-yo over a block")
	arena.dispose()


func test_abseil_lands_walks_and_climbs_back() -> void:
	var arena := Arena.new(self, CAVE, FAR)
	var spider := arena.spawn(arena.face(Vector2i(10, 1), Vector2.DOWN), {"thread": "abseil", "patrol_distance": 32.0, "abseil_wait": 1.0})
	await physics_frames(2)
	check(spider.mode_name() == "abseil", "it is an abseil spider (%s)" % spider.mode_name())
	var ceiling := _ceiling_y(FAR)
	var floor_y := _ceiling_y(FAR, 10)
	var warn := roundi(spider.warn_time * TPS)
	var landings := 0
	var arrivals := 0
	var good_landings := 0
	var good_arrivals := 0
	var told := true
	var tell_start := -1
	var floor_low := INF
	var floor_high := -INF
	var settled_on_floor := false
	var max_off := 0.0
	var watch := Watch.new()
	var last := spider.state
	for tick in 40 * TPS:
		await get_tree().physics_frame
		var now := spider.state
		if now != last:
			if now == Spider.State.TENSE or now == Spider.State.REAR:
				tell_start = spider._tick
			if (now == Spider.State.DROP and last == Spider.State.TENSE) or (now == Spider.State.CLIMB and last == Spider.State.REAR):
				told = told and spider._tick - tell_start == warn
			if last == Spider.State.DROP and not spider.on_thread:
				landings += 1
				if spider.surface_normal.dot(Vector2.UP) > 0.99 and absf(spider.body_center.y - (floor_y - Spider.BODY_HEIGHT)) < 0.5:
					good_landings += 1
			if last == Spider.State.CLIMB and spider.surface_normal.dot(Vector2.DOWN) > 0.99:
				arrivals += 1
				if absf(spider.body_center.y - (ceiling + Spider.BODY_HEIGHT)) < 0.5:
					good_arrivals += 1
		if not spider.on_thread and spider.surface_normal.dot(Vector2.UP) > 0.99:
			floor_low = minf(floor_low, spider.body_center.x)
			floor_high = maxf(floor_high, spider.body_center.x)
			settled_on_floor = settled_on_floor or spider.legs.settled()
		max_off = maxf(max_off, absf(spider.body_center.x - spider.home.x))
		last = now
		watch.look(spider, arena)
	check(landings >= 3 and landings == good_landings, "it lowers itself onto the floor and stands on it (%d landings, %d at floor height)" % [landings, good_landings])
	check(arrivals >= 3 and arrivals == good_arrivals, "it climbs back onto the ceiling (%d arrivals, %d in place)" % [arrivals, good_arrivals])
	check(floor_high - floor_low > 20.0, "it walks on the floor (%.1f px)" % (floor_high - floor_low))
	check(settled_on_floor, "its feet are planted on the floor")
	check(told, "the lowering and every climb are told warn_time (%d ticks) before" % warn)
	check(max_off <= 32.0 + 1.0, "it keeps to patrol_distance around its place on both surfaces (%.1f px)" % max_off)
	watch.report(self, "abseil")
	arena.dispose()


func test_abseil_from_the_floor_climbs_first() -> void:
	var arena := Arena.new(self, CAVE, FAR)
	var spider := arena.spawn(arena.face(Vector2i(10, 10), Vector2.UP), {"thread": "abseil", "patrol_distance": 0.0, "abseil_wait": 0.5})
	await physics_frames(2)
	check(spider.mode_name() == "abseil" and spider.surface_normal.dot(Vector2.UP) > 0.99, "it starts on the floor")
	var seen: Array[StringName] = []
	var watch := Watch.new()
	for tick in 8 * TPS:
		await get_tree().physics_frame
		if seen.is_empty() or seen[-1] != spider.state_name():
			seen.append(spider.state_name())
		watch.look(spider, arena)
	var order := "".join(seen.map(func(n: StringName) -> String: return str(n)[0]))
	check(order.begins_with("SRC") and order.contains("TD"), "it rears, climbs up, then lowers itself again (%s)" % ", ".join(seen))
	watch.report(self, "abseil from the floor")
	arena.dispose()


func test_abseil_without_a_floor_below_ambushes() -> void:
	var rows := CAVE.duplicate()
	rows[10] = "...................."
	rows[11] = "...................."
	var arena := Arena.new(self, rows, FAR)
	var spider := arena.spawn(arena.face(Vector2i(10, 1), Vector2.DOWN), {"thread": "abseil", "drop_range": 100.0})
	await physics_frames(2)
	check(spider.mode_name() == "ambush", "with nothing below in drop_range it falls back to the ambush (%s)" % spider.mode_name())
	arena.dispose()


## Complete elliptic integral of the first kind by the arithmetic-geometric mean.
func _elliptic_k(k: float) -> float:
	var a := 1.0
	var b := sqrt(1.0 - k * k)
	for i in 12:
		var next_a := (a + b) * 0.5
		b = sqrt(a * b)
		a = next_a
	return PI / (2.0 * a)


func test_swing_holds_its_amplitude_for_a_minute() -> void:
	var arena := Arena.new(self, _tall(), FAR)
	var spider := arena.spawn(arena.face(Vector2i(15, 0), Vector2.DOWN), {"thread": "swing", "swing_length": 96.0, "swing_angle": 40.0, "swing_phase": 0.0})
	await physics_frames(2)
	check(spider.mode_name() == "swing" and spider.state_name() == &"SWING", "it swings (%s %s)" % [spider.mode_name(), spider.state_name()])
	var amplitude := spider.swing_amplitude
	check_near(rad_to_deg(amplitude), 40.0, 0.01, "with room it swings swing_angle either way")
	var anchor := spider.thread_anchor()
	var length := 96.0
	var turns: Array[float] = []
	var crossings: Array[int] = []
	var worst_length := 0.0
	var watch := Watch.new()
	var last_theta := spider.swing_angle_now
	var last_step := 0.0
	for tick in 60 * TPS:
		await get_tree().physics_frame
		var theta := spider.swing_angle_now
		var step := theta - last_theta
		if last_step != 0.0 and signf(step) != signf(last_step):
			turns.append(absf(last_theta))
		if last_theta < 0.0 and theta >= 0.0:
			crossings.append(spider._tick)
		worst_length = maxf(worst_length, absf(spider.body_center.distance_to(anchor) - length))
		last_step = step
		last_theta = theta
		watch.look(spider, arena)
	var low := INF
	var high := -INF
	for turn in turns:
		low = minf(low, turn)
		high = maxf(high, turn)
	check(turns.size() > 40, "it swings back and forth (%d turns)" % turns.size())
	check(rad_to_deg(amplitude - low) <= 0.6 and rad_to_deg(high - amplitude) <= 0.6,
			"every swing over a minute turns within 0.6 degrees of the amplitude (%.2f..%.2f, wanted %.2f)" % [rad_to_deg(low), rad_to_deg(high), rad_to_deg(amplitude)])
	var first_half := 0.0
	var second_half := 0.0
	var half := turns.size() >> 1
	for i in turns.size():
		if i < half:
			first_half += turns[i] / half
		else:
			second_half += turns[i] / (turns.size() - half)
	check(rad_to_deg(absf(second_half - first_half)) < 0.2, "the amplitude does not drift (%.3f then %.3f degrees)" % [rad_to_deg(first_half), rad_to_deg(second_half)])
	var expected := 4.0 * sqrt(length / SpiderSwing.GRAVITY) * _elliptic_k(sin(amplitude * 0.5))
	var measured := float(crossings[-1] - crossings[0]) / (crossings.size() - 1) / TPS
	check(absf(measured - expected) / expected < 0.02, "it swings with a real pendulum's period (%.3f s, a pendulum this long: %.3f s)" % [measured, expected])
	check(worst_length < 0.01, "the body stays swing_length from its anchor (%.3f px off)" % worst_length)
	watch.report(self, "swing")
	metric("swing_period", snappedf(measured, 0.001))
	metric("swing_turns_deg", [snappedf(rad_to_deg(low), 0.01), snappedf(rad_to_deg(high), 0.01)])
	arena.dispose()


func test_swing_narrows_where_a_block_is_in_the_way() -> void:
	var arena := Arena.new(self, _tall(true), FAR)
	var spider := arena.spawn(arena.face(Vector2i(15, 0), Vector2.DOWN), {"thread": "swing", "swing_length": 120.0, "swing_angle": 60.0})
	await physics_frames(2)
	var amplitude := rad_to_deg(spider.swing_amplitude)
	check(amplitude > 5.0 and amplitude < 40.0, "the pillar narrows the swing (%.1f degrees of 60)" % amplitude)
	var watch := Watch.new()
	for tick in 10 * TPS:
		await get_tree().physics_frame
		watch.look(spider, arena)
	watch.report(self, "narrowed swing")
	metric("narrowed_deg", snappedf(amplitude, 0.1))
	arena.dispose()


func _stand_player(at: Vector2) -> void:
	player().global_position = at
	player().velocity = Vector2.ZERO
	player().reset_physics_interpolation()


func _count_death() -> void:
	_deaths += 1


func test_contact_on_the_thread() -> void:
	level = await load_level("res://levels/level01/Level01.tscn")
	var arena := Arena.new(self, CAVE, ORIGIN, level)
	var floor_y := _ceiling_y(ORIGIN, 10)
	var top_y := _ceiling_y(ORIGIN) + Spider.BODY_HEIGHT
	var chest := floor_y - 1.0 + Spider.PLAYER_CHEST.y
	var yoyo := arena.spawn(arena.face(Vector2i(6, 1), Vector2.DOWN), {"thread": "yoyo", "yoyo_period": 1.5, "yoyo_depth": chest - top_y})
	await physics_frames(2)
	_stand_player(Vector2(yoyo.body_center.x + 2.0, floor_y - 1.0))
	for tick in 3 * TPS:
		await get_tree().physics_frame
		if yoyo.touches > 0:
			break
		_stand_player(Vector2(yoyo.body_center.x + 2.0, floor_y - 1.0))
	check(yoyo.touches == 1, "a yo-yo coming down onto the player touches it once (%d)" % yoyo.touches)
	check(not player().is_dead and player()._knockback_velocity.length() > 0.0, "and shoves it away")
	yoyo.queue_free()
	await physics_frames(40)

	_deaths = 0
	player().player_death.connect(_count_death)
	var swing := arena.spawn(arena.face(Vector2i(14, 1), Vector2.DOWN), {"thread": "swing", "swing_length": chest - _ceiling_y(ORIGIN), "swing_angle": 30.0, "lethal": true})
	await physics_frames(2)
	for tick in 3 * TPS:
		_stand_player(Vector2(swing.thread_anchor().x, floor_y - 1.0))
		await get_tree().physics_frame
		if _deaths > 0:
			break
	check(_deaths == 1, "a lethal swing kills the player it sweeps through (%d)" % _deaths)
	player().player_death.disconnect(_count_death)
	await physics_frames(60)
	arena.dispose()


func test_every_mode_respawns_in_its_start_state() -> void:
	level = await load_level("res://levels/level01/Level01.tscn")
	var arena := Arena.new(self, CAVE, ORIGIN, level)
	var settings := {
		"yoyo": {"thread": "yoyo", "yoyo_period": 1.2, "yoyo_depth": 70.0},
		"abseil": {"thread": "abseil", "patrol_distance": 16.0, "abseil_wait": 0.3},
		"swing": {"thread": "swing", "swing_length": 80.0, "swing_angle": 30.0, "swing_phase": 0.25},
	}
	var columns := {"yoyo": 3, "abseil": 10, "swing": 16}
	var starts := {}
	for kind: String in settings:
		starts[kind] = arena.face(Vector2i(columns[kind], 1), Vector2.DOWN)
		arena.spawn(starts[kind], settings[kind])
	_stand_player(Vector2((ORIGIN.x - 20) * TILE_SIZE, _ceiling_y(ORIGIN, 10) - 1.0))
	await physics_frames(2)
	level._store_initial_level_state()
	var spiders := {}
	for node in arena.holder.get_children():
		if node is Spider:
			spiders[node.thread] = node
	for tick in 3 * TPS:
		await get_tree().physics_frame
		if spiders["yoyo"].state == Spider.State.DROP and spiders["abseil"].state == Spider.State.DROP:
			break
	check(spiders["yoyo"].on_thread and spiders["abseil"].on_thread, "the yo-yo and the abseil are on their threads when the player dies (%s, %s)" % [spiders["yoyo"].state_name(), spiders["abseil"].state_name()])
	player().die()
	await physics_frames(ceili(level.respawn_delay * Engine.physics_ticks_per_second) + 10)
	var again := {}
	for node in arena.holder.get_children():
		if node is Spider and not node.is_queued_for_deletion():
			again[node.thread] = node
	check(again.size() == 3, "all three spiders are back (%d)" % again.size())
	for kind: String in again:
		var spider: Spider = again[kind]
		for key in settings[kind]:
			check(spider.get(key) == settings[kind][key], "%s keeps its %s" % [kind, key])
		check(spider.home.distance_to(starts[kind]) < 0.01, "%s starts from its original place" % kind)
	if again.size() == 3:
		check(not again["yoyo"].on_thread and again["yoyo"].body_center.distance_to(starts["yoyo"] + Vector2(0.0, Spider.BODY_HEIGHT)) < 0.5, "the yo-yo is back at the top")
		check(not again["abseil"].on_thread and again["abseil"].surface_normal.dot(Vector2.DOWN) > 0.99 and again["abseil"].perch_index == 0, "the abseil is back on its ceiling")
		var swing: Spider = again["swing"]
		check(swing.state_name() == &"SWING" and swing.thread_anchor().distance_to(starts["swing"]) < 0.5, "the swing hangs from its place again")
		check(absf(swing.swing_angle_now - swing.swing_amplitude) < 0.1, "the swing starts again from its phase (%.2f of %.2f)" % [swing.swing_angle_now, swing.swing_amplitude])
		var abseil: Spider = again["abseil"]
		for tick in 6 * TPS:
			await get_tree().physics_frame
			if abseil.perch_index == 1 and not abseil.on_thread:
				break
		check(abseil.perch_index == 1 and not abseil.on_thread, "the abseil gets down to the floor (%s)" % abseil.state_name())
		player().die()
		await physics_frames(ceili(level.respawn_delay * Engine.physics_ticks_per_second) + 10)
		var back: Spider = null
		for node in arena.holder.get_children():
			if node is Spider and node.thread == "abseil" and not node.is_queued_for_deletion():
				back = node
		check(back != null and back.perch_index == 0 and back.surface_normal.dot(Vector2.DOWN) > 0.99 and back.home.distance_to(starts["abseil"]) < 0.01, "a respawn takes the abseil from the floor back to its ceiling place")
	arena.dispose()


func test_same_threads_on_the_same_ticks() -> void:
	var runs := []
	for run in 2:
		var arena := Arena.new(self, CAVE, FAR)
		var spiders: Array[Spider] = [
			arena.spawn(arena.face(Vector2i(3, 1), Vector2.DOWN), {"thread": "yoyo", "yoyo_period": 1.5}),
			arena.spawn(arena.face(Vector2i(10, 1), Vector2.DOWN), {"thread": "abseil", "abseil_wait": 0.5, "patrol_distance": 16.0}),
			arena.spawn(arena.face(Vector2i(16, 1), Vector2.DOWN), {"thread": "swing", "swing_length": 70.0}),
		]
		var trace := PackedVector2Array()
		while spiders[0]._tick < 1:
			await physics_frames(1)
		for tick in 600:
			for spider in spiders:
				trace.append(spider.body.hub)
				trace.append_array(spider.legs.foot)
				trace.append_array(spider.silk.mid)
				trace.append_array(spider.silk.to)
			await physics_frames(1)
		runs.append(trace)
		arena.dispose()
	check(runs[0] == runs[1], "two runs give the same bodies, feet and threads on every tick")


func test_cost_per_mode_with_ten_spiders() -> void:
	var rows: Array = []
	for y in 14:
		rows.append("#" if y < 2 or y >= 12 else ".")
		rows[y] = rows[y].repeat(80)
	for kind in Spider.MODES:
		var arena := Arena.new(self, rows, FAR)
		var spiders: Array[Spider] = []
		for i in 10:
			var settings := {"thread": kind, "yoyo_period": 1.5, "abseil_wait": 0.5, "patrol_distance": 32.0, "swing_length": 96.0}
			spiders.append(arena.spawn(arena.face(Vector2i(4 + i * 8, 1), Vector2.DOWN), settings))
		await physics_frames(3)
		for spider in spiders:
			spider.set_physics_process(false)
		var ticks := 600
		var started := Time.get_ticks_usec()
		for tick in ticks:
			for spider in spiders:
				spider._physics_process(1.0 / TPS)
		var tick_us := float(Time.get_ticks_usec() - started) / ticks
		var thread_ticks := 0
		for spider in spiders:
			thread_ticks += 1 if spider.descents > 0 or spider.on_thread else 0
		var canvas := DrawProbe.new()
		canvas.spiders = spiders
		add_child(canvas)
		for frame in 4:
			canvas.queue_redraw()
			await get_tree().process_frame
		var frame_us := float(canvas.used_usec) / maxi(canvas.frames, 1)
		metric("%s_tick_us_10" % kind, roundi(tick_us))
		metric("%s_frame_us_10" % kind, roundi(frame_us))
		check(kind == "ambush" or thread_ticks == 10, "%s: all ten used their threads during the measurement" % kind)
		check(tick_us < 500.0, "%s: 10 spiders cost %.0f us per physics tick" % [kind, tick_us])
		check(frame_us < 300.0, "%s: 10 spiders cost %.0f us per drawn frame" % [kind, frame_us])
		canvas.queue_free()
		arena.dispose()
		await physics_frames(1)


class DrawProbe extends Node2D:
	var spiders: Array[Spider] = []
	var used_usec := 0
	var frames := 0

	func _draw() -> void:
		var started := Time.get_ticks_usec()
		for repeat in 10:
			for spider in spiders:
				spider.visual.paint(self, 0.5)
		used_usec += int((Time.get_ticks_usec() - started) / 10.0)
		frames += 1


func test_level_text_chooses_the_thread() -> void:
	var text := "name: T\nmap:\n######\n#  X #\n#S  F#\n######\nobjects:\n@3,1 thread=yoyo yoyo_depth=64.0 yoyo_phase=0.5\n"
	var result := LevelBuilder.build(text)
	check(result.errors.is_empty(), "a yo-yo spider builds: %s" % ", ".join(result.errors))
	if result.errors.is_empty():
		var root: Node = (result.scene as PackedScene).instantiate()
		var spider: Spider = root.get_node("Enemies/Spider")
		check(spider.thread == "yoyo" and spider.yoyo_depth == 64.0 and spider.yoyo_phase == 0.5, "the mode and its numbers are set (%s %.1f %.2f)" % [spider.thread, spider.yoyo_depth, spider.yoyo_phase])
		root.free()
	var wrong := LevelBuilder.build(text.replace("thread=yoyo", "thread=bungee"))
	check(not wrong.errors.is_empty() and "unknown spider thread" in ", ".join(wrong.errors), "an unknown mode is an error: %s" % ", ".join(wrong.errors))
