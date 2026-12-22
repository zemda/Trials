class_name RecordedTrack
extends RefCounted

enum { X, Y, TURN, LOOK, POSE }

const SHOWN := 1
const FLIPPED := 2
## steps to a pixel and to a radian
const GRAIN := 8.0
const TURN_GRAIN := 4096.0 / TAU
## further than this from one sample to the next it was put there (px)
const JUMP := 160.0

var path := ""
## sample of the part its first row belongs to
var first := 0
var columns := POSE
var grain := GRAIN
var rows := PackedInt32Array()


func size() -> int:
	return rows.size() / columns


func place_at(row: int) -> Vector2:
	var at := row * columns
	return Vector2(rows[at + X], rows[at + Y]) / grain


func turn_at(row: int) -> float:
	return rows[row * columns + TURN] / TURN_GRAIN


func is_shown_at(row: int) -> bool:
	return rows[row * columns + LOOK] & SHOWN != 0


func is_flipped_at(row: int) -> bool:
	return rows[row * columns + LOOK] & FLIPPED != 0


func step_from(row: int) -> Vector2:
	if row + 1 >= size() or not is_shown_at(row + 1):
		return Vector2.ZERO
	var step := place_at(row + 1) - place_at(row)
	return step if step.length_squared() <= JUMP * JUMP else Vector2.ZERO


func place_between(at: float) -> Vector2:
	return place_at(int(at)) + step_from(int(at)) * (at - int(at))


func turn_between(at: float) -> float:
	var row := int(at)
	if row + 1 >= size() or not is_shown_at(row + 1):
		return turn_at(row)
	return lerp_angle(turn_at(row), turn_at(row + 1), at - row)
