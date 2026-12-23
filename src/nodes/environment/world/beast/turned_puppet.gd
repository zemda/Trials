class_name TurnedPuppet
extends TakePuppet
## Plays its part in a set that has been turned over: the floor it walks on is the ceiling now. It goes with a board that has moved since.

## how fast it is on a board that is not where it was (1/s), and px of a step it can still take
const CLIMBS := 18.0
const MOST_STEP := 60.0

@export var house: TurnedSet

var _on: CanvasBoard
## px off its part, the way up of the take
var _shift := 0.0
var _slips := 0.0
var _misses := false
var _walks := false
## samples in which it last stood and will stand
var _from := 0
var _to := 0


func _ready() -> void:
	super()
	(figure as TurnedFigure).mirror = house.mirror


## null in the air and on what does not move
func walks_on() -> CanvasBoard:
	return _on if not is_held else null


func show_sample(is_first := false) -> void:
	is_held = false
	if is_first:
		_shift = 0.0
		_slips = 0.0
		_on = null
		_misses = false
		_walks = false
		_to = 0
	var at := sample()
	_follow_the_board(at)
	var place := part.player.place_at(at) + Vector2(0.0, _shift)
	global_position = house.mirror * place
	figure.act(part.player, at, place, is_first)


func let_down(high: Vector2) -> void:
	is_held = true
	_on = null
	global_position = house.mirror * begins_at()
	figure.pull(begins_at() + figure.hangs_from + high)


func shown_at() -> Vector2:
	return global_position if figure.visible else house.mirror * begins_at()


func soles() -> Vector2:
	return global_position - Vector2(0.0, FEET)


## its head hangs down
func can_carry() -> void:
	pass


func catches(_player: Player, _delta: float) -> bool:
	return false


func has_lost_floor() -> bool:
	if not needs_floor or is_in_air(sample()):
		_floorless = 0
		return false
	if _on != null:
		return _misses
	_soles.transform.origin = global_position - Vector2(0.0, FEET + SOLES.y / 2.0 - 4.0)
	var is_there := not get_world_2d().direct_space_state.intersect_shape(_soles, 1).is_empty()
	_floorless = 0 if is_there else _floorless + 1
	return _floorless > FORGIVES


func _follow_the_board(at: int) -> void:
	var was_on := _on
	if is_in_air(at):
		_on = null
		if _to <= at:
			_to = _lands_at(at)
		_walks = false
		_misses = absf(_shift_at(_to) - _shift_at(_from)) > MOST_STEP
		_shift = lerpf(_shift_at(_from), _shift_at(_to), float(at - _from) / maxi(_to - _from, 1))
	else:
		_on = _board_at(at)
		var now := _shift_at(at)
		if _walks and _on != was_on:
			_slips = _shift - now
			_misses = absf(_slips) > MOST_STEP
		_from = at
		_to = at
		_walks = true
		_shift = now
	_slips *= exp(-CLIMBS / Engine.physics_ticks_per_second)
	_shift += _slips


func _lands_at(at: int) -> int:
	while at < part.samples - 1 and is_in_air(at):
		at += 1
	return at


func _board_at(at: int) -> CanvasBoard:
	var place := part.player.place_at(at)
	for board in house.boards:
		if board.bears(place):
			return board
	return null


func _shift_at(at: int) -> float:
	var board := _board_at(at) if not is_in_air(at) else null
	return board.shift_for(part.player.place_at(at)) if board != null else 0.0
