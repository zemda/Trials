class_name RoomReplayPose
extends ReplayPose
## a room full of wreckage is one number, the time its clock had reached
## a recorded run shows only a line under its feet, where each piece was for it

var _clock: RoomClock
var _lines: Dictionary[WreckPiece, Line2D] = {}


func _init(clock: RoomClock) -> void:
	_clock = clock


func stride() -> int:
	return 1


func write(row: PackedInt32Array, at: int, _names: NameTable) -> void:
	row[at] = _clock.ticks


func build_copy(root: Node2D) -> void:
	for piece in _clock.pieces:
		if (piece as Node) is not PhysicsBody2D:
			continue
		var half := Vector2(piece.size) * WreckPiece.TILE / 2.0
		var line := Line2D.new()
		line.width = 1.0
		line.points = [-half, Vector2(half.x, -half.y)]
		root.add_child(line)
		_lines[piece] = line


func apply(rows: PackedInt32Array, at: int, _names: NameTable) -> void:
	var ticks := rows[at]
	for piece in _lines:
		var line := _lines[piece]
		line.visible = ticks != _clock.ticks and piece.counts_at(ticks)
		line.global_position = piece.place_at(ticks)
		line.rotation = piece.angle_at(ticks)
