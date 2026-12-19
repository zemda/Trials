extends TrialsTest

const Arena := preload("res://tests/spider_arena.gd")
const Legs := preload("res://nodes/enemy/spider/spider_legs.gd")
const SPIKES := preload("res://nodes/environment/traps/spikes.tscn")
const KNEE_JUMP := 16.0
const INSIDE := 0.5
const NEIGHBOURS := [[0, 1], [1, 2], [2, 3], [4, 5], [5, 6], [6, 7], [0, 4], [1, 5], [2, 6], [3, 7]]
const PLATFORM := [
	"..........",
	"..........",
	"...####...",
	"...####...",
	"..........",
	"..........",
]
const L_BLOCK := [
	"............",
	"............",
	"...####.....",
	"...####.....",
	"...##.......",
	"...##.......",
	"............",
	"............",
]
const ROOM := [
	"############",
	"#..........#",
	"#..........#",
	"#..........#",
	"#..........#",
	"#..........#",
	"############",
]
const FLOOR := [
	"..............................",
	"..............................",
	"..............................",
	"..............................",
	"..............................",
	"..............................",
	"##############################",
	"##############################",
]


## Walks the spider for `ticks` ticks and measures how it stays on and moves along its surface.
func _lap(spider: Spider, arena: Arena, ticks: int) -> Dictionary:
	var surface: RefCounted = spider.surface
	var stats := {
		"distance_low": INF, "distance_high": 0.0, "turn": 0.0, "shown_turn": 0.0, "foot_off": 0.0,
		"foot_jump": 0.0, "knee_jump": 0.0, "flips": 0, "slide": 0.0, "crossings": 0, "neighbours_up": 0, "travel": 0.0, "steps": 0,
		"where": [], "knee_where": "",
	}
	var last_angle := spider.body_angle
	var last_shown := spider.body.angle
	var last_feet := spider.legs.foot.duplicate()
	var last_modes := spider.legs.mode.duplicate()
	var last_position := spider.global_position
	var last_knees: PackedVector2Array = spider.leg_joints()[1]
	var last_sides := PackedFloat32Array()
	for leg in Legs.COUNT:
		last_sides.append(spider.legs.bend(leg))
	for tick in ticks:
		await get_tree().physics_frame
		var distance: float = surface.distance_to_outline(spider.global_position)
		stats.distance_low = minf(stats.distance_low, distance)
		stats.distance_high = maxf(stats.distance_high, distance)
		stats.turn = maxf(stats.turn, absf(wrapf(spider.body_angle - last_angle, -PI, PI)))
		stats.shown_turn = maxf(stats.shown_turn, absf(wrapf(spider.body.angle - last_shown, -PI, PI)))
		stats.travel += spider.global_position.distance_to(last_position)
		var joints: Array[PackedVector2Array] = spider.leg_joints()
		for leg in Legs.COUNT:
			var mode: int = spider.legs.mode[leg]
			var foot: Vector2 = spider.legs.foot[leg]
			if mode == Legs.Mode.PLANTED:
				stats.foot_off = maxf(stats.foot_off, surface.distance_to_outline(joints[2][leg]))
				if last_modes[leg] == Legs.Mode.PLANTED:
					stats.slide = maxf(stats.slide, foot.distance_to(last_feet[leg]))
			elif last_modes[leg] == Legs.Mode.PLANTED:
				stats.steps += 1
			stats.foot_jump = maxf(stats.foot_jump, foot.distance_to(last_feet[leg]))
			if mode != Legs.Mode.FREE and last_modes[leg] != Legs.Mode.FREE:
				var knee_jump := joints[1][leg].distance_to(last_knees[leg])
				if knee_jump > stats.knee_jump:
					stats.knee_jump = knee_jump
					stats.knee_where = "leg %d mode %d at tick %d, body %s normal %s, bend %.2f" % [leg, mode, tick, spider.global_position.round(),
							spider.surface_normal.snapped(Vector2(0.01, 0.01)), spider.legs.bend(leg)]
				if spider.legs.bend(leg) * last_sides[leg] < 0.0:
					stats.flips += 1
			var crossed := _crossings(arena, joints[0][leg], joints[1][leg]) + _crossings(arena, joints[1][leg], joints[2][leg])
			if crossed > 0 and stats.where.size() < 6:
				stats.where.append("leg %d mode %d at tick %d, body %s normal %s, hip %s knee %s foot %s" % [leg, mode, tick,
						spider.global_position.round(), spider.surface_normal.snapped(Vector2(0.01, 0.01)), joints[0][leg].round(), joints[1][leg].round(), joints[2][leg].round()])
			stats.crossings += crossed
		for pair in NEIGHBOURS:
			if spider.legs.mode[pair[0]] == Legs.Mode.STEPPING and spider.legs.mode[pair[1]] == Legs.Mode.STEPPING:
				stats.neighbours_up += 1
		last_angle = spider.body_angle
		last_shown = spider.body.angle
		last_feet = spider.legs.foot.duplicate()
		last_modes = spider.legs.mode.duplicate()
		last_position = spider.global_position
		last_knees = joints[1]
		for leg in Legs.COUNT:
			last_sides[leg] = spider.legs.bend(leg)
	return stats


## Whether a leg segment goes more than INSIDE px into a solid tile.
func _crossings(arena: Arena, from: Vector2, to: Vector2) -> int:
	var samples := ceili(from.distance_to(to) * 2.0)
	for i in samples + 1:
		var point := from.lerp(to, float(i) / maxi(samples, 1))
		if arena.depth(point) > INSIDE:
			return 1
	return 0


func _check_lap(stats: Dictionary, lap_name: String, height: float) -> void:
	check(stats.distance_low >= height - 0.6 and stats.distance_high <= height + 5.0,
			"%s: the body stays %.1f-%.1f px from the surface (got %.2f-%.2f)" % [lap_name, height - 0.6, height + 5.0, stats.distance_low, stats.distance_high])
	check(stats.turn <= 0.12, "%s: the body turns at most 0.12 rad per tick (got %.3f)" % [lap_name, stats.turn])
	check(stats.shown_turn <= 0.15, "%s: the drawn body turns at most 0.15 rad per tick (got %.3f)" % [lap_name, stats.shown_turn])
	check(stats.foot_off <= 1.5, "%s: planted feet are on the surface (worst %.2f px)" % [lap_name, stats.foot_off])
	check(stats.slide <= 0.001, "%s: planted feet do not slide (worst %.3f px)" % [lap_name, stats.slide])
	check(stats.foot_jump <= Legs.LEAD * 2.0, "%s: no foot moves more than a step (%.0f px) in a tick (got %.2f)" % [lap_name, Legs.LEAD * 2.0, stats.foot_jump])
	check(stats.knee_jump <= KNEE_JUMP, "%s: no knee pops across, none moves more than %.0f px in a tick (got %.2f at %s)" % [lap_name, KNEE_JUMP, stats.knee_jump, stats.knee_where])
	check(stats.crossings == 0, "%s: no leg segment passes through a tile (%d): %s" % [lap_name, stats.crossings, "; ".join(stats.where)])
	check(stats.neighbours_up == 0, "%s: neighbouring legs never step together (%d)" % [lap_name, stats.neighbours_up])
	check(stats.steps > 20, "%s: the legs step (%d steps)" % [lap_name, stats.steps])
	for key in ["distance_low", "distance_high", "turn", "shown_turn", "foot_off", "foot_jump", "knee_jump", "flips", "crossings"]:
		metric("%s_%s" % [lap_name, key], snappedf(stats[key], 0.001))


func _full_lap(spider: Spider) -> int:
	return ceili(spider.surface.body_length / spider.walk_speed * 60.0) + 30


func test_circles_a_floating_platform() -> void:
	var arena := Arena.new(self, PLATFORM)
	var spider := arena.spawn(arena.face(Vector2i(5, 2), Vector2.UP), {"patrol_distance": 500.0})
	await physics_frames(2)
	check(spider.surface != null and spider.surface.closed, "the platform's outline is one closed loop")
	check_near(spider.surface.length, 192.0, 0.01, "the loop is the platform's perimeter")
	check(spider.circling, "a loop shorter than the patrol range is circled")
	var stats := await _lap(spider, arena, _full_lap(spider))
	check(stats.travel >= spider.surface.body_length, "it went all the way round (%.1f of %.1f px)" % [stats.travel, spider.surface.body_length])
	_check_lap(stats, "platform", Spider.BODY_HEIGHT)
	arena.dispose()


func test_walks_around_an_l_shaped_block() -> void:
	var arena := Arena.new(self, L_BLOCK)
	var spider := arena.spawn(arena.face(Vector2i(4, 2), Vector2.UP), {"patrol_distance": 500.0, "clockwise": false})
	await physics_frames(2)
	check(spider.surface.closed, "the L is one closed loop")
	check_near(spider.surface.length, 256.0, 0.01, "the loop is the L's perimeter")
	var stats := await _lap(spider, arena, _full_lap(spider))
	check(stats.travel >= spider.surface.body_length, "it went all the way round (%.1f of %.1f px)" % [stats.travel, spider.surface.body_length])
	_check_lap(stats, "l_block", Spider.BODY_HEIGHT)
	arena.dispose()


func test_walks_the_inside_walls_of_a_room() -> void:
	var arena := Arena.new(self, ROOM)
	var spider := arena.spawn(arena.face(Vector2i(4, 6), Vector2.UP), {"patrol_distance": 500.0})
	await physics_frames(2)
	check(spider.surface.closed, "the room's inside is one closed loop")
	check_near(spider.surface.length, 2.0 * (160.0 + 80.0), 0.01, "the loop is the inside perimeter")
	check(spider.surface_normal.dot(Vector2.UP) > 0.99, "it starts on the floor")
	var stats := await _lap(spider, arena, _full_lap(spider))
	check(stats.travel >= spider.surface.body_length, "it went all the way round (%.1f of %.1f px)" % [stats.travel, spider.surface.body_length])
	_check_lap(stats, "room", Spider.BODY_HEIGHT)
	arena.dispose()


func test_traces_a_loop_longer_than_its_reach_as_one_loop() -> void:
	var arena := Arena.new(self, ROOM)
	var spider := arena.spawn(arena.face(Vector2i(4, 6), Vector2.UP), {"patrol_distance": 200.0})
	await physics_frames(2)
	check(spider.surface.closed, "a loop longer than the traced reach but shorter than twice it is still closed")
	check_near(spider.surface.length, 480.0, 0.01, "the loop is the inside perimeter, traced once")
	check(not spider.circling, "a loop longer than the patrol range is patrolled, not circled")
	var lowest := INF
	var highest := -INF
	for tick in 1200:
		await get_tree().physics_frame
		var travelled: float = spider.surface.u_delta(spider.surface.start_u, spider.surface.body_u_at(spider.s))
		lowest = minf(lowest, travelled)
		highest = maxf(highest, travelled)
	check(lowest >= -200.5 and highest <= 200.5 and highest - lowest > 390.0, "it patrols 200 px of outline each way (%.1f..%.1f)" % [lowest, highest])
	arena.dispose()


func test_patrols_its_range_and_pauses_at_the_ends() -> void:
	var arena := Arena.new(self, FLOOR)
	var start := arena.face(Vector2i(15, 6), Vector2.UP)
	var spider := arena.spawn(start, {"patrol_distance": 40.0})
	await physics_frames(2)
	var low := INF
	var high := -INF
	var still := 0
	var longest_still := 0
	var reversals := 0
	var last_x := spider.global_position.x
	var last_step := 0.0
	for tick in 600:
		await physics_frames(1)
		var x := spider.global_position.x
		low = minf(low, x)
		high = maxf(high, x)
		var step := x - last_x
		if absf(step) < 0.0001:
			still += 1
			longest_still = maxi(longest_still, still)
		else:
			still = 0
			if last_step != 0.0 and signf(step) != signf(last_step):
				reversals += 1
			last_step = step
		last_x = x
	check(low >= start.x - 40.0 - 0.01 and high <= start.x + 40.0 + 0.01, "it stays within 40 px of its start (%.2f..%.2f around %.1f)" % [low, high, start.x])
	check(low <= start.x - 39.0 and high >= start.x + 39.0, "it reaches both ends (%.2f..%.2f)" % [low, high])
	check(reversals >= 3, "it turns at the ends (%d turns)" % reversals)
	check(longest_still >= int(spider.pause_time * 60.0) - 2, "it pauses at an end (%d ticks still)" % longest_still)
	metric("range", [snappedf(low - start.x, 0.01), snappedf(high - start.x, 0.01)])
	spider.patrol_distance = 0.0
	arena.dispose()

	arena = Arena.new(self, FLOOR)
	spider = arena.spawn(start, {"patrol_distance": 0.0})
	await physics_frames(120)
	check(spider.global_position.distance_to(start + Vector2(0, -Spider.BODY_HEIGHT)) < 0.01, "patrol_distance 0 stands still (at %s)" % spider.global_position)
	check(spider.legs.settled(), "its feet are planted")
	arena.dispose()


func test_turns_around_before_spikes() -> void:
	for late in [false, true]:
		var arena := Arena.new(self, FLOOR)
		var spikes: Node2D = SPIKES.instantiate()
		var spikes_left := arena.face(Vector2i(20, 6), Vector2(-1, -1)).x
		var start := arena.face(Vector2i(12, 6), Vector2.UP)
		if not late:
			arena.holder.add_child(spikes)
			spikes.global_position = Vector2(spikes_left + 16.0, start.y - 16.0)
		var spider := arena.spawn(start, {"patrol_distance": 200.0})
		await physics_frames(2)
		if late:
			arena.holder.add_child(spikes)
			spikes.global_position = Vector2(spikes_left + 16.0, start.y - 16.0)
		var nearest := INF
		var foot_nearest := INF
		var reversed := false
		var last_x := spider.global_position.x
		for tick in 480:
			await physics_frames(1)
			nearest = minf(nearest, spikes_left - spider.global_position.x)
			for foot in spider.legs.foot:
				foot_nearest = minf(foot_nearest, spikes_left - foot.x)
			if spider.global_position.x < last_x - 0.01:
				reversed = true
			last_x = spider.global_position.x
		var label := "spikes placed after the spider" if late else "spikes"
		check(reversed, "%s: it turned around" % label)
		check(foot_nearest > 2.0, "%s: no foot reaches the spikes (closest %.1f px)" % [label, foot_nearest])
		check(nearest > 20.0, "%s: the body stays clear (closest %.1f px)" % [label, nearest])
		metric("closest_foot_" + ("late" if late else "placed"), snappedf(foot_nearest, 0.1))
		arena.dispose()
		await physics_frames(1)


func test_same_positions_on_the_same_ticks() -> void:
	var runs := []
	for run in 2:
		var arena := Arena.new(self, L_BLOCK)
		var spider := arena.spawn(arena.face(Vector2i(4, 2), Vector2.UP), {"patrol_distance": 70.0})
		var trace := PackedVector2Array()
		while spider._tick < 1:
			await physics_frames(1)
		for tick in 300:
			check(spider._tick == tick + 1, "run %d records tick %d (spider at %d)" % [run, tick + 1, spider._tick])
			trace.append(spider.global_position)
			trace.append(spider.body.hub)
			trace.append_array(spider.legs.foot)
			await physics_frames(1)
		runs.append(trace)
		arena.dispose()
	check(runs[0] == runs[1], "two runs give the same body and feet on every tick")


func test_drawn_pose_is_blended_between_ticks() -> void:
	var arena := Arena.new(self, PLATFORM)
	var spider := arena.spawn(arena.face(Vector2i(5, 2), Vector2.UP), {"patrol_distance": 500.0})
	await physics_frames(30)
	var visual = spider.visual
	var before: Vector2 = visual._previous.hub
	var after: Vector2 = visual._current.hub
	check(before.distance_to(after) > 0.3, "the body moved this tick")
	for i in Legs.COUNT:
		if spider.legs.mode[i] == Legs.Mode.PLANTED and visual._previous.feet[i] == visual._current.feet[i]:
			continue
		if spider.legs.mode[i] == Legs.Mode.PLANTED:
			check(false, "a planted foot moved between the drawn ticks (leg %d)" % i)
	spider.reset_physics_interpolation()
	check(visual._fresh, "a reset makes the next drawn tick start from the new pose")
	arena.dispose()


func test_cost_of_ten_spiders() -> void:
	var rows: Array = []
	for y in 12:
		rows.append("........................................")
	for y in [2, 3, 8, 9]:
		rows[y] = "..####....####....####....####....####.."
	var arena := Arena.new(self, rows)
	var spiders: Array[Spider] = []
	for i in 10:
		var column := 3 + (i % 5) * 8
		var row := 2 if i < 5 else 8
		spiders.append(arena.spawn(arena.face(Vector2i(column, row), Vector2.UP), {"patrol_distance": 500.0}))
	await physics_frames(5)
	for spider in spiders:
		spider.set_physics_process(false)
	var ticks := 60
	var tick_ms := INF
	for attempt in 4:
		var started := Time.get_ticks_usec()
		for tick in ticks:
			for spider in spiders:
				spider._physics_process(1.0 / 60.0)
		tick_ms = minf(tick_ms, (Time.get_ticks_usec() - started) / 1000.0 / ticks)

	var canvas := DrawProbe.new()
	canvas.spiders = spiders
	add_child(canvas)
	for frame in 8:
		canvas.queue_redraw()
		await get_tree().process_frame
	var frame_ms := canvas.best_usec / 1000.0
	metric("tick_ms_10", snappedf(tick_ms, 0.001))
	metric("frame_ms_10", snappedf(frame_ms, 0.001))
	check(canvas.frames > 0, "the draw probe ran")
	check(tick_ms < 0.3, "10 spiders cost %.3f ms per physics tick" % tick_ms)
	check(frame_ms < 0.3, "10 spiders cost %.3f ms per drawn frame" % frame_ms)
	canvas.queue_free()
	arena.dispose()


class DrawProbe extends Node2D:
	var spiders: Array[Spider] = []
	var best_usec := INF
	var frames := 0

	func _draw() -> void:
		var started := Time.get_ticks_usec()
		for repeat in 10:
			for spider in spiders:
				spider.visual.paint(self, 0.5)
		best_usec = minf(best_usec, (Time.get_ticks_usec() - started) / 10.0)
		frames += 1
