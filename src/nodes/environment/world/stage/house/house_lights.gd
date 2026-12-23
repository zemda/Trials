class_name HouseLights
extends Node2D
## The lamps over the seats. When he comes down on the boards they go up one after the other, from the stage to the front door.

signal lit(at: Vector2)
signal up
## he starts again
signal went_out

## s from his landing to the first, and between two
@export var waits := 0.6
@export var step := 0.28
@export var warms_in := 0.5
## how bright they stay while something is played
@export var dimmed := 0.3
## what lies over the house until then
@export var dark: CanvasItem

## 1, less while something is played
var level := 1.0:
	set(value):
		level = value
		_show()

var _time := -1.0
var _lit := 0
var _lights: Array[CanvasItem] = []
var _dims: Tween

@onready var _click: AudioStreamPlayer2D = $Click
## in the order they go up
@onready var _lamps := $Lamps.get_children()


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	for lamp in _lamps:
		_lights.append(lamp.get_node(^"Light"))
	reset()


func dim() -> void:
	_go_to(dimmed)


func brighten() -> void:
	_go_to(1.0)


func reset() -> void:
	_go_to(1.0)
	_time = -1.0
	_lit = 0
	set_physics_process(true)
	_show()
	went_out.emit()


func _physics_process(delta: float) -> void:
	var player := GameManager.get_player()
	if _time < 0.0 and (not player.is_on_floor() or player.is_dead or player.global_position.y < global_position.y):
		return
	_time = maxf(_time, 0.0) + delta
	if _lit < _lamps.size() and _time >= waits + step * _lit:
		_click.position = _lamps[_lit].position
		_click.play()
		lit.emit(_click.global_position)
		_lit += 1
	_show()
	if _time > waits + step * _lamps.size() + warms_in:
		set_physics_process(false)
		up.emit()


func _go_to(brightness: float) -> void:
	if _dims != null:
		_dims.kill()
	_dims = create_tween()
	_dims.tween_property(self, ^"level", brightness, warms_in)


func _show() -> void:
	if dark != null:
		dark.modulate.a = 1.0 - smoothstep(waits, waits + step * _lamps.size() + warms_in, _time)
	for i in _lights.size():
		_lights[i].modulate.a = smoothstep(0.0, warms_in, _time - waits - step * i) * level
		_lights[i].visible = _lights[i].modulate.a > 0.0
