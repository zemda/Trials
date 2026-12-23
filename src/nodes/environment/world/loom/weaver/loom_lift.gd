class_name LoomLift
extends AnimatableBody2D
## The cloth that is woven under his feet, she becomes its picture and it carries him out. It rises while he is on it and rolls back to him when he is not.

signal arrived

const TILE := 16.0

## tiles per second while her picture is woven, after it, and how fast it gets there
@export var weaves := 2.4
@export var rises := 9.0
@export var gathers := 3.5
## tiles per second it rolls back, and tiles over his feet it stops at
@export var returns := 7.0
@export var reaches := 3.0
## seconds until the first row, and the shuttle needs for one
@export var waits := 0.9
@export var row := 0.42
## tiles of the view over its end
@export var sky := 12.0

## in tiles
var climbs := 60.0
## px that are woven
var edge := 0.0

## px that have been woven, some of it may be rolled up again
var _woven := 0.0
## px over the floor he last stood at
var _stood := 0.0
var _speed := 0.0
var _wait := 0.0
var _time := 0.0
var _half := 0.0
## top of the view in the room below
var _top := 0
var _her: Weaver
var _player: Player

## it stands on the floor and does not move, only more of it can be seen
@onready var _cloth: Node2D = $Cloth
@onready var _picture: Sprite2D = $Cloth/Picture
@onready var _pattern: Sprite2D = $Cloth/Pattern
@onready var _trail: LoomTrail = $Cloth/Trail
@onready var _shuttle: Sprite2D = $Shuttle
@onready var _cue: SoundCue = $Cue
@onready var _box: CollisionShape2D = $Box


func _ready() -> void:
	add_to_group(LevelManager.STANDS_STILL)
	_player = GameManager.get_player()
	_half = _picture.texture.get_width() * 0.5
	for end: LooseEnd in get_tree().get_nodes_in_group(LooseEnd.GROUP):
		end.taken.connect(_on_end_taken)


func put_away() -> void:
	if _her != null:
		_player.camera.limit_top = _top
		_her = null
	edge = 0.0
	_woven = 0.0
	_stood = 0.0
	_speed = 0.0
	_time = 0.0
	_trail.clear(climbs * TILE)
	_show()
	visible = false
	_box.set_deferred(&"disabled", true)
	set_physics_process(false)


func weave(her: Weaver) -> void:
	_her = her
	_wait = waits
	_cloth.global_position = global_position
	visible = true
	_box.set_deferred(&"disabled", false)
	set_physics_process(true)
	_top = _player.camera.limit_top
	_player.camera.limit_top = floori(global_position.y - (climbs + sky) * TILE)


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	if _player.is_on_floor():
		_stood = _cloth.global_position.y - _player.body_rect().end.y
	var carries := _carries_him()
	if carries:
		_rise(delta)
	else:
		_come_back(delta)
	_trail.grow(edge, _player.global_position.x - global_position.x, _player.is_on_floor(), delta)
	_shuttle.visible = _is_picture() or not carries
	if _shuttle.visible:
		var rows := int(_time / row)
		_time += delta
		if int(_time / row) > rows and (carries or _speed == 0.0):
			_cue.say(&"row", 1.0 if carries else 0.5)
	if _her.visible and (not _is_picture() or _woven - edge > TILE):
		_her.fade(delta)
	_show()
	if edge == climbs * TILE:
		set_physics_process(false)
		arrived.emit()


func _rise(delta: float) -> void:
	var goal := weaves if _is_picture() and edge >= _woven else rises
	_speed = move_toward(_speed, goal * TILE, gathers * TILE * delta * (4.0 if goal * TILE < _speed else 1.0))
	edge = minf(edge + _speed * delta, climbs * TILE)
	_woven = maxf(_woven, edge)


## until he can jump on it from where he stands
func _come_back(delta: float) -> void:
	var lowest := minf(edge, maxf(_stood, 0.0) + reaches * TILE)
	_speed = move_toward(_speed, -returns * TILE if edge > lowest else 0.0, gathers * TILE * delta * 4.0)
	var rows := ceili(edge / TILE)
	edge = clampf(edge + _speed * delta, lowest, climbs * TILE)
	if edge == lowest:
		_speed = 0.0
	if ceili(edge / TILE) < rows:
		_cue.say(&"row", 0.7)


func _on_end_taken(end: LooseEnd) -> void:
	if _her == null:
		return
	var x := clampf(_player.global_position.x - global_position.x, -_half, _half)
	end.tie(global_position + Vector2(x, 0.0))
	_trail.tie(x)


func _is_picture() -> bool:
	return edge < _picture.texture.get_height()


func _show() -> void:
	position.y = -edge
	var size := _picture.texture.get_size()
	var woven := minf(edge, size.y)
	_picture.region_rect = Rect2(0.0, size.y - woven, size.x, woven)
	_picture.position.y = -woven
	_pattern.region_rect = Rect2(0.0, woven - edge, size.x, edge - woven)
	_pattern.position.y = -edge
	var way := fposmod(_time / row, 2.0)
	_shuttle.position.x = (absf(way - 1.0) * 2.0 - 1.0) * (_half - 14.0)
	_shuttle.flip_h = way < 1.0


## with both feet, and nothing over his head
func _carries_him() -> bool:
	var body := _player.body_rect()
	return body.position.x > global_position.x - _half - 1.0 and body.end.x < global_position.x + _half + 1.0 and body.end.y < global_position.y + 6.0
