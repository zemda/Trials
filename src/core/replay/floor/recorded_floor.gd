class_name RecordedFloor
extends RecordedTrack
## a floor he used that may be gone or elsewhere now, from its left end to its right one

enum { RUN_X = POSE, RUN_Y }

const ACROSS := RUN_Y + 1
## he is on it in this row
const CARRIES := 4
## it hangs on its ends and gives under him
const HANGS := 8
## it was gone right after him
const ENDS := 16
## rows it is shown for before he comes and after he left
const AROUND := 15
## its ends are kept to a pixel, how high it is to half of one
const COARSE := 4
const SIDE := 8


func _init() -> void:
	columns = ACROSS


func add(left: Vector2, right: Vector2, look: int) -> void:
	var at := rows.size()
	rows.resize(at + columns)
	rows[at + X] = coarse(left.x * grain, SIDE)
	rows[at + Y] = coarse(left.y * grain)
	rows[at + LOOK] = SHOWN | look
	rows[at + RUN_X] = coarse(right.x * grain, SIDE) - coarse(left.x * grain, SIDE)
	rows[at + RUN_Y] = coarse(right.y * grain) - coarse(left.y * grain)


## what came after he left it for good is not kept
func close(rows_since: int, is_gone: bool) -> void:
	rows.resize(rows.size() - rows_since * columns)
	if is_gone:
		for i in range(LOOK, rows.size(), columns):
			rows[i] |= ENDS


func is_still() -> bool:
	for column: int in [X, Y, RUN_X, RUN_Y, LOOK]:
		if column == LOOK and not hangs():
			continue
		for i in range(column + columns, rows.size(), columns):
			if rows[i] != rows[column]:
				return false
	return true


func hangs() -> bool:
	return rows[LOOK] & HANGS != 0


func ends_with_him() -> bool:
	return rows[LOOK] & ENDS != 0


func carries(row: int) -> bool:
	return rows[row * columns + LOOK] & CARRIES != 0


func row_at(row: int) -> PackedInt32Array:
	return rows.slice(row * columns, (row + 1) * columns)


static func coarse(steps: float, to := COARSE) -> int:
	return roundi(steps / to) * to


## before and after its rows it goes on as it went
func left_between(at: float) -> Vector2:
	var last := size() - 1
	if at < 0.0:
		return place_at(0) + step_from(0) * at
	if at > last:
		return place_at(last) + (step_from(last - 1) * (at - last) if last > 0 else Vector2.ZERO)
	return place_between(at)


func run_between(at: float) -> Vector2:
	var row := clampi(int(at), 0, size() - 1)
	var run := _run_at(row)
	return run if row + 1 >= size() else run.lerp(_run_at(row + 1), clampf(at - row, 0.0, 1.0))


func _run_at(row: int) -> Vector2:
	var at := row * columns
	return Vector2(rows[at + RUN_X], rows[at + RUN_Y]) / grain
