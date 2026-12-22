class_name SpiderBraceState
extends SpiderState
## The tell before every trip on the thread: it braces with its front legs raised while a strand reaches out.

const PROBE_SPEED := 900.0

var _probe := 0.0
var _limit := 0.0
var _done := false
var _launched := false


func _enter() -> void:
	_probe = 0.0
	_done = false
	_launched = false
	spider.legs.raise_front(spider.body.facing > 0.0)


func _told() -> bool:
	return spider.state_ticks >= spider._ticks(spider.warn_time)


func progress() -> float:
	return clampf(float(spider.state_ticks) / maxi(spider._ticks(spider.warn_time), 1), 0.0, 1.0)


func _grow_probe(delta: float, way: Vector2, depth: float) -> void:
	var speed := maxf(PROBE_SPEED, depth / maxf(spider.warn_time * 0.5, 0.05))
	_probe = minf(_probe + speed * delta, depth)
	var tail := SpiderDescent.PROBE_TAIL if _probe >= depth else 0.0
	spider.silk.hold(SpiderSilk.PROBE, spider.body.hub, spider.body_center + way * (_probe + tail))
