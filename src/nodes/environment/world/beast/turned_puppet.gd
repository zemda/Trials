class_name TurnedPuppet
extends TakePuppet
## Plays its part in a set that has been turned over: the floor it walks on is the ceiling now. It goes with a board that has moved since.

## how fast it is on a board that is not where it was (1/s), and px of a step it can still take
const CLIMBS := 18.0
const MOST_STEP := 60.0
## share of the way in which the hand comes out of the floor, the body follows
const HAND_FIRST := 0.25
## px they begin under the floor
const UNDER := 40.0
const BEHIND_THE_FLOOR := -1
const FLOOR_FROM := 40.0
const FLOOR_TO := 600.0
## px from the middle of the hand to its outer fingers
const FINGERS := 26.0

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
## y of the take in which the floor lies that it comes out of
var _floor := 0.0
var _is_leaving := false
var _below := PhysicsRayQueryParameters2D.new()

@onready var _turned: TurnedFigure = $Figure
@onready var _flap: HideFlap = $Flap


func _ready() -> void:
	super()
	_turned.mirror = house.mirror
	_below.collision_mask = _soles.collision_mask
	_below.exclude = [get_rid()]
	figure.visibility_changed.connect(_flap.shut)


## null in the air and on what does not move
func walks_on() -> CanvasBoard:
	return _on if not is_held else null


func show_sample(is_first := false) -> void:
	is_held = false
	_is_leaving = false
	if is_first:
		_shift = 0.0
		_slips = 0.0
		_on = null
		_misses = false
		_walks = false
		_to = 0
	figure.wear(costume(), looks() < 0)
	var at := sample()
	_follow_the_board(at)
	var place := part.player.place_at(at) + Vector2(0.0, _shift)
	global_position = house.mirror * place
	_turned.rest_on(_floor_under(Vector2(_turned.cross.x, place.y), -INF), place)
	_turned.show_down_to(_skin_under(Vector2(_turned.cross.x, place.y)))
	figure.act(part.player, at, place, is_first)


func hang(_high: Vector2) -> void:
	_is_leaving = false
	figure.hang(begins_at())
	_open_floor(begins_at())


func let_down(high: Vector2) -> void:
	is_held = true
	_on = null
	global_position = house.mirror * begins_at()
	_come_out(begins_at() + figure.hangs_from, 1.0 - high.y / UP.y)


func leave(from: Vector2, way: float) -> void:
	is_held = true
	if not _is_leaving:
		_is_leaving = true
		_open_floor(from - figure.hangs_from)
	_come_out(from, 1.0 - way)


func shown_at() -> Vector2:
	return global_position if figure.visible or part == null else house.mirror * begins_at()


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


func _open_floor(place: Vector2) -> void:
	_turned.rest = -INF
	_turned.show_down_to(INF)
	_floor = _floor_under(place, place.y + figure.hangs_from.y)
	_turned.z_index = BEHIND_THE_FLOOR
	_flap.lie_at(house.mirror * Vector2(place.x + figure.hangs_from.x, _floor))


## y of the take
func _floor_under(place: Vector2, or_else: float) -> float:
	var hit := _hit_under(house.mirror * place)
	return (house.mirror * (hit.position as Vector2)).y if hit else or_else


## y on the screen of a lit skin the fingers stand on
func _skin_under(place: Vector2) -> float:
	for side in 3:
		var hit := _hit_under(house.mirror * place + Vector2((side - 1) * FINGERS, 0.0))
		if hit and hit.collider is LitSkin and hit.position.y > (house.mirror * _turned.cross).y:
			return hit.position.y + LitSkin.THICK / 2.0
	return INF


func _hit_under(from: Vector2) -> Dictionary:
	_below.from = from + Vector2(0.0, FLOOR_FROM)
	_below.to = _below.from + Vector2(0.0, FLOOR_TO)
	return get_world_2d().direct_space_state.intersect_ray(_below)


## out goes from 0 to 1
func _come_out(hand: Vector2, out: float) -> void:
	var body := smoothstep(HAND_FIRST, 1.0, out)
	var under := _floor - UNDER
	var lies := Vector2(hand.x, maxf(hand.y, _floor + TurnedFigure.REACH))
	_turned.behind = (under - hand.y + figure.hangs_from.y) * (1.0 - body) + hand.y - lies.y
	figure.pull(lies + Vector2(0.0, minf(under - lies.y, 0.0) * (1.0 - smoothstep(0.0, HAND_FIRST, out))))
	_flap.open(smoothstep(0.0, 0.1, out) * (1.0 - smoothstep(0.75, 0.95, out)))
	if out >= 1.0:
		_turned.z_index = 0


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
