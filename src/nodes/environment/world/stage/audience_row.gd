class_name AudienceRow
extends DepthPlane
## A row of seats before the stage, seen from behind. The dead in it look after him, and get up when they are pleased.

const FRAMES := Vector2i(4, 3)
## px its picture reaches over its place
const OVER := 36.0
## from its place to the elbows it claps with, in pixels of the picture
const ELBOW := Vector2(44.0, 40.0)
const CLAPS := 12.0
## px to both sides of him nobody gets up higher than his feet
const AISLE := 60.0

@export var heads: Texture2D
@export var arm: Texture2D
@export var chair: Texture2D
## pixels of the pictures per px
@export var fine := 1.0
@export var seats := 14
@export var every := 62.0
@export var first := 0.0
@export var height := 420.0
## px it gets up
@export var stands := 26.0
## share of them who clap over their heads
@export_range(0.0, 1.0) var clappers := 0.45
@export var tint := Color.WHITE
@export var seed_value := 1

var taken := 0

var _dead: Array[Sprite2D] = []
## two for each seat, null for those who do not clap
var _arms: Array[Sprite2D] = []
var _rise := PackedFloat32Array()
var _speed := PackedFloat32Array()
var _delay := PackedFloat32Array()
var _is_up := false
var _clock := 0.0


func _ready() -> void:
	super()
	for i in seats:
		_dead.append(_new_dead(i))
		var back := Sprite2D.new()
		back.texture = chair
		back.scale = Vector2.ONE / fine
		back.modulate = tint
		back.position = Vector2(first + every * i, height + 34.0)
		add_child(back)
	_rise.resize(seats)
	_speed.resize(seats)
	_delay.resize(seats)


## someone new takes the next free seat
func seat_one(at_once := false) -> void:
	var i := _seat_of(taken)
	taken += 1
	_dead[i].visible = true
	_rise[i] = 0.0 if at_once else -70.0


func has_room() -> bool:
	return taken < seats


func stand_up(him: Vector2) -> void:
	_is_up = true
	_clock = 0.0
	for i in seats:
		_delay[i] = absf(first + every * i - to_local(him).x) * 0.0012 + fposmod(i * 0.61, 1.0) * 0.25


func sit_down() -> void:
	_is_up = false


func look_at_him(him: Vector2, delta: float) -> void:
	_clock += delta
	var here := to_local(him)
	var under_him := minf(stands, height - OVER - here.y)
	for i in seats:
		var dead := _dead[i]
		if not dead.visible:
			continue
		var away := here.x - dead.position.x
		var up := maxf(under_him, 0.0) if absf(away) < AISLE else stands
		var wants := up + 3.0 * sin(_clock * 9.0 + i * 2.1) if _is_up and _clock > _delay[i] else 0.0
		_speed[i] += ((wants - _rise[i]) * 130.0 - _speed[i] * 13.0) * delta
		_rise[i] += _speed[i] * delta
		dead.position.y = height - _rise[i]
		dead.rotation = lerpf(dead.rotation, clampf(away * 0.0006, -0.22, 0.22), minf(3.0 * delta, 1.0))
		if _arms[2 * i] != null:
			_clap(i)


func _clap(i: int) -> void:
	var up := clampf(_rise[i] / stands, 0.0, 1.0)
	var together := absf(sin(_clock * CLAPS + i * 1.3))
	for k in 2:
		var side := 2.0 * k - 1.0
		var one := _arms[2 * i + k]
		one.visible = up > 0.1
		one.position = Vector2(ELBOW.x * side, lerpf(ELBOW.y + 90.0, ELBOW.y, up))
		one.rotation = -side * lerpf(0.04, 0.34, together)


func _new_dead(i: int) -> Sprite2D:
	var dead := Sprite2D.new()
	var pick := RandomNumberGenerator.new()
	pick.seed = hash(seed_value * 100 + i)
	dead.texture = heads
	dead.hframes = FRAMES.x
	dead.vframes = FRAMES.y
	dead.frame = pick.randi_range(0, FRAMES.x * FRAMES.y - 1)
	dead.centered = false
	dead.offset = Vector2(heads.get_width() / (-2.0 * FRAMES.x), -OVER * fine)
	dead.scale = Vector2.ONE / fine
	dead.position = Vector2(first + every * i + pick.randf_range(-6.0, 6.0), height)
	dead.modulate = tint
	dead.visible = false
	add_child(dead)
	var does_clap := pick.randf() < clappers
	for k in 2:
		_arms.append(_new_arm(dead, k == 1) if does_clap else null)
	return dead


func _new_arm(dead: Sprite2D, is_right: bool) -> Sprite2D:
	var one := Sprite2D.new()
	one.texture = arm
	one.flip_h = is_right
	one.offset = Vector2(0.0, arm.get_height() * -0.5 + 6.0)
	one.show_behind_parent = true
	one.visible = false
	dead.add_child(one)
	return one


## the best seats in the middle go first
func _seat_of(n: int) -> int:
	var side := 1 if n % 2 == 1 else -1
	return ((seats - 1) >> 1) + ((n + 1) >> 1) * side
