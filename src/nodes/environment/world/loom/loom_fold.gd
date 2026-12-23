class_name LoomFold
extends Node2D
## The end of the last picture: behind him stand eight thin lines, the cloth comes over him from the left and rolls him up, he wakes in the next act.

## seconds from the last row until the cloth comes
@export var stands := 1.3
@export var comes_in := 0.7
## px from the left end of the cloth it rolls on to with him inside, how far at least, and px/s
@export var rolls_to := 400.0
@export var rolls := 88.0
@export var roll_speed := 280.0

var _time := 0.0
var _edge := 0.0
var _goal := INF
var _has_him := false
var _player: Player

@onready var _sheet: Control = $Sheet
@onready var _roll: Sprite2D = $Roll
@onready var _cue: SoundCue = $Cue
@onready var _lines: LoomEightLines = $"../Web/Sunk/EightLines"
@onready var _music: MusicLead = $Music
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
	_hush(false)
	_lay(0.0)
	_lines.rise(0.0)
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	if _time == 0.0:
		_cue.say_at(_player.global_position, &"leg_up", 0.6)
	_time += delta
	var him := to_local(_player.global_position).x
	if _time < stands:
		_lines.position = _lines.get_parent().to_local(_player.global_position)
		_lines.rise(_time / stands)
		return
	_turns.stir()
	if _edge == 0.0:
		_cue.say_at(_player.global_position, &"flap")
	var share := (_time - stands) / comes_in
	if share < 1.0:
		_lay((him + 24.0) * share * share)
		return
	if not _has_him:
		_has_him = true
		_goal = maxf(rolls_to, _edge + rolls)
		_player.carry(Vector2.ZERO)
		_cue.say_at(_player.global_position, &"roll_up")
	var step := minf(roll_speed * delta, _goal - _edge)
	_lay(_edge + step)
	_player.global_position.x += step
	if _edge >= _goal:
		set_physics_process(false)
		_hush(true)
		_next_act.take()


func _hush(to: bool) -> void:
	_music.silent = to
	var sound := LevelSound.of(self)
	if sound != null:
		sound.hushed = to


## as far as here the cloth has come
func _lay(edge: float) -> void:
	_edge = edge
	_sheet.visible = edge > 0.0
	_roll.visible = edge > 0.0
	_sheet.size.x = edge
	_roll.position.x = edge
