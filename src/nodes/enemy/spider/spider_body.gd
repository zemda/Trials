class_name SpiderBody
extends RefCounted
## The body as it is drawn: its pose, the springs it sways on, where it looks and where its free feet reach.

const EYES := Vector2(2.0, -1.5)
const LOOK_RANGE := 170.0
const TURN_TIME := 0.24
const FOLDED: Array[Vector2] = [Vector2(9, 7), Vector2(4, 9), Vector2(-3, 9), Vector2(-8, 7), Vector2(8, -4), Vector2(3, -6), Vector2(-2, -6), Vector2(-7, -4)]
const SPREAD: Array[Vector2] = [Vector2(17, 11), Vector2(7, 17), Vector2(-6, 17), Vector2(-15, 12), Vector2(15, -9), Vector2(6, -14), Vector2(-5, -14), Vector2(-13, -9)]
const RAISED := Vector2(12.0, -12.0)
const MIRROR: Array[int] = [3, 2, 1, 0, 7, 6, 5, 4]
const REAR_PIVOT := Vector2(-10.0, 0.0)
const REAR_PITCH := 0.35
const RISE_PITCH := 0.5
const CLIMB_STROKE := 12.0
const CLIMB_REACH := 16.0
const GRIP := 0.65

var hub := Vector2.ZERO
var angle := 0.0
var facing := 1.0
var look := Vector2.ZERO
var crouch := 0.0
var rear := 0.0
var targets := PackedVector2Array()
var _lag := 0.0
var _lag_speed := 0.0
var _pitch := 0.0
var _pitch_speed := 0.0
var _spider: Spider
var _legs: SpiderLegs


func _init(spider: Spider, legs: SpiderLegs) -> void:
	_spider = spider
	_legs = legs
	targets.resize(SpiderLegs.COUNT)


func face() -> float:
	return 1.0 if facing >= 0.0 else -1.0


func head_down() -> float:
	return PI * 0.5 if facing >= 0.0 else -PI * 0.5


func transform() -> Transform2D:
	return Transform2D(angle, Vector2(face(), 1.0), 0.0, hub)


func turn_to(direction: int, delta: float) -> void:
	facing = move_toward(facing, direction, delta * 2.0 / TURN_TIME)


func walk(delta: float, moving: bool) -> void:
	var spider := _spider
	var s := spider.s
	var direction := spider.direction
	var center := spider.body_center
	var duration := clampf(SpiderLegs.LEAD / spider.walk_speed * 1.3, 0.07, 0.14)
	var s_ahead := s + direction * spider.walk_speed * duration if moving else s
	_legs.update_surface(center, s, s_ahead, direction, moving, duration if moving else 0.1, delta)
	turn_to(direction, delta)
	if moving:
		spring(delta, -direction * spider.walk_speed * 0.035, 0.07)
	else:
		spring(delta)
	crouch = move_toward(crouch, 0.0, delta * 20.0)
	rear = move_toward(rear, 0.0, delta * 3.0)
	var along := Vector2.from_angle(spider.body_angle)
	hub = center + along * _lag + spider.surface_normal * (_legs.bob() - crouch)
	angle = spider.body_angle + _pitch * facing
	_apply_rear()
	place_hips()
	look_at_player()
	pick_sides(false, false, delta)


func tense(delta: float, time: float, warn_time: float) -> void:
	var warn := maxf(warn_time, 0.01)
	var progress := time / warn
	var crouch_target := 3.5 - 2.0 * smoothstep(0.45, 1.0, progress)
	crouch = minf(crouch + delta * 3.5 / maxf(warn * 0.4, 0.01), crouch_target) if progress < 0.45 else move_toward(crouch, crouch_target, delta * 10.0)
	rear = REAR_PITCH * smoothstep(0.45, 1.0, progress)
	_brace(delta, sin(time * TAU * 13.0) * 0.6, true)


func rise(delta: float, time: float, warn_time: float) -> void:
	var progress := time / maxf(warn_time, 0.01)
	crouch = 2.0 * smoothstep(0.0, 0.4, progress)
	rear = RISE_PITCH * smoothstep(0.2, 1.0, progress)
	_brace(delta, sin(time * TAU * 13.0) * 0.5, false)


func _brace(delta: float, shiver: float, heave: bool) -> void:
	var spider := _spider
	var center := spider.body_center
	var normal := spider.surface_normal
	_legs.update_surface(center, spider.s, spider.s, spider.direction, false, 0.1, delta)
	turn_to(spider.direction, delta)
	spring(delta)
	var along := Vector2.from_angle(spider.body_angle)
	hub = center - normal * crouch + along * (_lag + shiver * 0.5)
	if heave:
		hub += normal * shiver * 0.4
	angle = spider.body_angle + _pitch * facing
	_apply_rear()
	place_hips()
	_reach_raised()
	_legs.update_free(targets, hub, 18.0, delta, true)
	look_at_player()
	pick_sides(false, true, delta)


func hang(at: Vector2, turn: float, delta: float) -> void:
	spring(delta)
	crouch = move_toward(crouch, 0.0, delta * 20.0)
	rear = 0.0
	hub = at
	angle = turn


func spring(delta: float, lag_target := 0.0, pitch_target := 0.0) -> void:
	var stiffness := 260.0
	var damping := 18.0
	_lag_speed += (stiffness * (lag_target - _lag) - damping * _lag_speed) * delta
	_lag += _lag_speed * delta
	_pitch_speed += (stiffness * (pitch_target - _pitch) - damping * _pitch_speed) * delta
	_pitch += _pitch_speed * delta


## Tips the head away from the surface by `rear` radians, turning about the abdomen.
func _apply_rear() -> void:
	if rear <= 0.0:
		return
	var pivot := transform() * REAR_PIVOT
	var tilt := -rear * face()
	hub = pivot + (hub - pivot).rotated(tilt)
	angle += tilt


func place_hips() -> void:
	var along := Vector2.from_angle(angle)
	_legs.place_hips(hub, along, Vector2(along.y, -along.x))


func pick_sides(force: bool, bracing: bool, delta: float) -> void:
	var along := Vector2.from_angle(angle)
	var normal := _spider.surface_normal
	_legs.pick_sides(along * face(), hub, Vector2(along.y, -along.x), bracing, _spider.body_center - normal * Spider.BODY_HEIGHT, normal, force, delta)


func look_at_player() -> void:
	var player := _spider.player
	var wanted := Vector2.ZERO
	if player != null:
		var xf := transform()
		var to_player := player.global_position + Spider.PLAYER_CHEST - xf * EYES
		if to_player.length() < LOOK_RANGE:
			var local := xf.basis_xform_inv(to_player)
			wanted = local.normalized() * minf(1.0, local.length() / 12.0)
	look = look.move_toward(wanted, 0.2)


func plant_on_targets() -> void:
	for i in SpiderLegs.COUNT:
		_legs.foot[i] = targets[i]


## Which leg's pose a leg takes: poses are drawn for a spider facing +s, so one facing back uses the mirrored leg's.
func _pose_index(i: int) -> int:
	return i if facing >= 0.0 else MIRROR[i]


## 0 for the front pair, 3 for the rear pair.
func _rank(i: int) -> int:
	return _pose_index(i) % 4


func reach_folded() -> void:
	var xf := transform()
	for i in SpiderLegs.COUNT:
		targets[i] = xf * FOLDED[_pose_index(i)]


func reach_spread(time: float) -> void:
	var xf := transform()
	for i in SpiderLegs.COUNT:
		var local := SPREAD[_pose_index(i)]
		local += Vector2(sin(time * 5.0 + i * 1.7), cos(time * 4.0 + i * 2.3)) * 1.2
		targets[i] = xf * local


func reach_pumping(time: float) -> void:
	var xf := transform()
	for i in SpiderLegs.COUNT:
		var pump := sin(time * 14.0 + SpiderLegs.GROUP[i] * PI)
		targets[i] = xf * SPREAD[_pose_index(i)].lerp(FOLDED[_pose_index(i)], 0.35 + 0.3 * pump)


func _reach_raised() -> void:
	var xf := transform()
	for i in SpiderLegs.COUNT:
		targets[i] = xf * (RAISED if i < 4 else RAISED * Vector2(0.9, 0.85))


## Feet reach for the places they will stand on when it gets there.
func reach_rest_places(outline: SpiderSurface, at_s: float, at_angle: float) -> void:
	var lift := Vector2.from_angle(at_angle).orthogonal() * 2.0
	for i in SpiderLegs.COUNT:
		var u := outline.rest_u(at_s, i)
		targets[i] = outline.point_at(u, outline.edge_at(u)) + lift


## Front legs take the thread hand over hand, each gripping a point that stays put while the body climbs past it; the rear legs trail. Near and far legs straddle the thread, and each comes round to the side its place at the top is on before it gets there.
func reach_climbing(anchor: Vector2, climbed: float, top_angle: float, travel: float) -> void:
	var up := (anchor - hub).normalized()
	var across := up.orthogonal()
	var cycle := climbed / CLIMB_STROKE
	var top_side := signf(Vector2.from_angle(top_angle).dot(across))
	var straddle := 1.0 - 2.0 * smoothstep(SpiderDescent.ROTATE_DISTANCE, SpiderDescent.ROTATE_DISTANCE * 2.0, travel)
	for i in SpiderLegs.COUNT:
		var rank := _rank(i)
		var side := top_side * signf(SpiderLegs.REST[i])
		if side == 0.0:
			side = 1.0
		if i >= 4:
			side *= straddle
		if rank < 2:
			var p := fposmod(cycle + SpiderLegs.GROUP[i] * 0.5, 1.0)
			var reach := CLIMB_REACH - p * CLIMB_STROKE
			var out := 0.0
			if p >= GRIP:
				var q := (p - GRIP) / (1.0 - GRIP)
				reach = lerpf(CLIMB_REACH - GRIP * CLIMB_STROKE, CLIMB_REACH, smoothstep(0.0, 1.0, q))
				out = sin(q * PI) * 4.0
			targets[i] = hub + up * (reach - rank * 3.0) + across * side * (1.5 + out)
		else:
			targets[i] = hub - up * (6.0 + (rank - 2) * 8.0) + across * side * (10.0 - (rank - 2) * 6.0)


## Legs spread and trail against the swing; the front pair reaches into it where the swing gets its push.
func reach_swinging(velocity: Vector2, swing_angle: float, amplitude: float) -> void:
	var xf := transform()
	var drag := (-velocity * 0.03).limit_length(6.0)
	var kick := absf(swing_angle) < minf(0.2, amplitude * 0.4)
	for i in SpiderLegs.COUNT:
		var local := SPREAD[_pose_index(i)].lerp(FOLDED[_pose_index(i)], 0.25)
		var target := xf * local + drag
		if kick and _rank(i) == 0:
			target += velocity.normalized() * 4.0
		targets[i] = target
