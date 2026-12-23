class_name LandThings
extends Node2D

enum Way { ANY, OVER, UNDER }

const AWAY := -100000.0
const GIVES_WAY := 0.4

@export var land: SlidingLand
## px after which a child comes again
@export var period := 672.0
## a child further left than this comes again, one without a start goes round the picture
@export var ends := -160.0
## they set off when he first stands on this house, always there without one
@export var starts_on: WalkingHouse
## or so many px before it, for a rhythm that begins with his jump
@export var early := 0.0
## only if he goes over its roof then, or lower down
@export var way := Way.ANY
## and are over once he stands on this one
@export var stops_on: WalkingHouse
## px down that they go out of his way then
@export var gives_way := 320.0
## or they run on behind the houses and kill nobody
@export var runs_on := false

var _things: Array[Node2D] = []
var _places := PackedVector2Array()
var _last := 0.0
var _runs := false
# s since he is through
var _over := -1.0


func _ready() -> void:
	process_physics_priority = -11
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	for thing: Node2D in get_children():
		thing.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
		_things.append(thing)
		_places.append(thing.position)
	reset()


func reset() -> void:
	if starts_on == null:
		return
	_runs = false
	_over = -1.0
	for i in _things.size():
		_put_away(i)


func _physics_process(delta: float) -> void:
	var gone := land.gone - _last
	_last = land.gone
	if starts_on == null:
		_go_round(gone)
		return
	if not _runs:
		if not _is_there():
			return
		_runs = true
		_disarm(false)
		for i in _things.size():
			_things[i].visible = true
			_put(i, _places[i])
	if _over < 0.0 and stops_on != null and WalkingHouse.mount() == stops_on:
		_over = 0.0
		_disarm(runs_on)
	elif _over >= 0.0:
		_over += delta
	for i in _things.size():
		if _things[i].visible:
			_slide(i, gone)


func _is_there() -> bool:
	if early == 0.0:
		return WalkingHouse.mount() == starts_on
	var player := GameManager.get_player()
	if player == null or player.is_dead:
		return false
	var over := player.body_rect().end.y < starts_on.deck_height()
	if way != Way.ANY and over != (way == Way.OVER):
		return false
	var off := player.global_position.x - starts_on.at.x
	return off > starts_on.build.deck.x - early and off < starts_on.build.deck.y


func _slide(i: int, gone: float) -> void:
	var thing := _things[i]
	var x := thing.position.x - gone
	if x <= ends:
		if _over < 0.0:
			_put(i, Vector2(x + period, _places[i].y))
		else:
			_put_away(i)
		return
	thing.position.x = x
	if _over >= 0.0 and not runs_on and (thing.position.y != _places[i].y or thing.global_position.x > stops_on.at.x + stops_on.build.deck.x):
		thing.position.y = _places[i].y + gives_way * _over / GIVES_WAY
		if _over >= GIVES_WAY:
			_put_away(i)


func _disarm(harmless: bool) -> void:
	for thing in _things:
		if thing is Sweep:
			(thing as Sweep).harmless = harmless


func _go_round(gone: float) -> void:
	var from := to_local(DepthPlane.view_center(get_viewport())).x - period * 0.5
	for i in _things.size():
		var x := _things[i].position.x - gone
		if x > from and x < from + period:
			_things[i].position.x = x
		else:
			_put(i, Vector2(from + fposmod(x - from, period), _places[i].y))


func _put_away(i: int) -> void:
	_things[i].visible = false
	_put(i, Vector2(AWAY, _places[i].y))


func _put(i: int, place: Vector2) -> void:
	_things[i].position = place
	_things[i].reset_physics_interpolation()
