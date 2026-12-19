class_name SpiderAmbushMode
extends SpiderMode


func patrols() -> bool:
	return true


func sense(spider: Spider, _walking: bool) -> StringName:
	return &"TENSE" if _can_drop(spider) else &"NONE"


func _can_drop(spider: Spider) -> bool:
	if spider.cooldown_left > 0.0 or spider.surface_normal.y < Spider.CEILING:
		return false
	var player := spider.player
	if player == null:
		return false
	var center := spider.body_center
	var chest := player.global_position + Spider.PLAYER_CHEST
	var below := chest.y - center.y
	if absf(chest.x - center.x) > spider.drop_width or below < Spider.HIT_RADIUS or below > spider.drop_range:
		return false
	return spider.senses.line_clear(center, chest)


func reach(spider: Spider) -> float:
	return spider.senses.reach_below(spider.body_center, spider.drop_range)


func probe_depth(spider: Spider, limit: float) -> float:
	var player := spider.player
	if player == null:
		return 0.0
	return clampf(player.global_position.y + Spider.PLAYER_CHEST.y - spider.body_center.y, 0.0, limit)


func launch(spider: Spider) -> bool:
	var player := spider.player
	if player == null:
		return false
	var top := spider.body_center
	var bottom := minf(player.global_position.y + Spider.PLAYER_CHEST.y, top.y + spider.drop_range)
	if bottom <= top.y + 1.0:
		return false
	var safe := spider.senses.cast_fraction(top, Vector2(0.0, bottom - top.y))
	spider.start_descent(top, maxf((bottom - top.y) * safe - 0.5, 0.0), Vector2.DOWN)
	spider.descent.hang_ticks = spider._ticks(spider.hang_time)
	spider.descent.climb_speed = spider.climb_speed
	return true
