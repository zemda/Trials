class_name GorgonReplayPose
extends ReplayPose
## of her a ghost shows six thin lines, where her snakes were for it, thicker where one is stone. One number for each.

const HALF := 2048
const STIFF := 127
const THIN := 1.0
const STONE := 4.0

var _gorgon: Gorgon
var _snakes: Array[GorgonSnake] = []
var _lines: Array[Line2D] = []
var _curves: Array[SnakeCurve] = []


func _init(gorgon: Gorgon) -> void:
	_gorgon = gorgon
	_snakes = gorgon.snakes()


func stride() -> int:
	return _snakes.size()


func write(row: PackedInt32Array, at: int, _names: NameTable) -> void:
	for i in _snakes.size():
		var snake := _snakes[i]
		var head := Vector2i(snake.head().round()).clampi(-HALF, HALF - 1) + Vector2i(HALF, HALF)
		row[at + i] = head.x << 19 | head.y << 7 | (STIFF if snake.is_stone else roundi(snake.tension() * (STIFF - 1)))


func build_copy(root: Node2D) -> void:
	for snake in _snakes:
		var line := Line2D.new()
		line.position = _gorgon.to_local(snake.global_position)
		root.add_child(line)
		_lines.append(line)
		_curves.append(snake.new_curve())


func apply(rows: PackedInt32Array, at: int, _names: NameTable) -> void:
	for i in _snakes.size():
		var number := rows[at + i]
		var stiff := number & 127
		var head := Vector2((number >> 19 & 4095) - HALF, (number >> 7 & 4095) - HALF)
		_curves[i].hang(head, minf(stiff / float(STIFF - 1), 1.0))
		_lines[i].points = _curves[i].points
		_lines[i].width = STONE if stiff == STIFF else THIN
