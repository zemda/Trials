class_name SpiderTense
extends SpiderBraceState


func _enter() -> void:
	super()
	_limit = spider.mode.reach(spider)
	spider.silk.attach(SpiderSilk.PROBE, spider.body.hub, spider.body_center, Vector2.ZERO, true)


func update(delta: float) -> void:
	spider.body.tense(delta, spider.state_time, spider.warn_time)
	_grow_probe(delta, Vector2.DOWN, spider.mode.probe_depth(spider, _limit))
	if not _told():
		return
	_done = true
	_launched = spider.mode.launch(spider)
	if not _launched:
		spider.cooldown_left = spider.attack_cooldown
		spider.silk.cut(SpiderSilk.PROBE)
		spider.legs.replant(spider.s, 0.12)
		_pick_lead()


func _transition() -> int:
	if not _done:
		return states.NONE
	return states.DROP if _launched else _rest()
