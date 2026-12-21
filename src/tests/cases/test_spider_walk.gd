extends TrialsTest

const Arena := preload("res://tests/spider_arena.gd")
const Legs := preload("res://nodes/enemy/spider/spider_legs.gd")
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
