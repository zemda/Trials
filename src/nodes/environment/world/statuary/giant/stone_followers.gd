class_name StoneFollowers
extends SeenStone
## People of stone who come a little way after him while he looks away, and stand the moment he looks.

const GRIND := preload("res://nodes/enemy/stone_figure/stone_grind.tscn")
## s behind his back until one goes
const WAITS := 0.25
## px the nearest stops short of him, and the next ones behind it
const KEEPS_OFF := 12.0
const QUEUES := 15.0
const RANKS := 4
## px one is walked from edge to edge, how far it leans and how wide its foot is
const STRIDE := 13.0
const LEAN := 0.07
const FOOT := 6.0

@export var walkers: Array[Sprite2D] = []
@export var speed := 46.0
## px each goes from where he first saw it
@export var way := 90.0
## from x to x of the floor they walk on
@export var lane := Vector2.ZERO

var _homes := PackedVector2Array()
var _ways := PackedFloat32Array()
var _unseen := PackedFloat32Array()
var _walked := PackedFloat32Array()
var _grind: StoneGrind


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	super()
	_grind = GRIND.instantiate()
	add_child(_grind)
	_unseen.resize(walkers.size())
	_walked.resize(walkers.size())
	for one in walkers:
		_homes.append(one.position)
		_ways.append(one.scale.x)


func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED and _grind != null:
		_grind.hush()


func _physics_process(delta: float) -> void:
	var he := _gaze.eyes().x
	var nearest := INF
	for i in walkers.size():
		var one := walkers[i]
		if _gaze.sees(one.global_position):
			_unseen[i] = 0.0
			continue
		_unseen[i] += delta
		if _unseen[i] < WAITS or not _walk(i, he, speed * delta):
			continue
		var off := absf(one.position.x - he)
		if off < nearest:
			nearest = off
			_grind.position = one.position
	_grind.follow(speed if nearest < INF else 0.0)


func reset() -> void:
	_unseen.fill(0.0)
	_walked.fill(0.0)
	for i in walkers.size():
		walkers[i].position = _homes[i]
		walkers[i].rotation = 0.0
		walkers[i].scale.x = _ways[i]
		walkers[i].reset_physics_interpolation()
	_grind.hush()


## true while it gets on
func _walk(i: int, he: float, step: float) -> bool:
	var one := walkers[i]
	var home := _homes[i]
	var stop := he - signf(he - one.position.x) * (KEEPS_OFF + QUEUES * (i % RANKS))
	var to := clampf(stop, maxf(home.x - way, lane.x), minf(home.x + way, lane.y))
	var x := move_toward(one.position.x, to, step)
	var gone := x - one.position.x
	if absf(gone) < step * 0.5:
		return false
	_walked[i] += absf(gone)
	var tilt := LEAN * sin(_walked[i] / STRIDE * PI)
	one.position = Vector2(x, home.y - FOOT * sin(absf(tilt)))
	one.rotation = tilt
	# they are drawn looking to the left
	one.scale.x = -absf(one.scale.x) * signf(gone)
	return true
