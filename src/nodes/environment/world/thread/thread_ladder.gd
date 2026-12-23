class_name ThreadLadder
extends Climbable
## A steep thread in his hands.

const LINK := 6.0
## px his hands go on over the top until his feet are over the edge, then in over it
const UP := 25.0
const IN := 13.0

@export var climb_speed := 96.0
@export var grab_radius := 14.0
## off the side
@export var jump_off := Vector2(110.0, -230.0)

var _holder: Player
var _held := 0.0
var _top := Vector2.ZERO
var _down := Vector2.ZERO
var _length := 0.0


func hang(line: ThreadLine) -> void:
	take_down()
	if not line.is_steep():
		return
	_top = line.left if line.left.y < line.right.y else line.right
	var foot := line.right if line.left.y < line.right.y else line.left
	_length = line.length()
	_down = (foot - _top) / _length
	add_to_group(GROUP)


func take_down() -> void:
	let_go()
	if is_in_group(GROUP):
		remove_from_group(GROUP)


func is_in_reach(player: Player) -> bool:
	return distance_to(hands_of(player)) < grab_radius


func distance_to(hands: Vector2) -> float:
	return hands.distance_to(_at(_nearest(hands)))


func is_held() -> bool:
	return is_instance_valid(_holder)


func is_tight() -> bool:
	return true


func grab(player: Player) -> void:
	_holder = player
	_held = _nearest(hands_of(player))


func swing(_input_axis: float, climb_axis: float, delta: float) -> Vector2:
	var hands := hands_of(_holder)
	# the last bit over the edge goes by itself
	var way := -1.0 if _held < 0.0 and climb_axis <= 0.0 else climb_axis
	var lowest := _length - GRIP_HEIGHT
	_held = clampf(_held + way * climb_speed * delta, -UP - IN, lowest)
	if _held <= -UP - IN:
		let_go()
		return Vector2(-signf(_down.x) * climb_speed, 0.0)
	if climb_axis > 0.0 and _held >= lowest:
		let_go()
		return Vector2.ZERO
	return (_at(_held) - hands).limit_length(climb_speed * 2.5 * delta) / delta


func jump_impulse(_swing_velocity: Vector2) -> Vector2:
	return Vector2(Input.get_axis(&"move_left", &"move_right") * jump_off.x, jump_off.y)


func let_go() -> void:
	_holder = null


func held_length() -> float:
	return maxf(_held, 0.0)


func held_link() -> int:
	return floori(held_length() / LINK)


func point_at(link: int) -> Vector2:
	return _at(minf(link * LINK, _length))


## over the top he still leans the way it leads
func corner_above() -> Vector2:
	return hands_of(_holder) - _down * UP if _held < 0.0 else Vector2.INF


func bend_points() -> PackedVector2Array:
	return PackedVector2Array([_top])


func _nearest(hands: Vector2) -> float:
	return clampf((hands - _top).dot(_down), 0.0, _length)


func _at(way: float) -> Vector2:
	if way >= 0.0:
		return _top + _down * way
	return _top - Vector2(signf(_down.x) * maxf(-way - UP, 0.0), minf(-way, UP))
