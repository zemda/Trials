class_name ThreadLine
extends StaticBody2D
## One thread between two spots: loose behind him while he flies, then tied. Flat it is floor, steep it is a ladder.

signal gone(line: ThreadLine)
signal severed(line: ThreadLine)

enum Way { AWAY, LOOSE, TIED, TIGHT, ROLLING }

const GROUP := &"threads"
const THICK := 6.0
const POINTS := 25
## px at its ends that lie flush with the ledge while he steps over, half a body and a step
const FLUSH := 11.0
## px from there to where it gives freely
const STIFF := 12.0
const OVERLAP := 5.0
## px beside it that are still on it
const WEIGHED_FROM := 12.0
## seconds a loose one takes to lie close under a wheel
const PRESS_TIME := 0.06
## it runs over who holds on to it, under his fists
const IN_FRONT := 2
## the notes of the music, a thread rings on the one next to its length
const NOTES: Array[float] = [0.5, 0.595, 0.667, 0.749, 0.891, 1.0, 1.189, 1.335, 1.498, 1.782, 2.0]

## degrees, what is steeper is climbed
@export_range(0.0, 80.0) var steepest_floor := 40.0
## px it gives under him in the middle, for a thread as long as this
@export var gives := 13.0
@export var gives_at := 160.0
## Hz times px, short ones sound higher
@export var pitch := 620.0
@export_range(0.0, 1.0) var damping := 0.11
## share of his speed it takes when he lands on it
@export_range(0.0, 1.0) var catches := 0.55
## px of the thread that rings as recorded, and px/s that make it as loud
@export var hums_at := 190.0
@export var loud_at := 340.0
## seconds the ends take to the rock, and to roll it up
@export var tie_time := 0.1
@export var roll_time := 0.34
@export var bright := Color(1.0, 1.0, 1.0)
## there is rock in its way
@export var dull := Color(0.42, 0.38, 0.42)
@export var flat_cord: Texture2D
@export var knotted_cord: Texture2D

## counts every tie and roll up, to look again only then
static var changes := 0
## the physics tick one of them last had him on it
static var borne := -1

var way := Way.AWAY
## only a slam between these shares of it cuts it
var frayed := Vector2(0.0, 1.0)
## where it is tied, left one first
var left := Vector2.ZERO
var right := Vector2.ZERO
## where he took off
var began := Vector2.ZERO
## it would stay if he landed now
var holds := false
## a new one does not roll it up
var stays := false
## threads one of its ends is tied to
var hangs_on: Array[ThreadLine] = []

var _string := StringShape.new()
var _tones := PackedFloat32Array()
var _sines := PackedFloat32Array()
var _points := PackedVector2Array()
var _from_left := Vector2.ZERO
var _from_right := Vector2.ZERO
var _age := 0.0
var _layer := 0
var _was_on := false
var _fall := 0.0
var _trim := Vector2.ZERO
var _sag := 0.0
var _ends_at := Callable()
## physics frame somebody last moved its ends
var _led := -2
## px something heavy gives it, where, and the physics frame it last did
var _weight := 0.0
var _weight_at := 0.5
var _weighed := -2
## how close the loose one lies under a wheel, its middle in the last tick and in this one, and the physics frame of that
var _pressed := 0.0
var _wheel_was := Vector2.ZERO
var _wheel := Vector2.ZERO
var _wheel_size := 0.0
var _wheeled := -2

@onready var ladder: ThreadLadder = $Ladder
@onready var _box: CollisionShape2D = $Box
@onready var _cord: Line2D = $Cord
@onready var _knots: Array[Sprite2D] = [$KnotLeft, $KnotRight]
@onready var _ball: Sprite2D = $Ball
@onready var _cue: SoundCue = $Cue


func _ready() -> void:
	_layer = collision_layer
	_tones.resize(StringShape.TONES)
	_points.resize(POINTS)
	for i in POINTS:
		for k in StringShape.TONES:
			_sines.append(sin((k + 1) * PI * i / float(POINTS - 1)))
	_put_away()
	add_to_group(GROUP)
	add_to_group(SlamShockwave.RECEIVERS)


## it trails from where he took off, hung with a belly
func trail(from: Vector2, to: Vector2, would_hold: bool, delta: float) -> void:
	if way != Way.LOOSE:
		way = Way.LOOSE
		visible = true
		z_index = 0
		set_process(true)
		_age = 0.0
		_string.slacken(0.0)
		_string.tune(2.2, 0.35)
		_cord.self_modulate = dull
		_show_knots(false)
	_lead(from, to)
	holds = would_hold
	_age += delta
	var is_pressed := Engine.get_physics_frames() == _wheeled
	_pressed = move_toward(_pressed, float(is_pressed), delta / PRESS_TIME)
	_string.step(delta, 0.0 if is_pressed else 6.0 + left.distance_to(right) * 0.09)
	_cord.self_modulate = _cord.self_modulate.lerp(bright if holds else dull, 1.0 - exp(-18.0 * delta))


## loose it already shows what it will be
func look_steep(on: bool) -> void:
	var cord := knotted_cord if on else flat_cord
	if _cord.texture != cord:
		_twist(cord)


func tie(a: Vector2, b: Vector2, plucked := true) -> void:
	var turned := a.x > b.x
	_from_left = right if turned else left
	_from_right = left if turned else right
	left = b if turned else a
	right = a if turned else b
	way = Way.TIED
	began = a
	holds = true
	changes += 1
	visible = true
	_ball.visible = false
	set_process(true)
	z_index = 1
	_age = 0.0 if plucked else tie_time
	_trim = Vector2.ZERO
	_was_on = false
	_cord.self_modulate = bright
	_string.tune(clampf(pitch / length(), 2.4, 9.0), damping)
	_string.slacken(0.0)
	if plucked:
		_pluck(90.0, 0.37, &"tied")
	collision_layer = 0 if is_steep() else _layer
	_size_box()
	_box.rotation = slope()
	_place_box(0.0)
	ladder.hang(self)
	_twist(knotted_cord if is_steep() else flat_cord)
	_show_knots(true)
	set_physics_process(true)


## tied to something that moves: called every tick, it neither plucks nor hangs a ladder
func stretch(a: Vector2, b: Vector2) -> void:
	var turned := a.x > b.x
	var is_new := way != Way.TIED
	_from_left = left
	_from_right = right
	left = b if turned else a
	right = a if turned else b
	_led = Engine.get_physics_frames()
	if is_new:
		way = Way.TIED
		visible = true
		z_index = 1
		_from_left = left
		_from_right = right
		_trim = Vector2.ZERO
		_ball.visible = false
		_twist(flat_cord)
		_string.tune(9.0, damping)
		_string.slacken(0.0)
		set_physics_process(true)
	changes += 1
	_cord.self_modulate = dull if is_steep() else bright
	collision_layer = 0 if is_steep() else _layer
	_size_box()
	_box.rotation = slope()
	_place_box(_sag)
	_show_knots(true)
	set_process(true)


## straight between where it began and somebody it hauls there, who says where it ends a share of the tick on
func tighten(ends_at: Callable, tint: Color, delta: float) -> void:
	if way != Way.TIGHT:
		way = Way.TIGHT
		_ends_at = ends_at
		z_index = 0
		changes += 1
		collision_layer = 0
		ladder.take_down()
		_show_knots(false)
		_twist(flat_cord)
		_cord.self_modulate = tint
		_string.tune(9.0, damping)
		_pluck(140.0, 0.6, &"taut")
		set_process(true)
	_lead(began, ends_at.call(1.0))
	_string.step(delta)


func roll_up() -> void:
	if way in [Way.AWAY, Way.ROLLING]:
		return
	if way == Way.TIED and _cue.is_inside_tree():
		_cue.say_at(left, &"roll_up")
	way = Way.ROLLING
	changes += 1
	_age = 0.0
	collision_layer = 0
	ladder.take_down()
	_show_knots(false)
	_ball.visible = true
	set_physics_process(true)
	set_process(true)


## gone at once, without rolling up
func drop() -> void:
	if way == Way.AWAY:
		return
	changes += 1
	ladder.take_down()
	_put_away()


## somebody else takes it away, with all that hangs on it
func sever(how := &"tear") -> void:
	if way != Way.TIED:
		return
	_cue.note = 0.0
	_cue.say_at((left + right) * 0.5, how)
	roll_up()
	severed.emit(self)


## a blade over this box cuts it
func cut(box: Rect2) -> void:
	if way != Way.TIED:
		return
	var a := left.lerp(right, _trim.x / length())
	var b := right.lerp(left, _trim.y / length())
	if ThreadCut.crosses(a, b, box):
		sever(&"cut")


func slammed(feet: Vector2) -> void:
	if way != Way.TIED or is_steep() or not _spans(feet.x):
		return
	var share := share_at(feet.x)
	if share >= frayed.x and share <= frayed.y and absf(feet.y - height_at(feet.x)) < 14.0 + 10.0 * absf(tan(slope())):
		sever()


## px torn away from its left and right end
func trim(from_left: float, from_right: float) -> void:
	_trim = Vector2(from_left, from_right)
	_size_box()
	_place_box(_sag)
	set_process(true)


## rings without anybody on it, px/s
func hum(speed: float) -> void:
	if way != Way.TIED:
		return
	_pluck(speed, 0.5)
	set_process(true)


## tossed up, without a sound
func fling(speed: float) -> void:
	if way != Way.TIED:
		return
	_string.strike(-speed, 0.5)
	set_process(true)


## something else is on it in this tick, px it gives under that in the middle
func weigh(at: Vector2, px: float) -> void:
	if way != Way.TIED or is_steep() or not _spans(at.x) or absf(at.y - height_at(at.x)) > WEIGHED_FROM:
		return
	_weight = px
	_weight_at = share_at(at.x)
	_weighed = Engine.get_physics_frames()


## the loose one bears a wheel in this tick, that pulls it taut
func press(wheel: Vector2, radius: float) -> void:
	_wheel_was = wheel if _pressed == 0.0 else _wheel
	_wheel = wheel
	_wheel_size = radius
	_wheeled = Engine.get_physics_frames()


func length() -> float:
	return left.distance_to(right)


func slope() -> float:
	return (right - left).angle()


func is_steep() -> bool:
	return climbs(left, right)


## a thread between them would be a ladder
func climbs(from: Vector2, to: Vector2) -> bool:
	return absf(to.y - from.y) > absf(to.x - from.x) * tan(deg_to_rad(steepest_floor))


## his place on it from 0 to 1
func share_at(x: float) -> float:
	return clampf((x - left.x) / maxf(right.x - left.x, 1.0), 0.0, 1.0)


func height_at(x: float) -> float:
	var at := share_at(x)
	return lerpf(left.y, right.y, at) + _give(at)


## a spot of it, a loose one may begin on the right
func point_at(share: float) -> Vector2:
	return left.lerp(right, share) + Vector2(0.0, _give(share))


func carries(player: Player) -> bool:
	if way != Way.TIED or is_steep() or not player.is_on_floor():
		return false
	var body := player.body_rect()
	var x := body.get_center().x
	return _spans(x) and absf(body.end.y - height_at(x)) < 6.0


func _physics_process(delta: float) -> void:
	_age += delta
	_pressed = move_toward(_pressed, 0.0, delta / PRESS_TIME)
	match way:
		Way.TIED:
			_bear(delta)
		Way.ROLLING:
			_string.step(delta)
			if _age >= roll_time:
				_put_away()
				gone.emit(self)


func _bear(delta: float) -> void:
	var player := GameManager.get_player()
	var on := carries(player)
	var at := share_at(player.global_position.x)
	var weighed := not on and Engine.get_physics_frames() - _weighed <= 1
	if weighed:
		at = _weight_at
	var asleep := not on and not _was_on and not weighed and not _is_led() and _age > tie_time + 0.1 and _string.is_still()
	set_process(not asleep)
	if on:
		borne = Engine.get_physics_frames()
		if not _was_on:
			_pluck(_fall * catches, at)
		_string.step(delta, gives * minf(length() / gives_at, 1.3), at)
	else:
		if _was_on:
			_pluck(-46.0, at)
		_fall = maxf(player.velocity.y, 0.0)
		if asleep:
			return
		_string.step(delta, _weight * minf(length() / gives_at, 1.3) if weighed else 0.0, at)
	_was_on = on
	_place_box(_give(at))


func _process(_delta: float) -> void:
	_string.blend(Engine.get_physics_interpolation_fraction(), _tones)
	var pulled := smoothstep(0.0, 1.0, minf(_age / tie_time, 1.0)) if way == Way.TIED else 1.0
	if _is_led():
		pulled = Engine.get_physics_interpolation_fraction()
	var a := to_local(_from_left.lerp(left, pulled))
	var b := to_local(_from_right.lerp(right, pulled) if way != Way.TIGHT else _ends_at.call(Engine.get_physics_interpolation_fraction()))
	if way == Way.ROLLING:
		var rolled := smoothstep(0.0, 1.0, minf(_age / roll_time, 1.0))
		b = b.lerp(a, rolled)
		_ball.position = b
		_ball.rotation = rolled * length() * 0.1
		_ball.scale = Vector2.ONE * lerpf(0.35, 1.0, rolled)
	for i in POINTS:
		var at := a.lerp(b, i / float(POINTS - 1))
		for k in StringShape.TONES:
			at.y += _tones[k] * _sines[i * StringShape.TONES + k]
		_points[i] = at
	if _pressed > 0.0:
		_lay_under_wheel(a, b)
	if _trim != Vector2.ZERO and way == Way.TIED:
		_points = ThreadCut.shorten(_points, _trim.x / length(), 1.0 - _trim.y / length())
	_cord.points = _points


## straight to its rim, round below it and straight on, a wheel over the line is touched by its foot alone
func _lay_under_wheel(a: Vector2, b: Vector2) -> void:
	var wheel := to_local(_wheel_was.lerp(_wheel, Engine.get_physics_interpolation_fraction()))
	if (wheel.x - a.x) * (wheel.x - b.x) >= 0.0:
		return
	var side := signf(b.x - a.x)
	var first := (a - wheel).angle() - side * acos(minf(_wheel_size / wheel.distance_to(a), 1.0))
	var round_it := angle_difference(first, (b - wheel).angle() + side * acos(minf(_wheel_size / wheel.distance_to(b), 1.0)))
	if round_it * side > 0.0:
		first = PI * 0.5
		round_it = 0.0
	var on := wheel + Vector2.from_angle(first) * _wheel_size
	var off := wheel + Vector2.from_angle(first + round_it) * _wheel_size
	var to_rim := a.distance_to(on)
	var past_rim := to_rim + absf(round_it) * _wheel_size
	var whole := past_rim + off.distance_to(b)
	for i in POINTS:
		var way_on := whole * i / float(POINTS - 1)
		var at := a.move_toward(on, way_on)
		if way_on >= past_rim:
			at = off.move_toward(b, way_on - past_rim)
		elif way_on > to_rim:
			at = wheel + Vector2.from_angle(first + side * (to_rim - way_on) / _wheel_size) * _wheel_size
		_points[i] = _points[i].lerp(at, _pressed)


func _is_led() -> bool:
	return way == Way.TIED and Engine.get_physics_frames() - _led <= 1


func _spans(x: float) -> bool:
	var run := (right.x - left.x) / maxf(length(), 1.0)
	return x > left.x + _trim.x * run and x < right.x - _trim.y * run


func _size_box() -> void:
	var intact := maxf(length() - _trim.x - _trim.y, 0.0)
	(_box.shape as RectangleShape2D).size = Vector2(intact + 2.0 * OVERLAP, THICK)


func _pluck(speed: float, at: float, key := &"hum") -> void:
	_string.strike(speed, at)
	_cue.note = _note() if key == &"hum" else 0.0
	_cue.say_at((left + right) * 0.5, key, clampf(absf(speed) / (loud_at * catches), 0.05, 1.0) if key == &"hum" else 1.0)


func _note() -> float:
	var tone := hums_at / maxf(length(), 1.0)
	var best := NOTES[0]
	for note in NOTES:
		if absf(note / tone - 1.0) < absf(best / tone - 1.0):
			best = note
	return best


func _give(at: float) -> float:
	var end := minf(at, 1.0 - at) * length()
	return _string.offset(at) * smoothstep(FLUSH, FLUSH + STIFF, end)


func _place_box(give: float) -> void:
	_sag = give
	var under := Vector2.from_angle(slope() + PI * 0.5)
	var along := Vector2.from_angle(slope()) * (_trim.x - _trim.y) * 0.5
	_box.position = to_local((left + right) * 0.5) + along + under * THICK * 0.5 + Vector2(0.0, give)


func _lead(from: Vector2, to: Vector2) -> void:
	began = from
	left = from
	right = to
	_from_left = from
	_from_right = to


func _twist(cord: Texture2D) -> void:
	_cord.texture = cord
	_cord.width = cord.get_height()


func _show_knots(on: bool) -> void:
	_knots[0].visible = on
	_knots[1].visible = on
	_knots[0].position = to_local(left)
	_knots[1].position = to_local(right)


func _put_away() -> void:
	way = Way.AWAY
	visible = false
	_ball.visible = false
	collision_layer = 0
	hangs_on.clear()
	stays = false
	_pressed = 0.0
	set_physics_process(false)
	set_process(false)
