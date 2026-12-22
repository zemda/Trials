class_name LeapMark
extends ChalkMark
## Wants to see him leap, he has to come down on it.

## px a jump has to rise to count
@export var leap := 56.0
@export var times := 1
## one frame more than times, a stroke more with every leap
@export var strokes: Sprite2D

## leaps it has seen
var seen := 0:
	set(value):
		seen = value
		if strokes != null:
			strokes.frame = mini(seen, strokes.hframes - 1)

var _top := INF
var _was_on_floor := false


func is_content(player: Player) -> bool:
	var lands := player.is_on_floor() and not _was_on_floor
	_was_on_floor = player.is_on_floor()
	if not player.is_on_floor():
		_top = minf(_top, player.global_position.y)
		return false
	var is_here := holds(player)
	if lands and is_here and global_position.y - _top >= leap:
		seen += 1
	_top = global_position.y if is_here else INF
	return seen >= times


func forget() -> void:
	_top = INF
	seen = 0
