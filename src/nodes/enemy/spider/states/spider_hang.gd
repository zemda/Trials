class_name SpiderHang
extends SpiderThreadState

var _climbing := false


func _enter() -> void:
	super()
	_climbing = false


func update(delta: float) -> void:
	var descent := spider.descent
	var time := spider.state_time
	var sway := sin(time * TAU / 1.6) * descent.sway * (1.0 - 0.4 * time / maxf(spider.hang_time, 0.01))
	descent.bounce = descent.bounce_amp * exp(-time * SpiderDescent.BOUNCE_RATE) * absf(sin(time * TAU * SpiderDescent.BOUNCE_HZ))
	if spider.state_ticks < descent.hang_ticks:
		_hang(time, sway, delta)
		return
	_climbing = true
	descent.begin_climb(descent.plan_turn(spider.senses, spider.body.face(), spider.body.head_down()))
	_climb(0.0, sway, delta)


func _transition() -> int:
	if _topped:
		return _rest()
	if _climbing:
		return states.CLIMB
	return states.NONE
