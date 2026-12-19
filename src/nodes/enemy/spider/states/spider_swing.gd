class_name SpiderSwing
extends SpiderState

const GRAVITY := 980.0
const DRAG := 0.02
const PUSH_RATE := 10.0
const SUBSTEPS := 4

var _anchor := Vector2.ZERO
var _length := 0.0


func _enter() -> void:
	var height := Spider.BODY_HEIGHT
	_anchor = spider.body_center - spider.surface_normal * height
	var room := spider.senses.clear_run(_anchor + Vector2.DOWN * height, Vector2.DOWN, spider.swing_length + 8.0) + height
	_length = clampf(minf(spider.swing_length, room - 8.0), height + 8.0, maxf(spider.swing_length, height + 8.0))
	var amplitude := _widest_swing(deg_to_rad(spider.swing_angle))
	spider.swing_amplitude = amplitude
	var k := GRAVITY / _length
	var energy := k * (1.0 - cos(amplitude))
	spider.swing_angle_now = amplitude * sin(TAU * spider.swing_phase)
	spider._omega = signf(cos(TAU * spider.swing_phase)) * sqrt(maxf(2.0 * (energy - k * (1.0 - cos(spider.swing_angle_now))), 0.0))
	spider.thread_anchor_point = _anchor
	spider.on_thread = true
	spider.legs.release_all()
	_place(0.0)
	spider.body_speed = Vector2.ZERO
	var body := spider.body
	body.reach_swinging(spider.body_speed, spider.swing_angle_now, amplitude)
	body.plant_on_targets()
	body.place_hips()
	body.pick_sides(true, false, 0.0)
	spider.silk.attach(SpiderSilk.MAIN, _anchor, spider.spinneret(), spider.surface_normal)


func update(delta: float) -> void:
	var amplitude := spider.swing_amplitude
	var k := GRAVITY / _length
	var energy := k * (1.0 - cos(amplitude))
	var zone := minf(0.2, amplitude * 0.4)
	var h := delta / SUBSTEPS
	var omega := spider._omega
	var angle := spider.swing_angle_now
	for n in SUBSTEPS:
		omega += (-k * sin(angle) - DRAG * omega) * h
		if absf(angle) < zone and omega != 0.0:
			var wanted := signf(omega) * sqrt(maxf(2.0 * (energy - k * (1.0 - cos(angle))), 0.0))
			omega += (wanted - omega) * minf(PUSH_RATE * h, 1.0)
		angle += omega * h
	spider._omega = omega
	spider.swing_angle_now = angle
	_place(delta)
	var body := spider.body
	body.reach_swinging(spider.body_speed, spider.swing_angle_now, amplitude)
	spider.legs.update_free(body.targets, body.hub, 20.0, delta, spider.senses.near_tiles(body.hub))
	body.place_hips()
	body.look_at_player()
	body.pick_sides(false, false, delta)


func _place(delta: float) -> void:
	var angle := spider.swing_angle_now
	var hub := _anchor + Vector2(sin(angle), cos(angle)) * _length
	spider.move_body(hub, delta)
	spider.body.hub = hub
	spider.body.angle = spider.body.head_down() - angle


func _widest_swing(limit: float) -> float:
	var amplitude := 0.0
	var step := deg_to_rad(1.0)
	while amplitude < limit:
		var next := minf(amplitude + step, limit)
		if not _clear_at(next) or not _clear_at(-next):
			return maxf(amplitude - step * 2.0, 0.0)
		amplitude = next
	return amplitude


func _clear_at(theta: float) -> bool:
	var way := Vector2(sin(theta), cos(theta))
	if not spider.senses.body_clear(_anchor + way * _length, spider.body.head_down() - theta, spider.body.face()):
		return false
	var distance := 4.0
	while distance < _length:
		if spider.surface.is_solid(_anchor + way * distance):
			return false
		distance += 4.0
	return true
