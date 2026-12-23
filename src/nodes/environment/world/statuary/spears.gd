class_name Spears
extends Node2D
## A row of spears, points up, that kills. When its switches are on it quivers and breaks for good. Its place is the middle of its foot.

signal broke

const TILE := 16.0
const QUIVER := 1.0
const HAZARDS := 4
# heights of the rows in the picture, from the top
const ROWS: Array[float] = [16.0, 22.0, 32.0, 48.0, 96.0]

@export_range(1, 32) var tiles := 4
@export_range(16.0, 96.0, 1.0, "suffix:px") var height := 32.0
## of the plates that break it, comma separated. Without any it stands for ever
@export var channel := ""
@export var logic := SwitchLink.Logic.ALL
## s it quivers before
@export_range(0.0, 3.0) var delay := 0.4

var _input: SwitchInput
var _left := 0.0

@onready var _hazard: Area2D = $HazardArea
@onready var _shafts: Sprite2D = $Shafts
@onready var _stumps: Sprite2D = $Stumps
@onready var _splinters: CPUParticles2D = $Splinters


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	var width := tiles * TILE
	var points := RectangleShape2D.new()
	points.size = Vector2(width - 6.0, height - 5.0)
	var shape: CollisionShape2D = $HazardArea/Shape
	shape.shape = points
	shape.position.y = -points.size.y * 0.5
	_shafts.region_rect = Rect2(0.0, _row(), width, height)
	_shafts.offset = Vector2(-width * 0.5, -height)
	_stumps.region_rect.size.x = width
	_stumps.offset.x = -width * 0.5
	_splinters.emission_rect_extents = Vector2(width, height) * 0.5
	_splinters.position.y = -height * 0.5
	_splinters.amount = tiles * 6
	if channel == "":
		set_physics_process(false)
		return
	_input = SwitchInput.new(self)
	_input.channel = channel
	_input.all = logic == SwitchLink.Logic.ALL
	_stand(true)


func _physics_process(delta: float) -> void:
	if not _input.wanted():
		_left = delay
		_shafts.position.x = 0.0
		return
	_left -= delta
	_shafts.position.x = -_shafts.position.x if _shafts.position.x != 0.0 else QUIVER
	if _left <= 0.0:
		_stand(false)
		_splinters.restart()
		broke.emit()


func reset() -> void:
	if _input != null:
		_stand(not _input.snapshot())


func _stand(on: bool) -> void:
	_left = delay
	_shafts.position.x = 0.0
	_shafts.visible = on
	_stumps.visible = not on
	_hazard.set_deferred(&"collision_layer", HAZARDS if on else 0)
	set_physics_process(on)


func _row() -> float:
	var top := 0.0
	for row in ROWS:
		if row >= height:
			break
		top += row
	return top
