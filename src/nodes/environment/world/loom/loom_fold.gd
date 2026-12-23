class_name LoomFold
extends Node2D
## The end of the last picture: behind him stand eight thin lines, the cloth comes over him from the left and rolls him up, he wakes in the next act.

## seconds from the last row until the cloth comes
@export var stands := 1.3
@export var comes_in := 0.7
## px it rolls on with him inside, and how long
@export var rolls := 88.0
@export var roll_time := 0.5
@export var back := Color(0.15, 0.13, 0.18)
@export var thread := Color(0.92, 0.9, 0.84)

var _time := 0.0
var _edge := 0.0
var _has_him := false
var _player: Player

@onready var _cloth: LoomCloth = owner
@onready var _lines: LoomEightLines = $"../Web/Sunk/EightLines"
@onready var _next_act: Threshold = $NextAct
@onready var _turns: SoundLoop = $"../Turns"


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	_player = GameManager.get_player()
	($"../Roller" as LoomRoller).ended.connect(set_physics_process.bind(true))
	reset()


func reset() -> void:
	_time = 0.0
	_has_him = false
	_edge = 0.0
	_lines.rise(0.0)
	set_physics_process(false)
	queue_redraw()


func _physics_process(delta: float) -> void:
	_time += delta
	var him := to_local(_player.global_position).x
	if _time < stands:
		_lines.position = _lines.get_parent().to_local(_player.global_position)
		_lines.rise(_time / stands)
		return
	queue_redraw()
	_turns.stir()
	var share := (_time - stands) / comes_in
	if share < 1.0:
		_edge = (him + 24.0) * share * share
		return
	if not _has_him:
		_has_him = true
		_player.carry(Vector2.ZERO)
	var step := rolls * delta / roll_time
	_edge += step
	_player.global_position.x += step
	if _time > stands + comes_in + roll_time:
		set_physics_process(false)
		_next_act.take()


func _draw() -> void:
	if _edge <= 0.0:
		return
	var tall := _cloth.extent().y + _cloth.head * LoomCloth.TILE
	var top := -_cloth.head * LoomCloth.TILE
	draw_rect(Rect2(0.0, top, _edge, tall), back)
	for i in int(_edge / 7.0):
		draw_line(Vector2(i * 7.0, top), Vector2(i * 7.0, top + tall), back.lightened(0.07), 1.0)
	# the round of the roll
	for i in 6:
		draw_rect(Rect2(_edge - 30.0 + i * 5.0, top, 5.0, tall), back.lightened(0.05 + 0.3 * sin(PI * (i + 0.5) / 6.0)))
	draw_rect(Rect2(_edge - 2.0, top, 3.0, tall), thread)
