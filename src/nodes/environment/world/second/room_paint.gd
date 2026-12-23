class_name RoomPaint
extends Node
## gives the shader of its parent the time of the room it stands in as `clock`, in seconds

const CLOCK := &"clock"

var _ticks := 0
var _step := 0
var _moved_at := 0

@onready var _paint := (get_parent() as CanvasItem).material as ShaderMaterial


func _ready() -> void:
	var room := RoomClock.around(get_parent() as Node2D)
	_ticks = room.ticks
	room.moved.connect(_on_moved)
	_show(0.0)
	set_process(false)


func _process(_delta: float) -> void:
	var moves := _moved_at == Engine.get_physics_frames()
	var ahead := _step * (1.0 - Engine.get_physics_interpolation_fraction()) if moves else 0.0
	_show((_ticks - ahead) / Engine.physics_ticks_per_second)
	set_process(moves)


func _show(seconds: float) -> void:
	_paint.set_shader_parameter(CLOCK, seconds)


func _on_moved(ticks: int) -> void:
	_step = ticks - _ticks
	_ticks = ticks
	_moved_at = Engine.get_physics_frames()
	set_process(true)
