class_name LastString
extends Node2D
## The light goes out and stays out. Strings begin to glow, down to each of his old selves, and one in his own back that lifts him.

## it is dark from now on
signal fell
signal pulled
signal lifted
## a step in the dark, something in his back gives
signal creaked

## it does not go at full speed from the start
const LIFT_GAIN := 1.0 / 0.7
## px of a step
const STEP := 30.0

## without one it begins wherever he stands in the place
@export var stage: TakeStage
## where the light goes out once the scene is played
@export var place := Rect2(0.0, -24.0, 64.0, 24.0)
## seconds: he walks in the dark, they come out of it, he finds out about his own
@export var dark_for := 2.0
@export var comes_in := 1.6
@export var shows_for := 3.0
## it lifts him that long and that far, without his keys
@export var lifts_for := 1.0
@export var lifts := 224.0
@export var light: LightsOut
@export var own: BackString
## his old selves, they lie where they are put
@export var selves: Array[PuppetFigure] = []
## px their strings have given way
@export var sags := 13.0
## the music is gone with the light
@export var music: MusicLead

var _time := -1.0
var _places := PackedVector2Array()
var _walked := 0.0

@onready var _player := GameManager.get_player()


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)


func _ready() -> void:
	for figure in selves:
		# they are top level by now, their place is still one in here
		_places.append(to_global(figure.position))
	if stage != null:
		stage.began.connect(reset)
	light.open()
	reset()


func _physics_process(delta: float) -> void:
	if _time < 0.0:
		if (stage == null or stage.is_played) and _stands_here():
			_begin()
		return
	var pulls_at := dark_for + comes_in + shows_for
	var was := _time
	_time += delta
	_creak(delta)
	_shine(smoothstep(dark_for, dark_for + comes_in, _time))
	for i in selves.size():
		selves[i].pull(_places[i] + selves[i].hangs_from + Vector2(0.0, sags))
	if was < pulls_at and _time >= pulls_at:
		own.pluck()
		_player.carry(Vector2.ZERO)
		pulled.emit()
	elif _player.is_carried and was >= pulls_at:
		_lift((_time - pulls_at) / lifts_for)
	elif _time > pulls_at and _stands_here():
		# he fell back, it takes him again
		_time = dark_for + comes_in


func reset() -> void:
	_time = -1.0
	music.silent = false
	light.rise()
	for figure in selves:
		figure.visible = false
	own.visible = false
	own.process_mode = PROCESS_MODE_DISABLED


func _stands_here() -> bool:
	return _player.is_on_floor() and place.has_point(to_local(_player.global_position))


func _begin() -> void:
	_time = 0.0
	_walked = 0.0
	music.silent = true
	light.fall()
	fell.emit()
	own.process_mode = PROCESS_MODE_INHERIT
	for i in selves.size():
		selves[i].hang(_places[i])
	own.restart()
	_shine(0.0)


func _creak(delta: float) -> void:
	if not _player.is_on_floor():
		return
	_walked += absf(_player.velocity.x) * delta
	if _walked >= STEP:
		_walked -= STEP
		creaked.emit()


## first it only tightens
func _lift(part: float) -> void:
	_player.velocity = Vector2(0.0, -LIFT_GAIN * lifts / lifts_for * smoothstep(0.1, 0.5, part))
	if part >= 1.0:
		_player.launch(_player.velocity)
		lifted.emit()


func _shine(glow: float) -> void:
	own.modulate.a = glow
	for figure in selves:
		figure.modulate.a = glow
