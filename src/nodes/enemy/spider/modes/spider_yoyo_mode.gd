class_name SpiderYoyoMode
extends SpiderMode


func fits(spider: Spider, _map: TileMapLayer) -> bool:
	return spider.surface_normal.y >= Spider.CEILING


func sense(spider: Spider, _walking: bool) -> StringName:
	return &"TENSE" if _due(spider) else &"NONE"


## On the tick its rhythm starts the tell, warn_time before each descent.
func _due(spider: Spider) -> bool:
	var period := spider._yoyo_ticks
	return (spider._tick + spider._yoyo_offset) % period == posmod(period - spider._ticks(spider.warn_time), period)


func reach(spider: Spider) -> float:
	return spider.senses.reach_below(spider.body_center, spider.yoyo_depth)


func launch(spider: Spider) -> bool:
	var length := spider.senses.reach_below(spider.body_center, spider.yoyo_depth)
	if length < 1.0:
		return false
	spider.start_descent(spider.body_center, length, Vector2.DOWN)
	var tps := Engine.physics_ticks_per_second
	var fall := ceili(length / spider.drop_speed * tps)
	var spare := spider._yoyo_ticks - spider._ticks(spider.warn_time) - fall - 3
	var descent := spider.descent
	descent.hang_ticks = clampi(spider._ticks(spider.yoyo_hold), 0, maxi(spare - 2, 0))
	descent.climb_speed = maxf(spider.climb_speed, length * tps / maxi(spare - descent.hang_ticks, 1))
	return true
