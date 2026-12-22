class_name Diorama
extends Node2D
## a map without its level

signal dressed

const SKY_REACH := 2000.0
const GRID_MARGIN := 8
const SLICE_USEC := 5000


class Parts:
	var theme: BackgroundTheme
	var depth: PackedScene
	var ground: PackedScene
	var word: PackedScene


var level: LevelInfo
var is_dressed := false
## null where the name of the game does not stand
var word: TitleWord
## px of the view that near things leave free
var calm := Rect2():
	set(value):
		calm = value
		if _depth != null:
			_depth.calm = value

var _parts: Parts
var _depth: DepthDressing
var _pacer := FramePacer.new(self, SLICE_USEC)


## runs on the loader thread
static func fetch(view: LevelView) -> Parts:
	var parts := Parts.new()
	parts.theme = load(view.theme)
	parts.ground = load(view.ground)
	parts.word = load(view.word) if not view.word.is_empty() else null
	parts.depth = load(view.depth) if not view.depth.is_empty() else null
	Sheet.shrink_all(parts.depth if parts.depth != null else parts.theme.depth_scene)
	return parts


func setup(of: LevelInfo, parts: Parts) -> void:
	_pacer.begin()
	level = of
	_parts = parts
	var background: Background = $Background
	background.map_theme = parts.theme
	background.backdrop_height = of.view.backdrop_height
	background.position = of.view.spot - Vector2.ONE * SKY_REACH
	background.size = Vector2.ONE * SKY_REACH * 2.0
	background.sky_seed = float(of.path.hash() % 997) * 0.05
	var ground: TileMapLayer = parts.ground.instantiate()
	ground.name = "base"
	ground.position = of.view.spot
	$Map.add_child(ground)
	if parts.word != null:
		word = parts.word.instantiate()
		word.position = of.view.spot
		word.ready.connect(word.go_dark)
		add_child(word)


# the layers ask it like a level
func kit() -> MapKit:
	return _parts.theme.kit if GameOptions.depth_quality() != DepthQuality.OFF else null


func _ready() -> void:
	if GameOptions.depth_quality() == DepthQuality.OFF:
		_finish()
		return
	await _pacer.pace()
	_depth = _parts.depth.instantiate() if _parts.depth != null else DepthSpawner.make(_parts.theme)
	_depth.pacer = _pacer
	_depth.grid_margin = GRID_MARGIN
	_depth.calm = calm
	_depth.dressed.connect(_finish)
	_leave_far_windows(_depth)
	add_child(_depth)


# each one reads its picture back from the gpu
func _leave_far_windows(depth: Node) -> void:
	var ground: TileMapLayer = $Map/base
	var near := ground.get_used_rect().grow(GRID_MARGIN)
	for window: WallWindow in depth.find_children("*", "WallWindow", true, false):
		if not near.has_point(ground.local_to_map(window.position - ground.position)):
			window.free()


func _finish() -> void:
	is_dressed = true
	dressed.emit()
