class_name HouseLights
extends Node2D
## The lamps over the seats. When he comes down on the boards they go up one after the other, from the stage to the front door.

signal lit(at: Vector2)
signal up

const TILE := 16.0
const GLOW := Color(1.0, 0.86, 0.6)
const IRON := Color(0.42, 0.38, 0.34)

@export var lamps := 7
## tiles between two, to the right
@export var every := 9.0
## tiles from a lamp down to the floor
@export var falls := 15.0
## s from his landing to the first, and between two
@export var waits := 0.6
@export var step := 0.28
@export var warms_in := 0.5
## how bright they stay while something is played
@export var dimmed := 0.3
## what lies over the house until then
@export var dark: CanvasItem

var _time := -1.0
var _lit := 0
var _light := PackedVector2Array()
var _dims: Tween

@onready var _click: AudioStreamPlayer2D = $Click


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	_light = PackedVector2Array([Vector2(-10.0, 8.0), Vector2(10.0, 8.0), Vector2(every * 0.62 * TILE, falls * TILE), Vector2(every * -0.62 * TILE, falls * TILE)])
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


func _physics_process(delta: float) -> void:
	var player := GameManager.get_player()
	if _time < 0.0 and (not player.is_on_floor() or player.is_dead or player.global_position.y < global_position.y):
		return
	_time = maxf(_time, 0.0) + delta
	if _lit < lamps and _time >= waits + step * _lit:
		_click.position.x = _lit * every * TILE
		_click.play()
		lit.emit(_click.global_position)
		_lit += 1
	_show()
	if _time > waits + step * lamps + warms_in:
		set_physics_process(false)
		up.emit()


func _go_to(brightness: float) -> void:
	if _dims != null:
		_dims.kill()
	_dims = create_tween()
	_dims.tween_property(self, ^"modulate:a", brightness, warms_in)


func _show() -> void:
	if dark != null:
		dark.modulate.a = 1.0 - smoothstep(waits, waits + step * lamps + warms_in, _time)
	queue_redraw()


func _draw() -> void:
	for i in lamps:
		var on := smoothstep(0.0, warms_in, _time - waits - step * i)
		draw_set_transform(Vector2(i * every * TILE, 0.0))
		draw_line(Vector2(0.0, -60.0), Vector2.ZERO, IRON, 2.0)
		if on > 0.0:
			draw_polygon(_light, PackedColorArray([Color(GLOW, 0.2 * on), Color(GLOW, 0.2 * on), Color(GLOW, 0.0), Color(GLOW, 0.0)]))
		draw_arc(Vector2(0.0, 6.0), 11.0, PI, TAU, 12, IRON, 4.0)
		draw_circle(Vector2(0.0, 8.0), 5.0, Color(0.14, 0.12, 0.11).lerp(GLOW, on))
	draw_set_transform(Vector2.ZERO)
