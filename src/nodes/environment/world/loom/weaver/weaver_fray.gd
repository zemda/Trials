class_name WeaverFray
extends Node2D
## The thread all of her hangs in gives way: fibres stand off it, and strands curl away from it one by one. With the last one it breaks.

const LINKS := 9

@export var colour := Color(0.91, 0.86, 0.74)
@export var first := 16
@export var most := 46
## shares of the thread it frays at, and how far around
@export var places := Vector2(0.24, 0.76)
@export var around := 0.09
## strands it has, fibres each leaves behind, and px of one that has torn
@export var strands := 3
@export var leaves := 9
@export var hangs := 26.0

var line: ThreadLine

var _count := 0
var _torn := 0
var _strand := PackedVector2Array()
var _time := 0.0
## where, how long and how far they lean
var _fibres := PackedVector3Array()

@onready var _cue: SoundCue = $Cue


func _ready() -> void:
	_strand.resize(LINKS)
	for i in most:
		var at := places[i % 2] + (fposmod(i * 0.618, 1.0) * 2.0 - 1.0) * around
		_fibres.append(Vector3(at, 5.0 + fposmod(i * 2.7, 7.0), fposmod(i * 1.7, 5.0) - 2.5))
	take_off()


func put_on(his: ThreadLine) -> void:
	line = his
	_count = first
	_torn = 0
	visible = true
	set_physics_process(true)


func take_off() -> void:
	line = null
	visible = false
	set_physics_process(false)


func snap() -> void:
	_count = mini(_count + 3, most)
	_cue.say_at(line.point_at(_fibres[_count - 1].x), &"fray")


func tear() -> void:
	_torn += 1
	if _torn >= strands:
		line.sever()
		return
	_count = mini(_count + leaves, most)
	_cue.say_at(line.point_at(0.5), &"tear", 0.8)


func _physics_process(delta: float) -> void:
	_time = fmod(_time + delta, TAU)
	queue_redraw()


func _draw() -> void:
	if line == null:
		return
	for i in _count:
		var fibre := _fibres[i]
		var foot := to_local(line.point_at(fibre.x))
		draw_line(foot, foot + Vector2(fibre.z + sin(_time * 3.0 + i), fibre.y * (-1.0 if i % 3 else 0.7)), colour, 1.0)
	for i in _torn:
		_draw_strand(i, 1.0)
		_draw_strand(i, -1.0)


## both ends of a torn one, curled up under the thread
func _draw_strand(which: int, side: float) -> void:
	var foot := to_local(line.point_at(places[which % 2] + side * around * 0.6))
	var turn := PI * 0.5 - side * 0.9 + sin(_time * 2.0 + which) * 0.08
	for i in LINKS:
		_strand[i] = foot
		foot += Vector2.from_angle(turn) * hangs / LINKS
		turn += side * 0.42
	draw_polyline(_strand, colour, 1.0)
