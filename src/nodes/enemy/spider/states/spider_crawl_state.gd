class_name SpiderCrawlState
extends SpiderState
## Standing, walking or pausing on the outline, where the thread mode decides when it comes down.

var _wanted: StringName = &"NONE"


func _enter() -> void:
	_wanted = &"NONE"


func _crawl(delta: float, moving: bool, walking: bool) -> void:
	spider.place_on_surface()
	spider.body.walk(delta, moving)
	_wanted = spider.mode.sense(spider, walking)


func _transition() -> int:
	return states[_wanted]
