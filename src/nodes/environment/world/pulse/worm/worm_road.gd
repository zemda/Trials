class_name WormRoad
extends Node2D
## worms crawl over a laid line one behind the other, firm as stone, and their heads kill

## a half that was cut off grows a head here
signal turns(at: Vector2)

const GROUP := &"worm_roads"
const TILE := 16.0
## a shorter piece crumbles, in plates
const LEAST := 5.0
## how far its head is through a ring before the ring can bite, in px
const THROUGH := 8.0
## px his feet follow a road that goes down under his run
const CLINGS := 8.0

@export var worm_scene: PackedScene
## the ground it crawls on, in tiles from here. Both ends lie in rock, no leg he rides is steeper than 40 degrees
@export var way := PackedVector2Array([Vector2.ZERO, Vector2(60.0, 0.0)])
## begins on the way: where a half goes that was cut off in front of it
@export var trail := PackedVector2Array()
## tiles a second
@export_range(1.0, 30.0, 0.5) var speed := 8.0
@export_range(5, 60) var plates := 24
## tiles between a tail and the next head
@export_range(3.0, 60.0, 0.5) var gap := 16.0
## what a ring cuts off crawls back, otherwise it crumbles where it is and the next head keeps its time
@export var turns_back := true
## tiles the first head has come when he enters, below 0 it is still to come
@export var ahead := 0.0
## until his feet are down on the road none comes
@export var waits := false
## heads and rings glimmer through a dark room
@export var in_dark := false
## he has to be in here or they stand still, in tiles from here
@export var room := Rect2(0.0, -20.0, 60.0, 30.0)

var _forward: WormLine
var _backward: WormLine
var _over_trail: WormLine
var _branch := -INF
## px until the next head comes out
var _due := 0.0
var _worms: Array[Worm] = []
var _rides := false
var _is_met := false

@onready var _player: Player = GameManager.get_player()
@onready var _snap := _player.floor_snap_length
@onready var _reach := Rect2(global_position + room.position * TILE, room.size * TILE)


func _enter_tree() -> void:
	add_to_group(GROUP)
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	# before the rings and before him
	process_physics_priority = -3
	var ground := LevelManager.of(self).get_node(^"Map/base") as TileMapLayer
	var onto_ground := ground.global_transform.affine_inverse() * global_transform
	_forward = WormLine.new(_to_px(way), ground, onto_ground)
	var home := _to_px(way)
	home.reverse()
	_backward = WormLine.new(home, ground, onto_ground)
	if trail.size() > 1:
		_branch = _forward.nearest(trail[0] * TILE)
		var out := PackedVector2Array()
		for corner in home:
			if _forward.nearest(corner) > _branch + 1.0:
				out.append(corner)
		_over_trail = WormLine.new(out + _to_px(trail), ground, onto_ground)
		$Trail.points = _to_px(trail)
	# drawn from left to right, or what hangs from it would stand up
	$Line.points = _forward.corners if way[0].x < way[-1].x else _backward.corners
	_fill()


func _physics_process(delta: float) -> void:
	_take(is_awake() and _player.is_on_floor() and _player.get_platform_velocity() != Vector2.ZERO)
	if not is_awake() or not _is_expected():
		return
	var clear := _clear_until()
	for worm in _worms:
		if worm.is_gone():
			continue
		worm.room_ahead = clear - worm.front if not worm.turned and worm.front < clear else INF
		worm.step(delta)
		if worm.is_gone() and worm.front < 0.0:
			_due = Worm.SHINES
	if clear == INF:
		_due -= speed * TILE * delta
		if _due <= Worm.SHINES:
			_send()


# his death comes out of the physics, no shape may change there
func reset() -> void:
	_is_met = false
	_fill.call_deferred()


func _fill() -> void:
	for worm in _worms:
		worm.leave()
	_due = -ahead * TILE
	while _due <= Worm.SHINES:
		_send()


func _exit_tree() -> void:
	_take(false)


func _is_expected() -> bool:
	if waits and not _is_met:
		var feet := Vector2(_player.global_position.x, _player.body_rect().end.y)
		_is_met = _player.is_on_floor() and feet.y > place_at(distance_of(feet)).y - TILE
	return _is_met or not waits


func is_awake() -> bool:
	return _reach.has_point(_player.global_position)


## the distance of a place along the way
func distance_of(place: Vector2) -> float:
	return _forward.nearest(to_local(place))


func place_at(distance: float) -> Vector2:
	return to_global(_forward.point_at(distance))


## some worm lies between these two distances
func is_held(from: float, to: float) -> bool:
	for worm in _worms:
		if _lies_in(worm, _seen_by(worm, from, to)):
			return true
	return false


## what lies between the two is gone, the half behind them turns round
func cut(from: float, to: float) -> bool:
	for worm in _worms:
		var ring := _seen_by(worm, from, to)
		if not _lies_in(worm, ring) or worm.front < ring.y + THROUGH:
			continue
		var tail := worm.back()
		_shorten(worm, worm.front - ring.y)
		if tail < ring.x:
			_turn_round(tail, ring.x - tail, worm.turned)
		return true
	return false


## the same place in distances along its own line
func _seen_by(worm: Worm, from: float, to: float) -> Vector2:
	return Vector2(_forward.total - to, _forward.total - from) if worm.turned else Vector2(from, to)


func _lies_in(worm: Worm, ring: Vector2) -> bool:
	return not worm.is_gone() and ring.y <= _shared_by(worm) and worm.front > ring.x and worm.back() < ring.y


## how much of its line lies on the way
func _shared_by(worm: Worm) -> float:
	return _forward.total - _branch if worm.turned and worm.is_on(_over_trail) else _forward.total


func _take(rides: bool) -> void:
	if rides:
		_player.camera.ride(_player.get_platform_velocity())
		_player.floor_snap_length = CLINGS
	elif _rides:
		_player.floor_snap_length = _snap
	_rides = rides


## how far the way is free of halves that come back
func _clear_until() -> float:
	var clear := INF
	for worm in _worms:
		var shared := _shared_by(worm)
		if worm.turned and not worm.is_gone() and worm.back() < shared:
			clear = minf(clear, _forward.total - minf(worm.front, shared))
	return clear


func _shorten(worm: Worm, left: float) -> void:
	worm.is_cut = true
	worm.length = floorf(left / TILE) * TILE
	if worm.length < LEAST * TILE:
		worm.length = maxf(worm.length, TILE)
		worm.fsm.change_state_to(worm.fsm.states.CRUMBLE)


func _turn_round(tail: float, left: float, turned: bool) -> void:
	var half := _idle()
	half.grown = 0.0
	half.is_cut = turns_back
	if not turns_back:
		half.turned = false
		half.lay(_forward, tail + left, floorf(left / TILE) * TILE, 0.0)
		half.fsm.change_state_to(half.fsm.states.CRUMBLE)
		return
	half.turned = not turned
	var way_out := _forward if turned else _over_trail if _over_trail != null and tail >= _branch else _backward
	half.lay(way_out, _forward.total - tail, floorf(left / TILE) * TILE, speed * TILE)
	half.fsm.change_state_to(half.fsm.states.TURN if left >= LEAST * TILE else half.fsm.states.CRUMBLE)
	if left >= LEAST * TILE:
		turns.emit(to_global(way_out.point_at(_forward.total - tail)))


func _send() -> void:
	var worm := _idle()
	worm.turned = false
	worm.is_cut = false
	worm.grown = 1.0
	worm.lay(_forward, -_due, plates * TILE, speed * TILE)
	worm.fsm.change_state_to_default()
	_due += (plates + gap) * TILE


func _idle() -> Worm:
	for worm in _worms:
		if worm.is_gone():
			return worm
	var worm: Worm = worm_scene.instantiate()
	add_child(worm)
	worm.glimmers(in_dark)
	_worms.append(worm)
	return worm


func _to_px(tiles: PackedVector2Array) -> PackedVector2Array:
	return Transform2D.IDENTITY.scaled(Vector2.ONE * TILE) * tiles
