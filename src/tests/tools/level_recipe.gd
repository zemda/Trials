class_name LevelRecipe
extends RefCounted
## What makes a finished level longer. One `key: value` per line, lines starting with ';' are ignored. Always done in this order:
##   shift: right_of=120 by=40,0 fill=yes   see LevelShift, several shifts one after the other, each in the cells the one before left
##   piece: pieces/01_name.txt              a text map in the language of LevelBuilder, `origin:` in cells after all shifts,
##                                          '.' cuts old rock away, a blank leaves the cell as it is. The path starts at the recipe
##   remove: Checkpoint5                    a flag that goes
##   exit: 900,40                           the cell the exit moves to
##   camera.left/.right/.top/.bottom: 0     px
##   respawn_height: 0                      px

const LIMITS := {"camera.left": "camera_limit_left", "camera.right": "camera_limit_right", "camera.top": "camera_limit_top",
		"camera.bottom": "camera_limit_bottom", "respawn_height": "respawn_height"}

var shifts: Array[LevelShift] = []
var pieces: PackedStringArray = []
var removed: PackedStringArray = []
var exit: Array[Vector2i] = []
var limits := {}
var errors: PackedStringArray = []


static func read(path: String) -> LevelRecipe:
	var recipe := LevelRecipe.new()
	if not FileAccess.file_exists(path):
		recipe.errors.append("no recipe at '%s'" % path)
		return recipe
	var lines := FileAccess.get_file_as_string(path).split("\n")
	for i in lines.size():
		var line := lines[i].strip_edges()
		if line == "" or line.begins_with(";"):
			continue
		var problem := recipe._take(line.get_slice(":", 0).strip_edges(), line.substr(line.find(":") + 1).strip_edges(), path.get_base_dir())
		if problem != "":
			recipe.errors.append("%s line %d: %s" % [path.get_file(), i + 1, problem])
	return recipe


func cell(at: Vector2i) -> Vector2i:
	return shifts.reduce(func(moved: Vector2i, shift: LevelShift) -> Vector2i: return shift.cell(moved), at)


func point(at: Vector2) -> Vector2:
	return shifts.reduce(func(moved: Vector2, shift: LevelShift) -> Vector2: return shift.point(moved), at)


func height(y: float) -> float:
	return shifts.reduce(func(moved: float, shift: LevelShift) -> float: return shift.height(moved), y)


func rect(area: Rect2) -> Rect2:
	return shifts.reduce(func(moved: Rect2, shift: LevelShift) -> Rect2: return shift.rect(moved), area)


## the way back to the cells the level had before the recipe
func back(at: Vector2) -> Vector2:
	for i in range(shifts.size() - 1, -1, -1):
		at = shifts[i].back(at)
	return at


func splits(area: Rect2) -> bool:
	for shift in shifts:
		if shift.splits(area):
			return true
		area = shift.rect(area)
	return false


## a rectangle, a list of them or a height that stands in world coordinates
func world_value(value: Variant) -> Variant:
	if value is Rect2:
		return rect(value)
	if value is Array[Rect2]:
		var moved: Array[Rect2] = []
		moved.assign((value as Array[Rect2]).map(rect))
		return moved
	return height(value) if value is float else value


func _take(key: String, value: String, folder: String) -> String:
	if key == "shift":
		shifts.append(LevelShift.parse(value))
		return shifts[-1].error
	if key == "piece":
		pieces.append(value if value.is_absolute_path() else folder.path_join(value))
		return "" if FileAccess.file_exists(pieces[-1]) else "no piece at '%s'" % pieces[-1]
	if key == "remove":
		removed.append(value)
		return ""
	if key == "exit":
		var numbers := value.split(",")
		if numbers.size() != 2 or not numbers[0].strip_edges().is_valid_int() or not numbers[1].strip_edges().is_valid_int():
			return "exit takes a cell as x,y"
		exit = [Vector2i(numbers[0].to_int(), numbers[1].to_int())]
		return ""
	if LIMITS.has(key):
		limits[LIMITS[key]] = value.to_float()
		return "" if value.is_valid_float() else "'%s' takes a number" % key
	return "unknown key '%s'" % key
