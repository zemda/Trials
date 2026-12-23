class_name GateThreads
extends Node2D
## they blow out of the open gate, the longest one stays on his shoulder

const POINTS := 14
const SHOULDER := Vector2(-3.0, -4.0)
const CATCHES := 0.3
const TINT := Color(0.7, 0.8, 0.8, 0.5)
const SAG := 16.0
const WAVES := 5.0

## of each: where it hangs, from here
@export var hangs := PackedVector2Array([Vector2(-22.0, 0.0), Vector2(-14.0, 4.0), Vector2(6.0, 0.0), Vector2(22.0, 2.0)])
## of each: how far it blows
@export var reaches := PackedVector2Array([Vector2(-104.0, 96.0), Vector2(-58.0, 44.0), Vector2(-84.0, 70.0), Vector2(-46.0, 88.0)])
## px from here, where he runs into it
@export var catches_at := -92.0

var _time := 0.0
var _held := 0.0
var _his := Vector2.ZERO
var _was := Vector2.ZERO
var _line := PackedVector2Array()

@onready var _view: VisibleOnScreenNotifier2D = $View


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	_line.resize(POINTS)


func reset() -> void:
	_held = 0.0


func _physics_process(_delta: float) -> void:
	var player := GameManager.get_player()
	_was = _his
	_his = to_local(player.global_position) + SHOULDER if player != null else Vector2(-INF, 0.0)


func _process(delta: float) -> void:
	if not _view.is_on_screen():
		return
	_time += delta
	_held = move_toward(_held, float(_his.x > catches_at), delta / CATCHES)
	queue_redraw()


func _draw() -> void:
	var shoulder := _was.lerp(_his, Engine.get_physics_interpolation_fraction()) if _held > 0.0 else Vector2.ZERO
	for i in hangs.size():
		var from := hangs[i]
		var wind := Vector2(sin(_time * 1.1 + i * 1.9) * 9.0, sin(_time * 1.7 + i * 2.6) * 12.0)
		var to := from + reaches[i] + wind
		var held := smoothstep(0.0, 1.0, _held) if i == 0 else 0.0
		to = to.lerp(shoulder, held)
		for p in POINTS:
			var t := p / (POINTS - 1.0)
			_line[p] = from.lerp(to, t) + Vector2(0.0, SAG * 4.0 * t * (1.0 - t) + sin(t * 8.0 - _time * 3.4 + i * 2.0) * WAVES * t * (1.0 - held * t))
		draw_polyline(_line, TINT, 1.0)
