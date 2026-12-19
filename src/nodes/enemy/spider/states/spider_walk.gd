class_name SpiderWalk
extends SpiderCrawlState

var _stopped := false


func _enter() -> void:
	super()
	_stopped = false


func update(delta: float) -> void:
	var step := spider.walk_speed * delta
	var moving := true
	_stopped = false
	if spider.circling:
		spider.s += spider.direction * step
	else:
		var limit := spider.s_max if spider.direction > 0 else spider.s_min
		var left := (limit - spider.s) * spider.direction
		if left <= step:
			spider.s = limit
			moving = left > 0.0
			_stopped = true
		else:
			spider.s += spider.direction * step
	if not _stopped and spider.senses.hazard_ahead():
		_stop_at_hazard()
	_crawl(delta, moving, not _stopped)


func _stop_at_hazard() -> void:
	_stopped = true
	var length := spider.surface.body_length
	if spider.circling:
		spider.circling = false
		if spider.direction > 0:
			spider.s_min = spider.s - length + Spider.LEG_MARGIN * 2.0
		else:
			spider.s_max = spider.s + length - Spider.LEG_MARGIN * 2.0
	if spider.direction > 0:
		spider.s_max = spider.s
	else:
		spider.s_min = spider.s


func _transition() -> int:
	if _wanted == &"NONE" and _stopped:
		return states.PAUSE
	return super()
