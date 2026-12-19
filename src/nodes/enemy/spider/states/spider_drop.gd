class_name SpiderDrop
extends SpiderThreadState

var _arrived := false
var _landed := false
var _turned_back := false


func _enter() -> void:
	super()
	_arrived = false
	_landed = false
	_turned_back = false


func update(delta: float) -> void:
	var descent := spider.descent
	var speed := spider.lower_speed if descent.landing else spider.drop_speed
	descent.travel = minf(descent.travel + speed * delta, descent.length)
	if descent.travel < descent.length:
		_drop(delta)
	elif descent.landing:
		_follow(0.0, descent.dropping_angle(spider.body.head_down()), delta)
		_land(delta)
	else:
		_arrived = true
		spider.silk.cut(SpiderSilk.PROBE)
		var room := spider.senses.sway_room(descent.top + descent.way * descent.travel, maxf(descent.length + Spider.BODY_HEIGHT, 8.0))
		descent.begin_hang(speed, room)
		_hang(0.0, 0.0, delta)


func _drop(delta: float) -> void:
	var descent := spider.descent
	var body := spider.body
	_follow(0.0, descent.dropping_angle(body.head_down()), delta)
	if descent.landing and descent.length - descent.travel < SpiderDescent.LAND_DISTANCE:
		body.reach_rest_places(spider.perches[descent.to_perch].surface, descent.to_s, descent.land_angle)
	else:
		body.reach_folded()
	_move_legs(30.0, delta)
	var silk := spider.silk
	if silk.is_on(SpiderSilk.PROBE):
		if (descent.probe_end - body.hub).dot(descent.way) < 2.0:
			silk.cut(SpiderSilk.PROBE)
		else:
			silk.hold(SpiderSilk.PROBE, body.hub, descent.probe_end)


## Lets go of the thread on the floor and walks off the short way first.
func _land(delta: float) -> void:
	_landed = true
	var descent := spider.descent
	spider.silk.release(spider.body_speed * 0.2)
	spider.silk.cut(SpiderSilk.PROBE)
	spider.on_thread = false
	descent.landing = false
	spider.use_perch(descent.to_perch, descent.to_s)
	spider.place_on_surface()
	spider.legs.replant(spider.s, 0.08)
	spider.direction = 1 if spider.body.facing >= 0.0 else -1
	spider._perch_ticks = 0
	spider.cooldown_left = spider.attack_cooldown
	_pick_lead()
	if spider.patrols():
		var ahead := spider.s_max - spider.s if spider.direction > 0 else spider.s - spider.s_min
		var behind := spider.s - spider.s_min if spider.direction > 0 else spider.s_max - spider.s
		if not spider.circling and ahead < behind:
			_turned_back = true
			spider.direction = -spider.direction
	spider.body.walk(delta, false)


func _transition() -> int:
	if _landed:
		return states.PAUSE if _turned_back else _rest()
	if _arrived:
		return states.HANG
	return states.NONE
