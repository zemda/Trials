class_name FoldWay
extends GambleWay
## through the flesh from one pair of lips to another, a nerve runs beside it

## the lips are in a ceiling, he comes out under it
const UNDER := Vector2(0.0, 22.0)

## corners between the two pairs of lips, px from the first
var bends := PackedVector2Array()

var _line := PackedVector2Array()
var _length := 0.0

@onready var lips: FoldLips = $Lips
@onready var _nerve: NerveVein = $Nerve


func lead(from: Vector2, to: Vector2, rise: float) -> void:
	super(from, to, rise)
	lips.global_position = to
	_line = [from]
	for bend in bends:
		_line.append(from + bend)
	_line.append(to + UNDER)
	for i in _line.size() - 1:
		_length += _line[i].distance_to(_line[i + 1])
	var corners := PackedVector2Array(_line)
	corners[-1] = to
	_nerve.lay(_nerve.global_transform.affine_inverse() * corners)


func set_out_from(from: Vector2) -> void:
	super(from)
	_line[0] = from


func shine(seconds: float) -> void:
	_nerve.shine(seconds)


func at(part: float) -> Vector2:
	var left := part * _length
	for i in _line.size() - 1:
		var step := _line[i].distance_to(_line[i + 1])
		if left < step:
			return _line[i].move_toward(_line[i + 1], left)
		left -= step
	return _line[-1]
