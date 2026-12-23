class_name ThreadShears
extends Node2D
## A pair of tailor's shears on the edge: a while after somebody has flown off it they eat his thread, snap by snap.

const STEEL := Color(0.75, 0.75, 0.75)
const OUTLINE := Color(0.05, 0.05, 0.07)
const LONG := 30.0
## rad the blades open, never quite shut so they stay two on a pale thread
const OPEN := 0.55
const SHUT := 0.18
## px it eats from one snap to the next
const BITE := 24.0
## px its middle stands over the edge before they start
const STANDS := 16.0

## what they eat, in the order he flew them, they stand at the first
@export var threads: Array[HeelThread] = []
## seconds after the first flight began
@export var after := 1.0
## px/s along the thread
@export var speed := 160.0
## seconds they are behind him all the way, 0 lets them go at their own pace
@export var behind := 0.0

var _eaten := 0.0
## px he had laid, one for each tick they are behind
var _laid := PackedFloat32Array()


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	# after the threads have followed
	process_physics_priority = -4
	reset()


func reset() -> void:
	_eaten = 0.0
	_laid.resize(roundi(behind * Engine.physics_ticks_per_second))
	_laid.fill(0.0)
	global_position = threads[0].global_position + Vector2(0.0, -STANDS)
	rotation = -PI / 2.0
	queue_redraw()


func _physics_process(_delta: float) -> void:
	var age := threads[0].age
	if age < 0:
		if _eaten > 0.0:
			reset()
		return
	if _laid.is_empty():
		_eaten = maxf(age / float(Engine.physics_ticks_per_second) - after, 0.0) * speed
	else:
		_eaten = maxf(_eaten, _laid[age % _laid.size()])
		_laid[age % _laid.size()] = _length()
	if _eaten == 0.0:
		return
	var left := _eaten
	for thread in threads:
		var length := thread.length()
		thread.eaten = minf(left, length)
		if length > 0.0 and left >= 0.0 and left < length:
			global_position = thread.along(left)
			rotation = (thread.along(length) - thread.global_position).angle()
		left = maxf(left - length, 0.0)
	queue_redraw()


func _length() -> float:
	var all := 0.0
	for thread in threads:
		all += thread.length()
	return all


func _draw() -> void:
	var open := lerpf(SHUT, OPEN, absf(cos(_eaten / BITE * PI)))
	for pass_of: Array in [[OUTLINE, 3.0], [STEEL, 0.0]]:
		var color: Color = pass_of[0]
		var rim: float = pass_of[1]
		for side: float in [-1.0, 1.0]:
			var tip := Vector2.from_angle(side * open) * LONG * 0.6
			draw_line(tip, -tip * 0.66, color, 3.0 + rim)
			draw_arc(-tip * 0.86, 4.0, 0.0, TAU, 12, color, 2.0 + rim)
	draw_circle(Vector2.ZERO, 2.0, Color.WHITE)
