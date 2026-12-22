class_name WorldWindow
extends Control

## a world is in place, still in the dark
signal placed(world: Diorama)

const DIORAMA := preload("res://ui/world_window/Diorama.tscn")
const LEVEL_ZOOM := 0.6
const DARK_PAN := 0.35
const LIGHT_PAN := 0.9
const GOING := 0.1
## px at the right that stay calm behind a list
const LIST_SIDE := 284.0
## and those with writing on them, where nothing bright or near may cross
const LIST_ROWS := 236.0
const SHADING := 0.2
## he comes from this far outside when the name of the game waits for him
const ENTRANCE := 140.0
## and is seen this long when he leaves it
const PARTING := 0.35

## px the picture gives way to the writing beside it
@export var aside := 0.0

var _asked: LevelInfo
var _world: Diorama
var _fetching := false
var _is_close := false
var _is_entering := false
## no time to watch the light come
var _is_hurried := false
## px of the view where near things do not come
var _calm := Rect2()

@onready var _picture: TextureRect = $Picture
@onready var _shade: TextureRect = $Shade
@onready var _stage: SubViewport = $Stage
@onready var _camera: StageCamera = $Stage/Camera
@onready var _wanderer: Wanderer = $Stage/Wanderer
@onready var _dark: WorldDark = $Stage/Dark
@onready var _rest: Timer = $Rest


func _ready() -> void:
	_picture.texture = _stage.get_texture()
	_rest.timeout.connect(_on_rested)
	get_viewport().size_changed.connect(_fit)
	resized.connect(_fit)
	_wanderer.arrived.connect(_greet)
	_fit()
	_calm = _list_side()
	_dark.rows = LIST_ROWS


func visit(level: LevelInfo) -> void:
	if level == _asked:
		return
	if _asked != null:
		hurry()
		_is_hurried = false
		_wanderer.run(signf(LevelCatalog.levels.find(level) - LevelCatalog.levels.find(_asked)))
		_part()
	elif _is_close and not level.view.word.is_empty():
		_is_entering = true
		_camera.waits = true
		_wanderer.wait_outside(ENTRANCE)
	_asked = level
	if not _is_close:
		_camera.frame(anchor_of(level), LEVEL_ZOOM, DARK_PAN)
	_dark.close()
	_rest.start()


func come_close(anchor: Vector2, zoom: float, side: float, rows: float, calm: Rect2) -> void:
	_is_close = true
	_camera.frame(anchor, zoom, LIGHT_PAN)
	_shade_side(side)
	_dark.rows = rows
	_keep_calm(calm)


func step_back() -> void:
	_is_close = false
	hurry()
	_shade_side(LIST_SIDE)
	_dark.rows = LIST_ROWS
	_keep_calm(_list_side())
	if _asked != null:
		_camera.frame(anchor_of(_asked), LEVEL_ZOOM, LIGHT_PAN)


## where he stands in the view
func anchor_of(level: LevelInfo) -> Vector2:
	return level.view.anchor + Vector2.LEFT * aside


## the entrance ends at once
func hurry() -> void:
	if _is_entering:
		_is_hurried = true
		_wanderer.settle()
	elif _world != null and _world.word != null:
		_world.word.hurry()


## returns once the scene is loaded
func leave(scene: String) -> void:
	var sinking := PARTING if _world != null and _world.word != null else WorldDark.SINK
	hurry()
	_asked = null
	_rest.stop()
	_wanderer.run(1.0)
	_part()
	_dark.close(sinking)
	var parted := get_tree().create_timer(sinking)
	while _fetching:
		await get_tree().process_frame
	SceneChanger.load_ahead(scene)
	while parted.time_left > 0.0 or SceneChanger.is_loading_ahead():
		await get_tree().process_frame
	await create_tween().tween_property(_picture, "modulate", Color.BLACK, GOING).finished


# a narrow side needs less of it
func _shade_side(side: float) -> void:
	var shading := create_tween().set_parallel()
	shading.tween_property(_shade, "offset_left", -side, SHADING)
	shading.tween_property(_shade, "modulate:a", side / LIST_SIDE, SHADING)


func _keep_calm(area: Rect2) -> void:
	_calm = area
	if _world != null:
		_world.calm = area


# near things keep a distance of their own
func _list_side() -> Rect2:
	var view := get_viewport_rect().size
	var from := view.x - LIST_ROWS + ViewEdgeLayer.CLEARANCE * LEVEL_ZOOM
	return Rect2(from, 0.0, view.x - from, view.y)


func _fit() -> void:
	_stage.size = Vector2i((size * get_viewport().get_screen_transform().get_scale()).round()).max(Vector2i.ONE)
	_stage.size_2d_override = Vector2i(size)


func _on_rested() -> void:
	if _world != null and _world.level == _asked:
		_set_down()
		_arrive()
	elif not _fetching:
		_fetch()


func _fetch() -> void:
	if _world != null:
		_world.queue_free()
		_world = null
	var level := _asked
	_fetching = true
	var parts: Diorama.Parts = await SceneChanger.load_aside(Diorama.fetch.bind(level.view))
	_fetching = false
	if _asked == null:
		return
	if parts == null:
		# a scene change has the thread
		_rest.start()
	elif level == _asked:
		_place(level, parts)
	elif _rest.is_stopped():
		_fetch()


func _place(level: LevelInfo, parts: Diorama.Parts) -> void:
	_world = DIORAMA.instantiate()
	_world.setup(level, parts)
	_world.calm = _calm
	_world.dressed.connect(_arrive)
	if _world.word != null:
		_world.word.heart_beat.connect(_wanderer.heart.beat)
	_set_down()
	_stage.add_child(_world)
	placed.emit(_world)


func _set_down() -> void:
	_camera.shift(_wanderer.arrive(_world.level.view.spot, _world.word.stump if _world.word != null else Vector2.ZERO))


func _arrive() -> void:
	if not _is_open():
		return
	var kit := _world.kit()
	_dark.open(kit.edge_color() if kit != null else Color.WHITE)
	if _is_entering:
		_wanderer.enter()
	_greet()


func _is_open() -> bool:
	return _world != null and _world.level == _asked and _world.is_dressed and _rest.is_stopped()


# he stands in the gap and the word lights up
func _greet() -> void:
	if not _wanderer.is_there:
		return
	_is_entering = false
	_camera.waits = false
	if not _is_open() or _world.word == null or _world.word.is_awake:
		return
	if _is_hurried:
		_world.word.light_up()
	else:
		_world.word.wake()
	_is_hurried = false


func _part() -> void:
	if _world != null and _world.word != null:
		_world.word.fade()

