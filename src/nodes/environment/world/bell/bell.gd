class_name Bell
extends Area2D

signal struck
signal rang
## it was not heard
signal muffled

const PUSH := 5.2
const DULL := 1.4
# radians, speed
const WIND := Vector2(0.035, 1.1)
const DIM := Color(0.75, 0.75, 0.75)
const LIT := Color(1.9, 1.9, 1.9)
const ASLEEP := Color(0.42, 0.48, 0.56)
const WAKING := 4.0
const STRUCK := Color(7.0, 7.0, 7.0)
const STRUCK_TIME := 1.0

## calls houses over from the row behind
@export var deep := false
## only houses of this emblem hear it
@export var emblem: Emblem
@export_range(64.0, 1600.0, 16.0) var reach := 640.0
## x of two masts for its rope, a post when 0
@export var masts := Vector2.ZERO
## px over the ground, 0 hangs from something of its own
@export var hangs := 88.0
## its post stands on its right
@export var post_right := false
## px he has to be near for its emblem to light up, 0 it always does
@export var wakes := 0.0
## only the first stroke is heard until he is back, the others are dull
@export var once := false

var _swing := RigSpring.new(0.85, 0.07)
var _tongue := RigSpring.new(1.3, 0.1)
var _time := 0.0
var _awake := 1.0
var _white := 0.0
var _spent := false

@onready var _wave: BellWave = $Wave
@onready var _line: BellLine = $Line
@onready var _body: Node2D = $Body
@onready var _clapper: Node2D = $Body/Clapper
@onready var _slit: CanvasItem = $Body/Slit
@onready var _mark: Sprite2D = $Body/Emblem


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	_line.masts = masts
	_line.feet = hangs
	_line.scale.x = -1.0 if post_right else 1.0
	if emblem != null:
		_mark.texture = emblem.art
	if wakes > 0.0:
		_awake = 0.0
		_show_mark()
	rang.connect(_flash)
	if _sleeps_unseen():
		var sight: VisibleOnScreenNotifier2D = $Sight
		set_physics_process(false)
		sight.screen_entered.connect(set_physics_process.bind(true))
		sight.screen_exited.connect(set_physics_process.bind(false))
	set_aim(HookPoint.Aim.NONE)


func _sleeps_unseen() -> bool:
	return true


func reset() -> void:
	_spent = false


func _physics_process(delta: float) -> void:
	_time += delta
	_swing.step(sin(_time * WIND.y) * WIND.x, delta)
	_tongue.step(-_swing.value, delta)
	_body.rotation = _swing.value
	_clapper.rotation = _tongue.value
	if wakes > 0.0:
		_wake(delta)
	if _white > 0.0:
		_white = maxf(_white - delta / STRUCK_TIME, 0.0)
		_show_mark()


func _wake(delta: float) -> void:
	var player := GameManager.get_player()
	var near := player != null and player.global_position.distance_to(global_position) < wakes
	var awake := move_toward(_awake, float(near), WAKING * delta)
	if awake != _awake:
		_awake = awake
		_show_mark()


func _flash() -> void:
	_white = float(is_physics_processing())


func _show_mark() -> void:
	_mark.modulate = ASLEEP.lerp(Color.WHITE, _awake).lerp(STRUCK, _white * _white)


func hit_by_hook() -> void:
	if _spent:
		_push(DULL)
		muffled.emit()
		return
	_spent = once
	_push(PUSH)
	_wave.ring(reach, deep, emblem)
	rang.emit()
	struck.emit()


func ring() -> void:
	_swing.velocity += PUSH
	_wave.ring(reach, deep, emblem)
	rang.emit()


func _push(hard: float) -> void:
	var player := GameManager.get_player()
	_swing.velocity += hard * (-1.0 if player != null and player.global_position.x < global_position.x else 1.0)


func set_aim(state: HookPoint.Aim, _spot := Vector2.ZERO) -> void:
	_slit.modulate = LIT if state == HookPoint.Aim.LOCKED else DIM
