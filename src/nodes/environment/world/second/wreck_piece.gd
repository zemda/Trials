class_name WreckPiece
extends Node2D
## flies along a straight line on its room's time

## BURST leaves nothing but splinters
enum Ending { REST, RETURN, REPEAT, BURST }

const TILE := RoomClock.TILE
## a longer step than this is a jump back to the start, not a flight
const JUMP := 24.0
## feet this near to its top stand on it
const STEP := 12.0

## in tiles
@export var size := Vector2i(4, 1)
## from where it hangs to where its line ends, in tiles
@export var travel := Vector2(0.0, 10.0)
## tiles per second of air
@export_range(0.0, 30.0) var speed := 4.0
## seconds of air before it starts, negative when it is already on its way
@export var delay := 0.0
## what it does at the end of its line
@export var ending := Ending.REST
## bodies get through it from below and from the side
@export var passable := false

var clock: RoomClock

var _home: Vector2
var _route: Vector2
var _length := 0.0
var _whole := true


func _ready() -> void:
	_home = position
	_route = travel * TILE
	_length = _route.length()
	# shapes, art and marks below size themselves, some of them wait for its end
	propagate_call(&"fit", [Vector2(size) * TILE])
	propagate_call(&"ends", [last_tick()])
	clock = _find_clock()
	if clock == null:
		push_error("%s stands outside every room clock" % name)
		return
	clock.join(self)


func _find_clock() -> RoomClock:
	return RoomClock.around(self)


func follow(ticks: int) -> void:
	var before := position
	position = position_at(ticks)
	rotation = angle_at(ticks)
	# or the player would still collide with where it was
	force_update_transform()
	if position.distance_squared_to(before) > JUMP * JUMP:
		reset_physics_interpolation()
	if ending == Ending.BURST and counts_at(ticks) != _whole:
		_whole = not _whole
		# takes it out of the physics too
		process_mode = PROCESS_MODE_INHERIT if _whole else PROCESS_MODE_DISABLED
		propagate_call(&"stand", [_whole])


func position_at(ticks: int) -> Vector2:
	if _length == 0.0:
		return _home
	return _home + _route * (_distance_at(RoomClock.seconds(ticks) - delay) / _length)


## the same in the level
func place_at(ticks: int) -> Vector2:
	return global_position - position + position_at(ticks)


func angle_at(_ticks: int) -> float:
	return rotation


## the tick after which nothing changes any more
func last_tick() -> int:
	if ending == Ending.RETURN or ending == Ending.REPEAT:
		return RoomClock.FOREVER
	return ceili((delay + _length / (speed * TILE)) * Engine.physics_ticks_per_second)


func is_out(ticks: int) -> bool:
	return RoomClock.seconds(ticks) > delay


## whether it can be touched then
func counts_at(ticks: int) -> bool:
	return ending != Ending.BURST or ticks < last_tick()


## whether somebody with this body stands on it
func carries(body: Rect2) -> bool:
	var box := _box_at(clock.ticks)
	return body.end.x > box.position.x and body.position.x < box.end.x and absf(body.end.y - box.position.y) < STEP


## whether it would leave that body alone then
func is_clear_of(body: Rect2, then: int) -> bool:
	return passable or not counts_at(then) or not _box_at(then).intersects(body)


func _box_at(ticks: int) -> Rect2:
	var extent := Vector2(size) * TILE
	return Rect2(place_at(ticks) - extent / 2.0, extent)


func _distance_at(time: float) -> float:
	var flown := speed * TILE * time
	match ending:
		Ending.RETURN:
			return pingpong(maxf(flown, 0.0), _length)
		Ending.REPEAT:
			return fposmod(flown, _length)
		_:
			return clampf(flown, 0.0, _length)
