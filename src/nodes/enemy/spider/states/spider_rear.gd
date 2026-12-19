class_name SpiderRear
extends SpiderBraceState

var _abseil: SpiderAbseilMode


func _enter() -> void:
	super()
	_abseil = spider.mode as SpiderAbseilMode
	spider.thread_anchor_point = _abseil.anchor_above(spider)
	_limit = spider.body_center.distance_to(spider.thread_anchor_point)
	spider.silk.attach(SpiderSilk.PROBE, spider.body.hub, spider.body.hub, Vector2.ZERO, true)


func update(delta: float) -> void:
	spider.body.rise(delta, spider.state_time, spider.warn_time)
	var silk := spider.silk
	if silk.is_on(SpiderSilk.PROBE):
		_grow_probe(delta, Vector2.UP, _limit)
		if _probe >= _limit:
			silk.cut(SpiderSilk.PROBE)
			silk.attach(SpiderSilk.MAIN, spider.thread_anchor_point, spider.spinneret(), -spider.surface_normal)
	if not _told():
		return
	_done = true
	_launched = _abseil.rise(spider)
	if not _launched:
		silk.cut(SpiderSilk.PROBE)
		silk.cut(SpiderSilk.MAIN)
		spider.legs.replant(spider.s, 0.12)
		_pick_lead()


func _transition() -> int:
	if not _done:
		return states.NONE
	return states.CLIMB if _launched else _rest()
