class_name RamRig
extends Node2D
## Poses the cut-out pieces on physics ticks; physics interpolation smooths them between ticks.

const HORN := preload("res://assets/sprites/enemy/ram/ram_horn.svg")
const HORN_LETHAL := preload("res://assets/sprites/enemy/ram/ram_horn_lethal.svg")
const HEADS: Array[Texture2D] = [preload("res://assets/sprites/enemy/ram/ram_head.svg"), preload("res://assets/sprites/enemy/ram/ram_head_down.svg")]
const HORNS: Array[Texture2D] = [HORN, preload("res://assets/sprites/enemy/ram/ram_horn_down.svg")]
const HORNS_LETHAL: Array[Texture2D] = [HORN_LETHAL, preload("res://assets/sprites/enemy/ram/ram_horn_lethal_down.svg")]
const BLINKERS: Array[Texture2D] = [preload("res://assets/sprites/enemy/ram/ram_blinker.svg"), preload("res://assets/sprites/enemy/ram/ram_blinker_down.svg")]
const EYES: Array[Vector2] = [Vector2(11.0, -1.0), Vector2(9.0, 6.0)]
const SNOUTS: Array[Vector2] = [Vector2(17.0, 6.0), Vector2(10.0, 15.0)]
const LETHAL_EYE := Color(1.0, 0.35, 0.21)
const CALM_EYE := Color(0.85, 0.88, 1.0)
const LEG_NAMES: Array[String] = ["NearHind", "NearFront", "FarHind", "FarFront"]
const WALK_OFFSETS: Array[float] = [0.0, 0.5, 0.5, 0.0]
const GALLOP_OFFSETS: Array[float] = [0.0, 0.5, 0.1, 0.6]
const WALK_STRIDE := 22.0
const GALLOP_STRIDE := 46.0
const WALK_SWING := 0.38
const GALLOP_SWING := 0.75
const EASE := 0.35
const PAWS := 3
const PAW_SHARE := 0.72
const HEAD_DOWN := 0.62
const HEAD_DROP := Vector2(2.0, 6.0)
const LEG_LENGTH := 11.0
const GLOW_LETHAL := 0.35
const STAR_RADIUS := Vector2(11.0, 3.0)
const STARS_X := 8.0

var ram: Ram

var _legs: Array[Sprite2D] = []
var _leg_rest: Array[Vector2] = []
var _phase := 0.0
var _last_x := 0.0
var _clock := 0
var _facing := 1.0
var _squash := 0.0
var _recoil := 0.0
var _last_state := &""
var _paw_scrapes := 0
var _lethal := false
var _neck_rest := Vector2.ZERO
var _pose := 0

var _body := Vector2.ZERO
var _pitch := 0.0
var _head := 0.0
var _slump := 0.0
var _spread := 0.0
var _drop := 0.0
var _glow := 0.0

@onready var body: Node2D = $Body
@onready var torso: Sprite2D = $Body/Torso
@onready var tail: Sprite2D = $Body/Tail
@onready var neck: Node2D = $Body/Neck
@onready var head: Sprite2D = $Body/Neck/Head
@onready var horn: Sprite2D = $Body/Neck/Head/Horn
@onready var blinker: Sprite2D = $Body/Neck/Head/Blinker
@onready var eye: Sprite2D = $Body/Neck/Head/Eye
@onready var glow: Sprite2D = $Body/Neck/Head/Glow
@onready var stars: Node2D = $Stars


func setup(parent: Ram) -> void:
	ram = parent
	for leg_name in LEG_NAMES:
		var leg: Sprite2D = get_node(leg_name)
		_legs.append(leg)
		_leg_rest.append(leg.position)
	_neck_rest = neck.position
	_last_x = ram.global_position.x
	_facing = float(ram.facing)
	scale.x = _facing
	stars.visible = false


func apply_look(lethal: bool) -> void:
	_lethal = lethal
	horn.texture = (HORNS_LETHAL if lethal else HORNS)[_pose]
	eye.modulate = LETHAL_EYE if lethal else CALM_EYE
	glow.modulate = Color(eye.modulate, GLOW_LETHAL if lethal else 0.0)
	glow.visible = lethal


func show_blinkers(shown: bool) -> void:
	blinker.visible = shown


func head_point() -> Vector2:
	return head.global_position


func snout_point() -> Vector2:
	return head.to_global(SNOUTS[_pose])


func front_foot_point() -> Vector2:
	return _legs[1].to_global(Vector2(0.0, 11.0))


func hind_foot_point() -> Vector2:
	return _legs[0].to_global(Vector2(0.0, 11.0))


func paw_scrapes() -> int:
	return _paw_scrapes


func step(_delta: float) -> void:
	_clock += 1
	var state := ram.state_name()
	if state != _last_state:
		_enter(state)
		_last_state = state
	var moved := ram.global_position.x - _last_x
	_last_x = ram.global_position.x
	if ram.facing != 0 and float(ram.facing) != _facing and state != &"STUN" and state != &"DEAD":
		_facing = float(ram.facing)
		scale.x = _facing
		reset_physics_interpolation()
	var ridden := ram.carries(ram.target())

	var t_body := Vector2.ZERO
	var t_pitch := 0.0
	var t_head := 0.0
	var t_slump := 0.0
	var t_spread := 0.0
	var t_drop := 0.0
	var t_glow := GLOW_LETHAL if _lethal else 0.0
	var swing := 0.0
	var offsets := WALK_OFFSETS
	var paw := INF
	var shiver := 0.0
	var nod := 0.0
	var head_shake := 0.0

	match state:
		&"IDLE", &"RETURN":
			if absf(moved) > 0.05 and ram.is_on_floor():
				_phase += absf(moved) / WALK_STRIDE
				swing = WALK_SWING
				t_body.y = -absf(sin(_phase * TAU)) * 0.8
			else:
				t_body.y = sin(_clock * 0.07) * 0.4
		&"WINDUP":
			var windup := ram.fsm.current_state as RamWindup
			var p := windup.progress()
			var e := 1.0 - pow(1.0 - p, 3.0)
			t_head = HEAD_DOWN * minf(p * 1.6, 1.0)
			t_drop = e
			t_pitch = 0.13 * e
			t_body = Vector2(-3.5 * e, 0.0 if ridden else 3.0 * e)
			t_glow = lerpf(t_glow, 1.0, e) * (0.8 + 0.2 * sin(_clock * 1.9))
			if p < PAW_SHARE:
				var cycle := p / PAW_SHARE * PAWS
				var f := cycle - floorf(cycle)
				paw = -0.7 * f / 0.35 if f < 0.35 else -0.7 + 1.2 * (f - 0.35) / 0.65
				var scrape := floori(cycle)
				if f >= 0.6 and scrape >= _paw_scrapes:
					_paw_scrapes = scrape + 1
			else:
				shiver = 0.6 if _clock % 2 == 0 else -0.6
		&"CHARGE":
			_phase += absf(moved) / GALLOP_STRIDE
			offsets = GALLOP_OFFSETS
			swing = GALLOP_SWING
			t_head = HEAD_DOWN
			t_drop = 1.0
			t_pitch = 0.06
			t_glow = maxf(t_glow, 0.7)
			t_body.y = -absf(sin(_phase * TAU)) * 2.0
		&"SKID":
			var skid := ram.fsm.current_state as RamSkid
			t_head = 0.15
			t_pitch = -0.09
			t_spread = 0.55
			if skid.speed <= 0.0 and skid.at_ledge:
				var wobble := exp(-skid.settle * 0.12)
				t_pitch = 0.12 * sin(skid.settle * 0.9) * wobble
				t_head = 0.3 + 0.2 * sin(skid.settle * 0.9) * wobble
		&"STUN":
			var stun := ram.fsm.current_state as RamStun
			t_slump = 0.0 if ridden else 4.0
			t_spread = 0.7
			t_head = HEAD_DOWN
			t_drop = 0.6
			shiver = roundf(sin(stun.ticks * 0.11))
			nod = roundf(1.4 * cos(stun.ticks * 0.11))
		&"WAKE":
			var wake := ram.fsm.current_state as RamWake
			var w := wake.progress()
			t_slump = 0.0 if ridden else 4.0 * (1.0 - w)
			shiver = 1.4 * sin(wake.ticks * 1.7) * (1.0 - w)
			head_shake = 0.35 * sin(wake.ticks * 1.3) * (1.0 - w)
		&"DEAD":
			var dead := ram.fsm.current_state as RamDead
			var d := dead.progress()
			t_slump = 9.0
			t_spread = 0.9
			t_head = 0.7
			modulate.a = clampf(1.4 - d * 1.4, 0.0, 1.0)

	_body = _body.lerp(t_body, EASE)
	_pitch = lerpf(_pitch, t_pitch, EASE)
	_head = lerpf(_head, t_head, EASE)
	_slump = lerpf(_slump, t_slump, EASE)
	_spread = lerpf(_spread, t_spread, EASE)
	_drop = lerpf(_drop, t_drop, EASE)
	_glow = lerpf(_glow, t_glow, EASE)
	_squash = move_toward(_squash, 0.0, 0.08)
	_recoil = move_toward(_recoil, 0.0, 0.6)

	body.position = Vector2(_recoil + shiver, -25.0 + _body.y + _slump)
	body.rotation = _pitch
	body.scale = Vector2(1.0 - 0.22 * _squash, 1.0 + 0.16 * _squash)
	var pose := 1 if _head > HEAD_DOWN * 0.5 else 0
	neck.rotation = _head - HEAD_DOWN * pose + head_shake
	neck.position = _neck_rest + HEAD_DROP * _drop + Vector2(0.0, nod)
	if pose != _pose:
		_set_pose(pose)
	glow.visible = _glow > 0.02
	glow.modulate.a = _glow
	tail.rotation = -0.2 - 0.5 * _spread if state == &"CHARGE" else -0.2 + 0.15 * sin(_clock * 0.09)

	for i in _legs.size():
		var leg := _legs[i]
		var front := i % 2 == 1
		var angle := swing * sin(TAU * (_phase + offsets[i]))
		if _spread > 0.01:
			angle += -_spread if front else _spread * 0.7
		if i == 1 and paw < INF:
			angle = paw
		leg.rotation = angle
		var lift := LEG_LENGTH * (1.0 - cos(angle)) if _spread > 0.01 else _slump * 0.6
		leg.position = _leg_rest[i] + Vector2(_recoil * 0.5, lift)
		leg.scale.y = 1.0 - 0.18 * maxf(-sin(TAU * (_phase + offsets[i])), 0.0) * (1.0 if swing > 0.0 else 0.0)
	_pose_stars(state)


func _set_pose(pose: int) -> void:
	_pose = pose
	head.texture = HEADS[pose]
	horn.texture = (HORNS_LETHAL if _lethal else HORNS)[pose]
	blinker.texture = BLINKERS[pose]
	eye.position = EYES[pose]
	glow.position = EYES[pose] + Vector2.ONE
	neck.reset_physics_interpolation()


func _enter(state: StringName) -> void:
	modulate.a = 1.0
	if state == &"WINDUP":
		_paw_scrapes = 0
	if state == &"STUN":
		_squash = 1.0
		_recoil = -5.0
	eye.visible = state != &"STUN" and state != &"DEAD"


func _pose_stars(state: StringName) -> void:
	if state != &"STUN":
		stars.visible = false
		return
	var stun := ram.fsm.current_state as RamStun
	var left := stun.remaining()
	var shown := clampi(ceili(left * 3.0 - 0.001), 0, 3)
	var period := maxi(2, roundi(2.0 + 10.0 * left * 3.0))
	var blink_on := shown > 1 or floori(stun.ticks / float(period)) % 2 == 0
	var appearing := not stars.visible
	stars.visible = true
	stars.position = Vector2(STARS_X, -46.0 + _slump)
	for i in stars.get_child_count():
		var star := stars.get_child(i) as Sprite2D
		var angle := stun.ticks * 0.12 + TAU * i / 3.0
		star.position = Vector2(cos(angle) * STAR_RADIUS.x, sin(angle) * STAR_RADIUS.y)
		star.visible = i < shown and blink_on
		star.modulate.v = 1.0 if sin(angle) > 0.0 else 0.6
	if appearing:
		stars.reset_physics_interpolation()
