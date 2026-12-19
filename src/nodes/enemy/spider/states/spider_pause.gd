class_name SpiderPause
extends SpiderCrawlState

var _turned := false
var _over := false


func _enter() -> void:
	super()
	_over = false
	# a pause right after a landing has already turned
	_turned = (get_parent() as FSM).state_history.back() is SpiderDrop
	if _turned:
		spider.state_time = maxf(spider.pause_time - SpiderBody.TURN_TIME * 1.25, 0.0)


func update(delta: float) -> void:
	if not _turned and spider.state_time >= spider.pause_time * 0.3:
		_turned = true
		spider.direction = -spider.direction
	_over = spider.state_time >= spider.pause_time
	if _over:
		_pick_lead()
	_crawl(delta, false, _over)


func _transition() -> int:
	if _wanted == &"NONE" and _over:
		return states.WALK
	return super()
