class_name LoomCloth
extends Node2D
## The cloth he is drawn into. The strip over him is woven as far as he has run along its floor.

signal strip_done(index: int)

const TILE := 16.0
const SEAM := 12.0
## rows one shuttle lays
const SHUTTLE := 8
## yarns the shuttles are ahead of him
const LEAD := 8.0
## px of half of him
const HALF := 7.0
## yarns from its side in which he has to begin a picture
const BEGINS := 192.0
## what is left of the dye of a picture nobody has woven
const BLACK := 0.1

## in tiles, the picture is spread over it
@export var size := Vector2i(40, 23)
@export var picture: Texture2D
## tiles of bare warp over it
@export var head := 5
## rows that are woven from the start
@export var hem := 32
@export var strip := 112
## where the strips run, 1 is to the right
@export var ways := PackedInt32Array([1, -1, 1])
## first yarn, row over the floor and yarns of the step in each strip
@export var steps: Array[Vector3i] = []
## yarns a row is behind the one below it
@export var lag := 4.6
## yarns per second
@export var shuttle_speed := 920.0
## yarns before the end of a row from where it finishes without him
@export var last_reach := 52.0
## rows over a floor from where his flight sews the edge above him, with 0 every edge comes whole with its strip
@export var sewn_from := 0
## px of an edge that are there from the start, at both ends
@export var ends := 80.0
@export_flags_2d_physics var carries := 64
## yarn of the ones he leaves behind, as bright in every light and darker than the one that runs with him
@export var trace := Color(0.45, 0.33, 0.6)

## how far the lowest row of each strip is, in yarns
var fronts := PackedFloat32Array([0.0, 0.0, 0.0])
## strips that are finished
var done := 0
## px of a yarn
var cell := 1.0

## the hem and the edge over each strip
var edges: Array[ClothEdge] = []
## his flight is sewing right now
var sews := false
## her leg comes over the finished picture
var is_visited := true
## he is woven into it himself
var shows_him := false
## it sews on the other side of him
var mirrors := false
## px from which the ends of a hole hang down
var frays_from := 0.0
## it is on its way down
var sinks := false
## nobody has woven it
var is_black := false

var _reach := 0.0
var _steps: Array[CollisionShape2D] = []
var _player: Player

@onready var _picture: ColorRect = $Picture
@onready var _stitches: ColorRect = $Stitches
@onready var _seams: StaticBody2D = $Seams


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	cell = size.x * TILE / picture.get_width()
	var bare := Vector2(0.0, head * TILE)
	for rect: ColorRect in [_picture, _stitches]:
		rect.position = corner() if rect == _picture else corner() - bare
		rect.size = extent() if rect == _picture else extent() + bare
	_paint(&"cell", cell)
	_paint(&"hem", float(hem))
	_paint(&"strip", float(strip))
	_paint(&"lag", lag)
	_paint(&"trace", Vector3(trace.r, trace.g, trace.b))
	(_stitches.material as ShaderMaterial).set_shader_parameter(&"head", bare.y)
	_seams.collision_layer = carries
	_sleep_unseen(Rect2(corner() - bare, extent() + bare))
	for k in ways.size() + 1:
		edges.append(ClothEdge.new(_seams, corner() + Vector2(0.0, extent().y - (hem + k * strip) * cell), extent().x))
		edges[k].shore = ends
	edges[0].changed.connect(_show_tear)
	_player = GameManager.get_player()
	_hang(picture, 0)


## the next picture, the upper edge of the last one is its hem
func weave(next: LoomPicture, last: Texture2D, is_last_black: bool) -> void:
	picture = next.texture
	ways = next.ways
	steps = next.steps
	sewn_from = next.sewn_from
	last_reach = next.last_reach
	is_visited = next.is_visited
	shows_him = next.shows_him
	mirrors = next.mirrors
	frays_from = next.frays_from
	_paint(&"below_dye", BLACK if is_last_black else 1.0)
	_hang(last, 0 if last == picture else strip * ways.size())


func _hang(last: Texture2D, rows: int) -> void:
	_paint(&"picture", picture)
	_paint(&"below", last)
	_paint(&"below_from", rows)
	_paint(&"ways", Vector3(ways[0], ways[1], ways[2]))
	for each in _steps:
		each.queue_free()
	_steps.clear()
	for k in steps.size():
		_steps.append(_step(steps[k].x, k * strip + steps[k].y, steps[k].z))
	reset()


func _physics_process(delta: float) -> void:
	var at := to_local(_player.global_position) - corner()
	var level := level_of(at.y) if holds(at) else -1
	sews = sewn_from > 0 and level >= 0 and level < ways.size() and _sews_at(level)
	if sews:
		var needle := needle_over(at.x)
		edges[level + 1].sew(needle - HALF, needle + HALF)
	if done == ways.size():
		return
	if level == done:
		var along := at.x / cell if ways[done] > 0 else picture.get_width() - at.x / cell
		if done > 0 or _reach > 0.0 or along < BEGINS:
			_reach = maxf(_reach, along)
	if _reach == 0.0:
		return
	var goal := full() if _reach > picture.get_width() - last_reach else _reach + LEAD
	fronts[done] = move_toward(fronts[done], goal, shuttle_speed * delta)
	if done < _steps.size():
		_steps[done].disabled = not is_laid(done, steps[done].y, steps[done].z + steps[done].x if ways[done] > 0 else picture.get_width() - steps[done].x)
	_show()
	if is_equal_approx(fronts[done], full()):
		if sewn_from == 0:
			edges[done + 1].sew_whole()
		edges[done + 1].holds = true
		_reach = 0.0
		done += 1
		strip_done.emit(done - 1)


func reset() -> void:
	fronts.fill(0.0)
	_reach = 0.0
	done = 0
	for k in edges.size():
		edges[k].clear()
		if k == 0:
			edges[k].sew_whole()
		elif sewn_from > 0:
			edges[k].sew(0.0, ends)
			edges[k].sew(extent().x - ends, extent().x)
		# one can come to the uppermost over something else than the strips
		edges[k].holds = k == 0 or sewn_from > 0 and k == ways.size()
	for each in _steps:
		each.set_deferred(&"disabled", true)
	is_black = false
	_paint(&"dye", 1.0)
	sink(0.0)
	_show()


## rows it is wound down, what is on its way carries nobody
func sink(rows: float) -> void:
	sinks = rows > 0.0
	if rows > 0.0 and edges[0].holds:
		for edge in edges:
			edge.holds = false
		for each in _steps:
			each.set_deferred(&"disabled", true)
	_paint(&"wound", rows)


## the strip he has begun goes on without him
func finish_strip() -> void:
	_reach = picture.get_width()


func leave_black() -> void:
	is_black = true
	fronts.fill(full())
	done = ways.size()
	_paint(&"dye", BLACK)
	_show()


func _sews_at(level: int) -> bool:
	var feet := to_local(_player.body_rect().end).y - corner().y
	return extent().y - feet >= (hem + level * strip + sewn_from) * cell - 0.5


## px from the left edge where his flight sews
func needle_over(x: float) -> float:
	return extent().x - x if mirrors else x


func extent() -> Vector2:
	return Vector2(size) * TILE


func corner() -> Vector2:
	return extent() * -0.5


## a spot from its upper left corner is in it or in the warp over it
func holds(at: Vector2) -> bool:
	return Rect2(Vector2.ZERO, extent()).grow_side(SIDE_TOP, head * TILE).has_point(at)


## the strip he is in from 0, on the finished cloth as many as there are, -1 outside
func his_level() -> int:
	var at := to_local(_player.global_position) - corner()
	return level_of(at.y) if holds(at) else -1


## how far a front has to go until every row of its strip is through
func full() -> float:
	return picture.get_width() + lag * strip + SEAM


## the strip a height is in, px from the upper edge
func level_of(y: float) -> int:
	return floori((extent().y - hem * cell - y) / (strip * cell))


## where a row is woven to, in yarns from the side it started at
func laid(k: int, row: int) -> float:
	return fronts[k] - lag * SHUTTLE * floorf(row / float(SHUTTLE)) - 1.5 * (row % SHUTTLE)


func is_laid(k: int, row: int, along: float) -> bool:
	return laid(k, row) >= along


func _sleep_unseen(area: Rect2) -> void:
	var seen: VisibleOnScreenEnabler2D = $Seen
	var copy: BackBufferCopy = $Copy
	seen.rect = area
	copy.hide()
	seen.screen_entered.connect(copy.show)
	seen.screen_exited.connect(copy.hide)


func _step(from: int, row: int, length: int) -> CollisionShape2D:
	var line := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(length * cell, 4.0)
	line.shape = box
	line.one_way_collision = true
	line.one_way_collision_margin = 4.0
	line.position = corner() + Vector2((from + length * 0.5) * cell, extent().y - (hem + row) * cell + 2.0)
	_seams.add_child(line)
	return line


func _show_tear() -> void:
	var sewn := edges[0].runs()
	_paint(&"torn", Vector2(sewn[0].y, sewn[-1].x) * ClothEdge.CELL / cell if sewn.size() > 1 else Vector2.ZERO)


func _show() -> void:
	_paint(&"fronts", Vector3(fronts[0], fronts[1], fronts[2]))


func _paint(parameter: StringName, value: Variant) -> void:
	for rect: ColorRect in [_picture, _stitches]:
		(rect.material as ShaderMaterial).set_shader_parameter(parameter, value)
