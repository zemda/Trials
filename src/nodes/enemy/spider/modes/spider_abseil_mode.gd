class_name SpiderAbseilMode
extends SpiderMode

const SWITCH_EVERY := 4

var _to_perch := 0
var _to_s := 0.0
var _to_hub := Vector2.ZERO
var _span := 0.0


func fits(spider: Spider, _map: TileMapLayer) -> bool:
	var up := spider.surface_normal.y
	return (up >= Spider.CEILING or up <= -Spider.CEILING) and _other_perch_point(spider) != Vector2.INF


func prepare(spider: Spider, map: TileMapLayer) -> bool:
	var point := _other_perch_point(spider)
	var traced := spider.trace_surface(map, point) if point != Vector2.INF else null
	if traced == null:
		return false
	spider.perches.append(spider.perch_on(traced, traced.s_at_u(traced.start_u)))
	return true


func patrols() -> bool:
	return true


func sense(spider: Spider, walking: bool) -> StringName:
	spider._perch_ticks += 1
	var ticks := spider._perch_ticks
	if ticks < spider._ticks(spider.abseil_wait) or ticks % SWITCH_EVERY != 0 or absf(spider.body.facing) < 1.0:
		return &"NONE"
	if _plan_switch(spider):
		return &"TENSE" if spider.surface_normal.y >= Spider.CEILING else &"REAR"
	if walking and _heading_away(spider):
		return &"PAUSE"
	return &"NONE"


func reach(_spider: Spider) -> float:
	return _span


## Lowers itself to the floor it planned to change to.
func launch(spider: Spider) -> bool:
	var from := spider.body_center
	var span := from.distance_to(_to_hub)
	if not spider.senses.path_clear(from, _to_hub):
		spider._perch_ticks = 0
		return false
	spider.start_descent(from, span, (_to_hub - from) / span)
	var descent := spider.descent
	descent.to_perch = _to_perch
	descent.to_s = _to_s
	descent.land_angle = spider.perches[_to_perch].surface.body_angle(_to_s)
	descent.landing = true
	return true


## Hangs from the strand it shot up to the ceiling and starts the climb to it.
func rise(spider: Spider) -> bool:
	var from := spider.body_center
	var span := from.distance_to(_to_hub)
	if not spider.senses.path_clear(from, _to_hub):
		spider._perch_ticks = 0
		return false
	var floor_angle := spider.body.angle
	spider.start_descent(_to_hub, span, (from - _to_hub) / span)
	var descent := spider.descent
	descent.to_perch = _to_perch
	descent.to_s = _to_s
	descent.top_angle = spider.perches[_to_perch].surface.body_angle(_to_s)
	descent.land_angle = floor_angle
	spider.thread_anchor_point = anchor_above(spider)
	spider.silk.attach(SpiderSilk.MAIN, spider.thread_anchor_point, spider.spinneret(), -spider.surface_normal)
	spider.silk.cut(SpiderSilk.PROBE)
	descent.travel = span
	descent.from_floor = true
	descent.climb_speed = spider.climb_speed
	spider.body.rear = 0.0
	return true


## Where the strand it shoots up from the floor sticks to the ceiling.
func anchor_above(spider: Spider) -> Vector2:
	var along := Vector2.from_angle(spider.perches[_to_perch].surface.body_angle(_to_s))
	return _to_hub - Vector2(along.y, -along.x) * Spider.BODY_HEIGHT


## The point straight above a floor place or below a ceiling place where the other surface is, or INF.
func _other_perch_point(spider: Spider) -> Vector2:
	var way := Vector2.DOWN if spider.surface_normal.y >= Spider.CEILING else Vector2.UP
	var most := spider.drop_range + Spider.BODY_HEIGHT
	var reach_to := spider.senses.clear_run(spider.body_center, way, most, 0.0)
	if reach_to >= most or reach_to < Spider.BODY_HEIGHT * 2.0 + 4.0:
		return Vector2.INF
	return spider.body_center + way * reach_to


## Finds where it can change to the other surface from here, straight above or below.
func _plan_switch(spider: Spider) -> bool:
	var normal := spider.surface_normal
	var way := Vector2.DOWN if normal.y >= Spider.CEILING else Vector2.UP
	if absf(normal.y) < Spider.CEILING:
		return false
	var center := spider.body_center
	var other_index := 1 - spider.perch_index
	var other := spider.perches[other_index].surface
	var hit := other.vertical_hit(center, way, spider.drop_range + Spider.BODY_HEIGHT, Spider.CEILING)
	if hit.x < 0.0:
		return false
	var u := hit.x
	if not other.closed and (u < Spider.LEG_MARGIN or u > other.length - Spider.LEG_MARGIN):
		return false
	var target_s := other.s_at_u(u)
	var hub := other.body_point(target_s)
	var along := Vector2.from_angle(other.body_angle(target_s))
	if Vector2(along.y, -along.x).dot(-way) < Spider.CEILING:
		return false
	var span := center.distance_to(hub)
	if spider.senses.clear_run(center, (hub - center) / span, span + Spider.HIT_RADIUS) < span + Spider.HIT_RADIUS - 1.0:
		return false
	if not spider.senses.path_clear(center, hub):
		return false
	_to_perch = other_index
	_to_s = target_s
	_to_hub = hub
	_span = span
	return true


func _heading_away(spider: Spider) -> bool:
	if spider.circling:
		return false
	var start_s := spider.perches[spider.perch_index].start_s
	var toward := signf(start_s - spider.s)
	return toward != 0.0 and int(toward) != spider.direction and absf(start_s - spider.s) > 1.0
