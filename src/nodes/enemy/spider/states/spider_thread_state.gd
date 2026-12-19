class_name SpiderThreadState
extends SpiderState
## On the thread the body follows the line of the descent and the free legs follow the body.

const REPLANT_DISTANCE := 12.0

var _topped := false


func _enter() -> void:
	_topped = false


func _follow(sway: float, angle: float, delta: float) -> void:
	var hub := spider.descent.hub()
	if sway != 0.0:
		var anchor := spider.thread_anchor_point
		hub = anchor + (hub - anchor).rotated(sway)
		angle += sway
	spider.move_body(hub, delta)
	spider.body.hang(hub, angle, delta)


func _hang(time: float, sway: float, delta: float) -> void:
	_follow(sway, spider.body.head_down(), delta)
	spider.body.reach_spread(time)
	_move_legs(14.0, delta)


func _climb(time: float, sway: float, delta: float) -> void:
	var descent := spider.descent
	var body := spider.body
	_follow(sway, descent.climbing_angle(body.head_down(), body.face()), delta)
	if not descent.replanting and descent.travel <= REPLANT_DISTANCE:
		descent.replanting = true
		if descent.to_perch != spider.perch_index:
			spider.use_perch(descent.to_perch, descent.to_s)
			var along := Vector2.from_angle(descent.top_angle)
			spider.surface_normal = Vector2(along.y, -along.x)
		spider.legs.replant(spider.s, maxf(descent.travel / descent.climb_speed, 0.1))
	if descent.replanting:
		spider.legs.update_surface(spider.body_center, spider.s, spider.s, spider.direction, false, 0.1, delta)
	elif descent.gripping():
		body.reach_climbing(spider.thread_anchor_point, descent.climbed, descent.top_angle, descent.travel)
	elif descent.near_top():
		body.reach_rest_places(spider.perches[descent.to_perch].surface, descent.to_s, descent.top_angle)
	else:
		body.reach_pumping(time)
	_move_legs(40.0 if descent.gripping() else 14.0, delta)
	if descent.travel <= 0.0:
		_reach_top()


func _move_legs(rate: float, delta: float) -> void:
	var body := spider.body
	spider.legs.update_free(body.targets, body.hub, rate, delta, spider.senses.near_tiles(body.hub))
	body.place_hips()
	body.look_at_player()
	body.pick_sides(false, false, delta)


func _reach_top() -> void:
	_topped = true
	spider.on_thread = false
	spider.silk.cut(SpiderSilk.MAIN)
	spider.cooldown_left = spider.attack_cooldown
	spider.place_on_surface()
	spider._perch_ticks = 0
	if spider.descent.from_floor:
		spider.direction = 1 if spider.body.facing >= 0.0 else -1
	_pick_lead()
