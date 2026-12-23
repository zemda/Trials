class_name StrungCity
extends Node2D
## The dark of the last scene: light comes down hundreds of strings, and the whole city hangs on them.

const CLOCK := &"clock"
const PULL := &"pull"

@export var last: LastString
## s of black before the first string
@export var black_for := 0.9
## s they take to draw everything up once his own has him
@export var draws_for := 0.4
## what falls on him from above, he is black before his own begins to glow
@export var on_him := Color(0.72, 0.68, 0.54)
## its edge and one row of blocks, seen as soon as he is
@export var ground: CanvasItem

var _time := 0.0
var _pull := 0.0
var _sheets: Array[Node] = []
var _player: Player
var _figure: RigView
# nothing of it is seen through the black
var _covered: DepthDressing


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)


func _ready() -> void:
	_sheets = find_children("*", "Sprite2D")
	last.fell.connect(_begin)
	last.light.landed.connect(_cover)
	reset()


func _process(delta: float) -> void:
	_time += delta
	_pull = move_toward(_pull, 1.0 if _player.is_carried else 0.0, delta / draws_for)
	_tell()


func _exit_tree() -> void:
	_let_him_go()


func reset() -> void:
	visible = false
	set_process(false)
	_let_him_go()
	if is_instance_valid(_covered):
		_covered.visible = true
	_covered = null


func _begin() -> void:
	_player = GameManager.get_player()
	_figure = (_player.get_node(^"Rig") as PlayerRig).view
	_player.z_index = z_index + 1
	_figure.z_index = z_index + 1
	_time = -black_for
	_pull = 0.0
	visible = true
	set_process(true)
	_tell()


func _cover() -> void:
	_covered = LevelManager.of(self).depth()
	if _covered != null:
		_covered.visible = false


func _let_him_go() -> void:
	if is_instance_valid(_player):
		_player.z_index = 0
		_figure.z_index = RigView.Z
		_light_him(Color.WHITE)


func _tell() -> void:
	_light_him(Color.BLACK.lerp(on_him, last.own.modulate.a))
	ground.modulate.a = last.own.modulate.a
	for sheet: CanvasItem in _sheets:
		sheet.set_instance_shader_parameter(CLOCK, _time)
		sheet.set_instance_shader_parameter(PULL, smoothstep(0.0, 1.0, _pull))


func _light_him(light: Color) -> void:
	_player.modulate = light
	_figure.modulate = light
