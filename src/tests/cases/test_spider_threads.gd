extends TrialsTest
## The spider's thread behaviours: yo-yo rhythm and reach, abseil between ceiling and floor, pendulum swing, the tells before descents, contact, respawn, cost.

const Arena := preload("res://tests/spider_arena.gd")
const Legs := preload("res://nodes/enemy/spider/spider_legs.gd")
const Silk := preload("res://nodes/enemy/spider/spider_thread.gd")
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
