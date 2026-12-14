class_name HoundRig
extends Node2D
## Poses the cut-out pieces on physics ticks; physics interpolation smooths them between ticks.

const EYE_CLOSED := preload("res://assets/sprites/enemy/hound/eye_closed.svg")
const LEG_NAMES: Array[String] = ["NearHind", "NearFront", "FarHind", "FarFront"]
const WALK_OFFSETS: Array[float] = [0.0, 0.25, 0.5, 0.75]
const GALLOP_OFFSETS: Array[float] = [0.0, 0.42, 0.1, 0.52]
const BOUND_OFFSETS: Array[float] = [0.0, 0.5, 0.04, 0.56]
const WALK_SPEED := 50.0
const GALLOP_SPEED := 140.0
const WALK_STANCE := 0.62
const GALLOP_STANCE := 0.3
const TURN_RATE := 0.67
const SETTLE := 0.35
const GLOW_REST := 0.3

## How far a foot reaches ahead of and behind its hip in a stride (px); the stride follows from it.
@export var reach := 5.0
## How high a swinging foot lifts (px).
@export var step_height := 3.0
## How far the body rises in each suspension of the gallop (px).
@export var bob := 1.5
## How much the body rocks in a gallop (radians).
@export var rock := 0.07
## How much the body leans into a change of speed (radians per 1000 px/s²).
@export var lean := 0.1
## Fast gait moves the hind legs together, like a hare, instead of a rotary gallop.
@export var bound := false

var hound: Hound
var ground := 7.0

var _legs: Array[Leg] = []
var _accented: Array[CanvasItem] = []
var _eye_open: Texture2D
var _body_rest := Vector2.ZERO
var _torso_bottom := 0.0
var _phase := 0.0
var _speed := 0.0
var _last_x := 0.0
var _has_last := false
var _facing := 1.0
var _clock := 0.0
var _ticks := 0
var _squash := 0.0
var _fall := 0.0
var _was_on_floor := true

var _body := Vector2.ZERO
var _pitch := 0.0
var _scale := Vector2.ONE
var _head := 0.0
var _jaw := 0.0
var _ear := 0.0
var _tail := 0.0
var _glow := GLOW_REST
var _eyes := true

var _t_body := Vector2.ZERO
var _t_pitch := 0.0
var _t_scale := Vector2.ONE
var _t_head := 0.0
var _t_jaw := 0.0
var _t_ear := 0.0
var _t_tail := 0.0
var _t_glow := GLOW_REST
var _t_eyes := true
var _t_feet: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var _exact_feet := false
var _shiver := 0.0

@onready var body: Node2D = $Body
@onready var torso: Sprite2D = $Body/Torso
@onready var tail: Sprite2D = $Body/Tail
@onready var neck: Node2D = $Body/Neck
@onready var head: Sprite2D = $Body/Neck/Head
@onready var jaw: Sprite2D = $Body/Neck/Head/Jaw
@onready var ear: Sprite2D = $Body/Neck/Head/Ear
@onready var eye: Sprite2D = $Body/Neck/Head/Eye
@onready var glow: Sprite2D = $Body/Neck/Head/Glow
@onready var hip: Marker2D = $Body/Hip
@onready var shoulder: Marker2D = $Body/Shoulder

var _rest_neck := 0.0
var _rest_jaw := 0.0
var _rest_ear := 0.0
var _rest_tail := 0.0


class Leg:
	var thigh: Sprite2D
	var shin: Sprite2D
	var upper := 5.0
	var lower := 5.0
	var front := false
	var rest_x := 0.0
	var foot := Vector2.ZERO


func setup(parent_hound: Hound, radius: float) -> void:
	hound = parent_hound
	ground = radius
	_body_rest = body.position
	_rest_neck = neck.rotation
	_rest_jaw = jaw.rotation
	_rest_ear = ear.rotation
	_rest_tail = tail.rotation
	_eye_open = eye.texture
	_torso_bottom = torso.offset.y + torso.texture.get_height() if torso.texture != null else 4.0
	for leg_name in LEG_NAMES:
		var leg := Leg.new()
		leg.thigh = get_node(leg_name)
		leg.shin = leg.thigh.get_node("Shin")
		leg.upper = leg.shin.position.y
		leg.lower = (leg.shin.get_node("Paw") as Node2D).position.y
		leg.front = leg_name.ends_with("Front")
		var anchor := shoulder if leg.front else hip
		leg.rest_x = _body_rest.x + anchor.position.x + (1.0 if leg.front else 0.0)
		leg.foot = Vector2(leg.rest_x, ground)
		_legs.append(leg)
	for node in find_children("Accent*", "CanvasItem"):
		_accented.append(node)
	_facing = float(parent_hound.facing)
	scale.x = _facing
	_apply()


func apply_accent(color: Color) -> void:
	for node in _accented:
		node.modulate = color
	eye.modulate = color if _eyes else Color.WHITE
	glow.modulate = Color(color, _glow)


func head_point() -> Vector2:
	return head.global_position


func front_foot_point() -> Vector2:
	return to_global(_legs[1].foot)


func step(delta: float) -> void:
	_clock += delta
	_ticks += 1
	var on_floor := hound.is_on_floor()
	var x := hound.global_position.x
	var moved := x - _last_x if _has_last else 0.0
	_last_x = x
	_has_last = true
	var previous := _speed
	_speed = lerpf(_speed, absf(moved) / delta, 0.4)
	var accel := (_speed - previous) / delta
	if on_floor and not _was_on_floor:
		_squash = clampf(_fall / 450.0, 0.25, 1.0)
	if not on_floor:
		_fall = maxf(hound.velocity.y, 0.0)
	_was_on_floor = on_floor
	_squash *= 0.72
	_turn()

	_reset_targets()
	match hound.state_name():
		&"SLEEP":
			_pose_sleep()
		&"WAKE":
			_pose_wake((hound.fsm.current_state as HoundWake).progress())
		&"CROUCH":
			_pose_crouch((hound.fsm.current_state as HoundCrouch).progress(), true)
		&"LUNGE":
			_pose_air(true)
		&"RECOVER":
			if on_floor and absf(hound.velocity.x) > 10.0:
				_pose_skid()
			elif on_floor:
				_pose_pant()
			else:
				_pose_air(false)
		_:
			var hunt := hound.hunt
			if not on_floor:
				_pose_air(false)
			elif hunt.skidding:
				_pose_skid()
			elif hunt.windup_progress() > 0.0:
				_pose_crouch(hunt.windup_progress(), false)
			elif _speed > 4.0:
				_pose_run(moved, accel)
			else:
				_pose_stand(hunt.unreachable and not hunt.is_navigating())
	_settle()
	_apply()


func _turn() -> void:
	var target := float(hound.facing)
	if _facing != target:
		_facing = move_toward(_facing, target, TURN_RATE)
		if absf(_facing) < 0.05:
			_facing = 0.05 * target
	scale.x = _facing


func _reset_targets() -> void:
	_t_body = Vector2.ZERO
	_t_pitch = 0.0
	_t_scale = Vector2.ONE
	_t_head = 0.0
	_t_jaw = 0.0
	_t_ear = 0.0
	_t_tail = 0.0
	_t_glow = GLOW_REST
	_t_eyes = true
	_exact_feet = false
	_shiver = 0.0
	for i in _legs.size():
		_t_feet[i] = Vector2(_legs[i].rest_x, ground)


func _pose_run(moved: float, accel: float) -> void:
	var gallop := clampf((_speed - WALK_SPEED) / (GALLOP_SPEED - WALK_SPEED), 0.0, 1.0)
	var stance := lerpf(WALK_STANCE, GALLOP_STANCE, gallop)
	var stride := 2.0 * reach / stance
	_phase = fposmod(_phase + absf(moved) / stride, 1.0)
	for i in _legs.size():
		var leg := _legs[i]
		var fast := BOUND_OFFSETS[i] if bound else GALLOP_OFFSETS[i]
		var p := fposmod(_phase + lerpf(WALK_OFFSETS[i], fast, gallop), 1.0)
		if p < stance:
			_t_feet[i] = Vector2(leg.rest_x + reach * (1.0 - 2.0 * p / stance), ground)
		else:
			var u := (p - stance) / (1.0 - stance)
			var lift := step_height * (0.7 + 0.5 * gallop) * sin(PI * u)
			_t_feet[i] = Vector2(leg.rest_x + reach * (-1.0 + 2.0 * smoothstep(0.0, 1.0, u)), ground - lift)
	_exact_feet = true
	_t_body.y = -bob * gallop * (0.5 - 0.5 * cos(TAU * 2.0 * _phase))
	_t_pitch = rock * gallop * sin(TAU * (_phase - 0.2)) + clampf(accel * lean / 1000.0, -0.25, 0.25) \
			+ 0.05 * gallop
	_t_head = -0.04 + 0.05 * gallop * sin(TAU * _phase) + _look_angle() * (1.0 - gallop) * 0.6
	_t_ear = -0.55 * gallop
	_t_tail = -0.3 * gallop + 0.08 * sin(TAU * _phase)
	_t_jaw = 0.12 * gallop


func _pose_stand(prowl: bool) -> void:
	_t_head = _look_angle()
	if prowl:
		_t_body.y = 2.0
		_t_pitch = 0.05
		_t_tail = 0.12 + 0.18 * sin(_clock * 3.0)
		_t_ear = 0.1
		for i in _legs.size():
			_t_feet[i].x += 1.0 if _legs[i].front else -1.0
	else:
		_t_body.y = 0.4 * sin(_clock * 3.2)
		_t_tail = 0.05 * sin(_clock * 2.0)


func _pose_crouch(progress: float, lunge: bool) -> void:
	var e := 1.0 - pow(1.0 - progress, 3.0)
	_t_body = Vector2(-e if lunge else 0.0, (3.0 if lunge else 2.5) * e)
	_t_pitch = 0.1 * e
	_t_head = _look_angle() * 0.5 + 0.15 * e
	for i in _legs.size():
		if _legs[i].front:
			_t_feet[i].x += 1.5 * e
	if lunge:
		_t_jaw = 0.35 * e
		_t_ear = -0.85 * e
		_t_tail = 0.35 * e
		_t_glow = GLOW_REST + (1.0 - GLOW_REST) * e * (0.8 + 0.2 * sin(_clock * 45.0))
		if progress > 0.2:
			_shiver = 0.6 if int(_ticks / 2.0) % 2 == 0 else -0.6
	else:
		_t_ear = -0.2 * e
		_t_tail = 0.2 * e


func _pose_air(lunge: bool) -> void:
	var vy := hound.velocity.y
	var vx := absf(hound.velocity.x)
	var rising := clampf(-vy / 300.0, -1.0, 1.0)
	var k := 0.5 + 0.5 * rising
	for i in _legs.size():
		var leg := _legs[i]
		var length := leg.upper + leg.lower
		var joint_y := ground - length
		if leg.front:
			_t_feet[i] = Vector2(leg.rest_x + reach * lerpf(0.8, 1.5, k), joint_y + length * lerpf(0.95, 0.55, k))
		else:
			_t_feet[i] = Vector2(leg.rest_x - reach * lerpf(0.3, 1.6, k), joint_y + length * lerpf(0.85, 0.6, k))
	_t_pitch = clampf(atan2(vy, maxf(vx, 80.0)) * 0.55, -0.45, 0.5)
	var stretch := clampf(Vector2(vx, vy).length() / 2200.0, 0.0, 0.12)
	_t_scale = Vector2(1.0 + stretch, 1.0 - stretch * 0.6)
	_t_ear = -0.6
	_t_tail = -0.25 + 0.35 * rising
	if lunge:
		_t_jaw = 0.6
		_t_head = -0.1
		_t_glow = 1.0
		_t_ear = -1.0


func _pose_skid() -> void:
	for i in _legs.size():
		_t_feet[i].x += reach * (1.3 if _legs[i].front else 0.4)
	_t_body.y = 1.5
	_t_pitch = -0.16
	_t_head = -0.1
	_t_ear = -0.4
	_t_tail = 0.25


func _pose_pant() -> void:
	var breath := sin(_clock * 14.0)
	_t_body.y = 1.0 + 0.5 * breath
	_t_head = 0.18
	_t_jaw = 0.25 + 0.12 * breath
	_t_ear = -0.3
	_t_tail = -0.15


func _pose_sleep() -> void:
	var lie := maxf(ground - (_body_rest.y + _torso_bottom) - 1.0, 0.0)
	_t_body.y = lie + 0.5 * sin(_clock * 2.4)
	_t_head = 0.55
	_t_ear = -1.0
	_t_tail = -0.9
	_t_eyes = false
	_t_glow = 0.0
	for i in _legs.size():
		_t_feet[i].x += 10.0 if _legs[i].front else 6.0


func _pose_wake(progress: float) -> void:
	_pose_sleep()
	var asleep := [_t_body, _t_pitch, _t_head, _t_jaw, _t_ear, _t_tail, _t_feet.duplicate()]
	_reset_targets()
	_pose_stand(false)
	var t := smoothstep(0.15, 0.75, progress)
	_t_body = (asleep[0] as Vector2).lerp(_t_body, t)
	_t_head = lerpf(asleep[2], _t_head, t)
	_t_tail = lerpf(asleep[5], _t_tail, t)
	for i in _legs.size():
		_t_feet[i] = (asleep[6][i] as Vector2).lerp(_t_feet[i], t)
	_t_ear = lerpf(-1.0, 0.0, smoothstep(0.0, 0.2, progress)) + 0.25 * sin(clampf(progress * 4.0, 0.0, 1.0) * PI)
	_t_eyes = progress > 0.06
	_t_glow = GLOW_REST + (1.0 - GLOW_REST) * (1.0 - smoothstep(0.08, 0.6, progress)) if _t_eyes else 0.0
	if not hound.alerted and progress > 0.25 and progress < 0.8:
		var howl := sin((progress - 0.25) / 0.55 * PI)
		_t_head = lerpf(_t_head, -0.95, howl)
		_t_jaw = 0.4 * howl
		_t_body.y += 1.0 * howl


func _look_angle() -> float:
	var player := hound.target()
	if player == null:
		return 0.0
	var eye_at := neck.global_position
	var to := player.global_position + Vector2(0.0, -14.0) - eye_at
	var forward := to.x * float(hound.facing)
	if forward < 2.0:
		return 0.0
	return clampf(atan2(to.y, forward), -0.6, 0.5)


func _settle() -> void:
	_body = _body.lerp(_t_body, 0.4)
	_pitch = lerpf(_pitch, _t_pitch, 0.35)
	_scale = _scale.lerp(_t_scale, 0.5)
	_head = lerpf(_head, _t_head, 0.3)
	_jaw = lerpf(_jaw, _t_jaw, 0.45)
	_ear = lerpf(_ear, _t_ear, 0.35)
	_tail = lerpf(_tail, _t_tail, 0.25)
	_glow = lerpf(_glow, _t_glow, 0.4)
	_eyes = _t_eyes
	for i in _legs.size():
		_legs[i].foot = _t_feet[i] if _exact_feet else _legs[i].foot.lerp(_t_feet[i], SETTLE)


func _apply() -> void:
	body.position = _body_rest + _body + Vector2(_shiver, 2.0 * _squash)
	body.rotation = _pitch
	torso.scale = _scale * Vector2(1.0 + 0.14 * _squash, 1.0 - 0.14 * _squash)
	neck.rotation = _rest_neck + _head
	jaw.rotation = _rest_jaw + _jaw
	ear.rotation = _rest_ear + _ear
	tail.rotation = _rest_tail + _tail
	eye.texture = _eye_open if _eyes else EYE_CLOSED
	if hound != null:
		eye.modulate = hound.accent if _eyes else Color.WHITE
		glow.modulate = Color(hound.accent, _glow)
	for leg in _legs:
		_place(leg)


func _place(leg: Leg) -> void:
	var anchor := shoulder if leg.front else hip
	var joint := body.transform * anchor.position
	leg.thigh.position = joint
	var to := leg.foot - joint
	var reach_max := leg.upper + leg.lower - 0.01
	var distance := clampf(to.length(), absf(leg.upper - leg.lower) + 0.01, reach_max)
	var aim := atan2(-to.x, to.y)
	var cosine := (leg.upper * leg.upper + distance * distance - leg.lower * leg.lower) / (2.0 * leg.upper * distance)
	var bend := acos(clampf(cosine, -1.0, 1.0))
	var thigh_angle := aim - bend if leg.front else aim + bend
	leg.thigh.rotation = thigh_angle
	var knee := joint + Vector2(-sin(thigh_angle), cos(thigh_angle)) * leg.upper
	var below := leg.foot - knee
	leg.shin.rotation = atan2(-below.x, below.y) - thigh_angle
