class_name RisingCloth
extends ColorRect
## A long cloth on its loom: every clack lays some rows more, up to the storey he has reached. In each storey he is woven into it.

const STRIPS := 3
## as in the shader
const SHUTTLE := 8.0
## px from his feet to over his head
const TALL := 32.0

@export var picture: Texture2D
## where he stands in it from its upper left corner, the lowest storey first
@export var stands: PackedVector2Array
## rows woven in one storey, and px from one of his storeys to the next
@export var strip := 192.0
@export var storey := 224.0
## clacks a storey takes, and seconds the rows of one clack take
@export var clacks := 3.0
@export var takes := 0.9
@export var lag := 5.0
@export var ways := Vector3(1.0, -1.0, 1.0)
## px beside it in which he counts as there
@export var beside := 170.0
@export var thread := Color(0.52, 0.48, 0.41)

## storeys that are laid
var laid := 0.0:
	set = _lay

var _goal := 0.0
## px a row's end runs until the whole strip is laid
var _way := 0.0
var _shot: Tween
var _shed := 0.0
var _look := RigPose.new()
var _figures: Array[WovenFigure] = []
var _player: Player

@onready var _cloth: ShaderMaterial = material


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	_player = GameManager.get_player()
	_way = size.x + lag * strip + 2.0 * SHUTTLE
	_cloth.set_shader_parameter(&"picture", picture)
	_cloth.set_shader_parameter(&"head", size.y - picture.get_height())
	_cloth.set_shader_parameter(&"strip", strip)
	_cloth.set_shader_parameter(&"lag", lag)
	_cloth.set_shader_parameter(&"ways", ways)
	for at in stands:
		var figure := WovenFigure.new()
		figure.position = at
		figure.self_modulate = thread
		add_child(figure)
		_figures.append(figure)
	reset()
	var clock := get_tree().get_first_node_in_group(OnTheClack.CLOCK) as WarpClock
	if clock != null:
		clock.swapped.connect(_on_clack)


func reset() -> void:
	if _shot != null:
		_shot.kill()
	for figure in _figures:
		figure.hide()
	_goal = 0.0
	laid = 0.0


func _on_clack(_group: int) -> void:
	var at := _player.global_position - global_position
	if _player.is_dead or at.x < -beside or at.x > size.x + beside:
		return
	_shed = 1.0 - _shed
	_cloth.set_shader_parameter(&"shed", _shed)
	var his := clampi(roundi((size.y - at.y) / storey), 0, STRIPS - 1)
	var goal := minf(maxf(_goal + 1.0 / clacks, his), his + 1.0)
	if goal > _goal:
		_goal = goal
		_shot = create_tween()
		_shot.tween_property(self, ^"laid", _goal, takes).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _lay(value: float) -> void:
	laid = value
	var fronts := Vector3.ZERO
	for i in STRIPS:
		fronts[i] = clampf(laid - i, 0.0, 1.0) * _way - 1.0
	_cloth.set_shader_parameter(&"fronts", fronts)
	for i in _figures.size():
		if not _figures[i].visible and _is_laid(stands[i], fronts):
			WovenFigure.take(_player, _look)
			_figures[i].show_as(_look.points, _look.yaw)
			_figures[i].show()


## whether the row over his head has come past him
func _is_laid(at: Vector2, fronts: Vector3) -> bool:
	var row := size.y - at.y + TALL
	var i := int(row / strip)
	var along := at.x if ways[i] > 0.0 else size.x - at.x
	return fronts[i] > lag * (row - i * strip) + along + SHUTTLE
