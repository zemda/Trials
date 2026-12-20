extends TrialsTest

const Arena := preload("res://tests/spider_arena.gd")
const Legs := preload("res://nodes/enemy/spider/spider_legs.gd")
const ORIGIN := Vector2i(300, -400)
const INSIDE := 0.5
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


func _cave(rows: Array = CAVE) -> Arena:
	level = await load_level("res://levels/level01/Level01.tscn")
	return Arena.new(self, rows, ORIGIN, level)


func _ceiling_y() -> float:
	return (ORIGIN.y + 2) * TILE_SIZE


func _floor_y() -> float:
	return (ORIGIN.y + 10) * TILE_SIZE


func _stand_player(at: Vector2) -> void:
	player().global_position = at
	player().velocity = Vector2.ZERO
	player().reset_physics_interpolation()


## Watches a spider tick by tick through its attack, holding the player with `hold` (null: free), and checks it stays out of the tiles.
func _watch(spider: Spider, arena: Arena, ticks: int, hold: Callable = Callable()) -> Dictionary:
	var watch_log := {"states": [], "centers": [], "hubs": [], "touches": [], "lengths": [], "crossings": 0, "overlaps": 0, "inside": 0, "where": []}
	var query := PhysicsShapeQueryParameters2D.new()
	var circle := CircleShape2D.new()
	circle.radius = Spider.HIT_RADIUS - 0.5
	query.shape = circle
	query.collision_mask = Spider.WORLD_MASK
	for tick in ticks:
		if hold.is_valid():
			hold.call(spider)
		await get_tree().physics_frame
		if not is_instance_valid(spider):
			break
		var state := spider.state_name()
		watch_log.states.append(state)
		watch_log.centers.append(spider.body_center)
		watch_log.hubs.append(spider.body.hub)
		watch_log.touches.append(spider.touches)
		watch_log.lengths.append(spider.thread_length())
		if state in [&"TENSE", &"DROP", &"HANG", &"CLIMB"]:
			var joints: Array[PackedVector2Array] = spider.leg_joints()
			for leg in Legs.COUNT:
				var crossed := _crossings(arena, joints[0][leg], joints[1][leg]) + _crossings(arena, joints[1][leg], joints[2][leg])
				if crossed > 0 and watch_log.where.size() < 4:
					watch_log.where.append("%s leg %d hip %s knee %s foot %s" % [state, leg, joints[0][leg].round(), joints[1][leg].round(), joints[2][leg].round()])
				watch_log.crossings += crossed
			if spider.descent.travel > 1.0:
				query.transform = Transform2D(0.0, spider.body_center)
				if not spider.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
					watch_log.overlaps += 1
				var drawn := spider.body_transform()
				for point in BODY_POINTS:
					if arena.is_solid(drawn * point):
						watch_log.inside += 1
	return watch_log


func _crossings(arena: Arena, from: Vector2, to: Vector2) -> int:
	var samples := ceili(from.distance_to(to) * 2.0)
	for i in samples + 1:
		var point := from.lerp(to, float(i) / maxi(samples, 1))
		if arena.depth(point) > INSIDE:
			return 1
	return 0


func _first(states: Array, state: StringName, from := 0) -> int:
	for i in range(from, states.size()):
		if states[i] == state:
			return i
	return -1


func _check_clear(watch_log: Dictionary, case_name: String) -> void:
	check(watch_log.crossings == 0, "%s: no leg passes through a tile while attacking (%d): %s" % [case_name, watch_log.crossings, "; ".join(watch_log.where)])
	check(watch_log.overlaps == 0, "%s: the body never overlaps the terrain on the thread (%d ticks)" % [case_name, watch_log.overlaps])
	check(watch_log.inside == 0, "%s: no drawn part of the body is inside a tile (%d)" % [case_name, watch_log.inside])


func test_warns_then_drops_to_the_players_chest() -> void:
	var arena := await _cave()
	var spider := arena.spawn(arena.face(Vector2i(10, 1), Vector2.DOWN), {"patrol_distance": 0.0})
	await physics_frames(2)
	check(spider.surface_normal.dot(Vector2.DOWN) > 0.99, "it hangs on the ceiling")
	var top := spider.body_center
	_stand_player(Vector2(top.x + 70.0, _floor_y() - 1.0))
	await physics_frames(20)
	check(spider.state_name() == &"STAND", "a player beside its reach does not set it off (%s)" % spider.state_name())

	_stand_player(Vector2(top.x + 6.0, player().global_position.y))
	var chest_y := player().global_position.y + Spider.PLAYER_CHEST.y
	var watch_log := await _watch(spider, arena, 200)
	var states: Array = watch_log.states
	var tense := _first(states, &"TENSE")
	var drop := _first(states, &"DROP")
	var hang := _first(states, &"HANG")
	var climb := _first(states, &"CLIMB")
	check(tense == 0, "it tenses on the first tick the player is below (tick %d)" % tense)
	var warn_ticks := drop - tense
	check(absi(warn_ticks - roundi(spider.warn_time * 60.0)) <= 1, "it warns for warn_time before dropping (%d ticks)" % warn_ticks)
	var still := true
	var no_touch := true
	var deepest_crouch := 0.0
	for i in range(tense, drop):
		still = still and watch_log.centers[i].distance_to(top) < 0.001
		no_touch = no_touch and watch_log.touches[i] == 0
		deepest_crouch = maxf(deepest_crouch, (watch_log.hubs[i] - top).dot(Vector2.UP))
	check(still, "the body holds its place while it warns")
	check(no_touch, "nothing touches the player before the drop")
	check(deepest_crouch >= 2.5, "it visibly crouches into the ceiling while it warns (%.2f px)" % deepest_crouch)
	check(hang > drop and climb > hang, "it drops, hangs, then climbs (%d %d %d)" % [drop, hang, climb])
	var bottom: Vector2 = watch_log.centers[hang]
	check(absf(bottom.y - chest_y) <= 1.0, "it stops at the player's chest height from when it dropped (%.1f vs %.1f)" % [bottom.y, chest_y])
	check(absf(bottom.x - top.x) < 0.5, "it drops straight down")
	var fall_speed: float = (watch_log.centers[drop + 2].y - watch_log.centers[drop + 1].y) * 60.0
	check_near(fall_speed, spider.drop_speed, 1.0, "it falls at drop_speed")
	check_near(spider.thread_anchor().y, _ceiling_y(), 0.01, "the thread hangs from the ceiling")
	check(watch_log.lengths[hang] > bottom.y - _ceiling_y() - 20.0, "the thread reaches down to the spider (%.1f)" % watch_log.lengths[hang])
	var hang_ticks := climb - hang
	check(absi(hang_ticks - roundi(spider.hang_time * 60.0)) <= 1, "it hangs for hang_time (%d ticks)" % hang_ticks)
	check(watch_log.touches[climb] >= 1, "it reached the player")
	_check_clear(watch_log, "chest")
	metric("warn_ticks", warn_ticks)
	metric("hang_y_error", snappedf(bottom.y - chest_y, 0.01))

	_stand_player(Vector2(top.x + 120.0, _floor_y() - 1.0))
	var back := await _watch(spider, arena, 150)
	var standing := _first(back.states, &"STAND")
	check(standing >= 0, "it climbs back and stands again")
	check(spider.body_center.distance_to(top) < 0.01, "it is back in its place (%s vs %s)" % [spider.body_center, top])
	check(spider.legs.settled(), "all its feet are planted again")
	check(not spider.has_thread() and spider.thread_length() == 0.0, "the thread is gone")
	_check_clear(back, "climb")
	arena.dispose()


func test_drop_stops_at_its_range() -> void:
	var arena := await _cave()
	var spider := arena.spawn(arena.face(Vector2i(10, 1), Vector2.DOWN), {"patrol_distance": 0.0, "drop_range": 60.0})
	await physics_frames(2)
	var top := spider.body_center
	var hover := [top + Vector2(5.0, 40.0 - Spider.PLAYER_CHEST.y)]
	var hold := func(watched: Spider) -> void:
		if watched.state == Spider.State.TENSE:
			hover[0] = top + Vector2(5.0, 110.0 - Spider.PLAYER_CHEST.y)
		_stand_player(hover[0])
	var watch_log := await _watch(spider, arena, 80, hold)
	var hang := _first(watch_log.states, &"HANG")
	check(hang > 0, "it dropped")
	if hang > 0:
		check(absf(watch_log.centers[hang].y - (top.y + 60.0)) <= 1.0, "it stops at drop_range below its place (%.1f below)" % (watch_log.centers[hang].y - top.y))
	_check_clear(watch_log, "range")
	arena.dispose()


func test_drop_stops_above_a_block() -> void:
	var rows := CAVE.duplicate()
	rows[5] = ".........#.........."
	var arena := await _cave(rows)
	var spider := arena.spawn(arena.face(Vector2i(10, 1), Vector2.DOWN) + Vector2(-2.0, 0.0), {"patrol_distance": 0.0})
	await physics_frames(2)
	var top := spider.body_center
	_stand_player(Vector2(top.x + 60.0, _floor_y() - 1.0))
	await physics_frames(20)
	_stand_player(Vector2(top.x + 18.0, player().global_position.y))
	var watch_log := await _watch(spider, arena, 120)
	var hang := _first(watch_log.states, &"HANG")
	check(hang > 0, "it dropped past the block's side")
	if hang > 0:
		var corner := Vector2((ORIGIN.x + 10) * TILE_SIZE, (ORIGIN.y + 5) * TILE_SIZE)
		var gap: float = watch_log.centers[hang].distance_to(corner) - Spider.HIT_RADIUS
		check(watch_log.centers[hang].y < corner.y and gap >= 0.0 and gap <= 1.0,
				"it stops on the thread just above the block's corner (%.2f px clear)" % gap)
		metric("block_gap", snappedf(gap, 0.01))
	_check_clear(watch_log, "block")
	arena.dispose()


func test_returns_to_the_same_patrol() -> void:
	var arena := await _cave()
	var spider := arena.spawn(arena.face(Vector2i(10, 1), Vector2.DOWN), {"patrol_distance": 48.0})
	await physics_frames(2)
	_stand_player(Vector2(spider.home.x + 100.0, _floor_y() - 1.0))
	await physics_frames(50)
	var bounds := [spider.s_min, spider.s_max]
	_stand_player(Vector2(spider.body_center.x, player().global_position.y))
	await physics_frames(1)
	check(spider.state_name() == &"TENSE", "it sets off over the player while patrolling (%s)" % spider.state_name())
	var s := spider.s
	var direction := spider.direction
	_stand_player(Vector2(spider.home.x + 100.0, player().global_position.y))
	var watch_log := await _watch(spider, arena, 240)
	var walking := _first(watch_log.states, &"WALK", _first(watch_log.states, &"CLIMB"))
	check(walking > 0, "it walks again after climbing back")
	check(absf(spider.surface.s_delta(s, spider.s)) <= spider.walk_speed / 60.0 * (watch_log.states.size() - walking) + 0.01,
			"it carries on from where it dropped")
	check(spider.direction == direction or watch_log.states.has(&"PAUSE"), "it keeps its direction")
	check(spider.s_min == bounds[0] and spider.s_max == bounds[1], "its patrol range is unchanged")
	var low := INF
	var high := -INF
	for tick in 300:
		await get_tree().physics_frame
		low = minf(low, spider.body_center.x - spider.home.x)
		high = maxf(high, spider.body_center.x - spider.home.x)
	check(low >= -48.5 and high <= 48.5 and high - low > 80.0, "it patrols the same range as before (%.1f..%.1f)" % [low, high])
	_check_clear(watch_log, "patrol")
	arena.dispose()


func test_touch_knocks_the_player_back() -> void:
	var arena := await _cave()
	var spider := arena.spawn(arena.face(Vector2i(10, 10), Vector2.UP), {"patrol_distance": 0.0})
	await physics_frames(2)
	var center := spider.body_transform() * Spider.HIT_CENTER
	_stand_player(Vector2(center.x + 8.0, _floor_y() - 1.0))
	await physics_frames(1)
	check(spider.touches == 1, "touching its body counts once (%d)" % spider.touches)
	check(player()._knockback_velocity.x > 0.0 and player()._knockback_velocity.y < 0.0, "the player is shoved away and up (%s)" % player()._knockback_velocity)
	var shove := player()._knockback_velocity.length()
	check(shove > spider.knockback_force * 0.7 and shove <= spider.knockback_force + 0.01, "with knockback_force (%.1f)" % shove)
	check(not player().is_dead, "a plain spider does not kill")
	_stand_player(Vector2(center.x + 8.0, _floor_y() - 1.0))
	await physics_frames(10)
	check(spider.touches == 1, "it does not hit again straight away (%d)" % spider.touches)
	arena.dispose()


func test_lethal_touch_kills() -> void:
	var arena := await _cave()
	var spider := arena.spawn(arena.face(Vector2i(10, 10), Vector2.UP), {"patrol_distance": 0.0, "lethal": true})
	await physics_frames(2)
	_deaths = 0
	player().player_death.connect(_count_death)
	var center := spider.body_transform() * Spider.HIT_CENTER
	_stand_player(Vector2(center.x - 6.0, _floor_y() - 1.0))
	await physics_frames(2)
	check(_deaths == 1, "touching a lethal spider kills once (%d)" % _deaths)
	player().player_death.disconnect(_count_death)
	await physics_frames(60)
	check(not player().is_dead, "the player comes back")
	arena.dispose()


func _count_death() -> void:
	_deaths += 1


func test_recreated_after_the_player_dies() -> void:
	var arena := await _cave()
	var settings := {"patrol_distance": 40.0, "walk_speed": 30.0, "drop_range": 90.0, "clockwise": false, "hang_time": 0.5}
	var start := arena.face(Vector2i(10, 10), Vector2.UP)
	var spider := arena.spawn(start, settings)
	var first := spider.get_instance_id()
	await physics_frames(2)
	level._store_initial_level_state()
	await physics_frames(60)
	check(spider.body_center.distance_to(start + Vector2(0.0, -Spider.BODY_HEIGHT)) > 10.0, "it walked away from its place")
	player().die()
	await physics_frames(ceili(level.respawn_delay * Engine.physics_ticks_per_second) + 10)
	var spiders := arena.holder.get_children().filter(func(node: Node) -> bool: return node is Spider and not node.is_queued_for_deletion())
	check(spiders.size() == 1, "one spider is back after the respawn (%d)" % spiders.size())
	if spiders.size() == 1:
		var again: Spider = spiders[0]
		check(again.get_instance_id() != first, "it is a new spider")
		for key in settings:
			check(again.get(key) == settings[key], "its %s is kept" % key)
		check(again.home.distance_to(start) < 0.01, "it starts from its original place (%s vs %s)" % [again.home, start])
		check(again.direction == -1, "it starts walking its original way")
		check(again.body_center.distance_to(start + Vector2(0.0, -Spider.BODY_HEIGHT)) < 8.0, "it stands near its place right after the respawn")
	arena.dispose()
