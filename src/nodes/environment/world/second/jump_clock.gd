class_name JumpClock
extends RoomClock
## the time of a room that takes one step for every jump off its floors, first the wait and then the step
## X takes the last one back, once

## fewer ticks back would pass unseen
const LEAST_BACK := 6

## seconds of air from the take-off to the step
@export var wait := 0.25
## seconds the step takes
@export var takes := 0.3
## only in this box around its middle do jumps count and X work, in tiles, zero for the whole room
@export var inner := Vector2i.ZERO

var _wait := 0
var _step := 0
## where the last jump was made and where it leads
var _from := 0
var _to := 0


func _ready() -> void:
	_wait = roundi(wait * Engine.physics_ticks_per_second)
	_step = _wait + roundi(takes * Engine.physics_ticks_per_second)
	_end = FOREVER
	super()
	_player.jumped.connect(_on_jumped)


func reset() -> void:
	_from = 0
	_to = 0
	super()


func after_jump(_air: int) -> int:
	return _to if ticks < _to else _to + _step


## how many steps are done then, with the share of the one that is under way
func steps_at(then: int) -> float:
	return floorf(then / float(_step)) + clampf(float(then % _step - _wait) / maxi(_step - _wait, 1), 0.0, 1.0)


## how many steps have begun by then
func begun_at(then: int) -> int:
	return floori((then + _step - _wait) / float(_step))


## how much of the wait between a take-off and its step is over, 0 when he waits for nothing
func waited_at(then: int) -> float:
	var since := then % _step
	return since / float(_wait) if since < _wait else 0.0


func holds(body: Rect2) -> bool:
	var extent := Vector2(inner if inner != Vector2i.ZERO else size) * TILE
	return Rect2(global_position - extent / 2.0, extent).encloses(body)


func owed() -> int:
	if _to == _from or not holds(_player.body_rect()):
		return 0
	# it takes no footing away from under him
	if _ridden() != null or not _is_free_at(_from, null):
		return 0
	return maxi(ticks - _from - _wait, LEAST_BACK)


func claim(most: int) -> int:
	var given := super(most)
	if given > 0:
		_to = _from
	return given


func free_ticks_back(most: int) -> int:
	return most


func _on_passed(by: int) -> void:
	if ticks > _to:
		# once it goes back it goes all the way
		var then := ticks - absi(by)
		ticks = then if then > _to + _wait else _to
	elif by > 0:
		ticks = mini(ticks + by, _to)


func _on_jumped() -> void:
	# off a wall he is slower
	if _player.velocity.y > _player.movement_data.jump_velocity * 0.9 or not holds(_player.body_rect()):
		return
	# down again before the last one came to its step, he only starts its wait over
	if ticks == _to or ticks > _from + _wait:
		_from = _to
		_to += _step
	# the take-off is its first tick
	ticks = _from + 1
