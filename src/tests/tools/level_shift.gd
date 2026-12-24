class_name LevelShift
extends RefCounted
## A part of a level that goes some cells further, all of it right of a column, below a row or inside a rectangle.

const TILE := LevelCells.TILE
const FAR := 1 << 20

var region := Rect2i(-FAR, -FAR, 2 * FAR, 2 * FAR)
var by := Vector2i.ZERO
var fills := false
var error := ""


## right_of=x left_of=x below=y above=y rect=x,y,w,h, together they narrow the part, and by=x,y fill=yes
static func parse(text: String) -> LevelShift:
	var shift := LevelShift.new()
	for word in text.split(" ", false):
		var key := word.get_slice("=", 0)
		var numbers := word.get_slice("=", 1).split(",")
		var wanted: int = {"rect": 4, "by": 2}.get(key, 1)
		if key == "fill":
			shift.fills = word == "fill=yes"
		elif numbers.size() != wanted or not Array(numbers).all(func(number: String) -> bool: return number.is_valid_int()):
			shift.error = "'%s' takes %d whole cells" % [key, wanted]
		elif not shift._read(key, Array(numbers).map(func(number: String) -> int: return number.to_int())):
			shift.error = "unknown word '%s' (right_of, left_of, below, above, rect, by, fill)" % word
	if shift.error == "" and shift.by == Vector2i.ZERO:
		shift.error = "no by=x,y"
	if shift.error == "" and shift.fills and not shift._gap().has_area():
		shift.error = "fill=yes needs one straight cut that opens: right_of with by=x,0, below with by=0,y and so on"
	return shift


func pixels() -> Rect2:
	return Rect2(region.position * TILE, region.size * TILE)


func step() -> Vector2:
	return Vector2(by * TILE)


func cell(at: Vector2i) -> Vector2i:
	return at + by if region.has_point(at) else at


func point(at: Vector2) -> Vector2:
	return at + step() if pixels().has_point(at) else at


func height(y: float) -> float:
	var box := pixels()
	var across := region.position.x == -FAR and region.end.x == FAR
	return y + by.y * TILE if across and y >= box.position.y and y < box.end.y else y


## what lies across the cut grows with it
func rect(area: Rect2) -> Rect2:
	var inside := area.intersection(pixels())
	if not inside.has_area():
		return area
	var moved := Rect2(inside.position + step(), inside.size)
	if inside == area:
		return moved
	var stays := area
	for axis in 2:
		if inside.position[1 - axis] != area.position[1 - axis] or inside.end[1 - axis] != area.end[1 - axis]:
			continue
		if inside.end[axis] == area.end[axis]:
			stays.size[axis] = inside.position[axis] - area.position[axis]
		elif inside.position[axis] == area.position[axis]:
			stays.position[axis] = inside.end[axis]
			stays.size[axis] = area.end[axis] - inside.end[axis]
	return moved.merge(stays)


func splits(area: Rect2) -> bool:
	var inside := area.intersection(pixels())
	return inside.has_area() and not inside.is_equal_approx(area)


## where a point stood before, the opened gap counts as the line of the cut
func back(at: Vector2) -> Vector2:
	var box := pixels()
	if Rect2(box.position + step(), box.size).has_point(at):
		return at - step()
	if not box.has_point(at):
		return at
	for axis in 2:
		if by[axis] != 0:
			at[axis] = box.position[axis] if by[axis] > 0 else box.end[axis]
	return at


## cells of the opened gap between rock and rock, `solid` is the ground after the move
func filled(solid: Dictionary) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if not fills:
		return cells
	var gap := _gap()
	var axis := 0 if by.x != 0 else 1
	for at: Vector2i in solid:
		if at[axis] != gap.position[axis] - 1:
			continue
		var beyond := at
		beyond[axis] = gap.end[axis]
		if solid.has(beyond):
			for i in gap.size[axis]:
				var between := at
				between[axis] += 1 + i
				cells.append(between)
	return cells


func _gap() -> Rect2i:
	var gap := region
	for axis in 2:
		var other := 1 - axis
		if by[other] != 0 or region.position[other] != -FAR or region.end[other] != FAR:
			continue
		if by[axis] > 0 and region.end[axis] == FAR:
			gap.size[axis] = by[axis]
			return gap
		if by[axis] < 0 and region.position[axis] == -FAR:
			gap.position[axis] = region.end[axis] + by[axis]
			gap.size[axis] = -by[axis]
			return gap
	return Rect2i()


func _read(key: String, numbers: Array) -> bool:
	var part := Rect2i(-FAR, -FAR, 2 * FAR, 2 * FAR)
	match key:
		"by":
			by = Vector2i(numbers[0], numbers[1])
			return true
		"right_of":
			part.position.x = numbers[0]
			part.size.x = FAR - part.position.x
		"left_of":
			part.size.x = numbers[0] + FAR
		"below":
			part.position.y = numbers[0]
			part.size.y = FAR - part.position.y
		"above":
			part.size.y = numbers[0] + FAR
		"rect":
			part = Rect2i(numbers[0], numbers[1], numbers[2], numbers[3])
		_:
			return false
	region = region.intersection(part)
	return true
