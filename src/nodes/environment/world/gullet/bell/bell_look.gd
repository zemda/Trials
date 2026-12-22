class_name BellLook
extends Node2D
## the bell as one sees it: the same way up in both halls, it shakes after a blow and while it slides

const TILT := 0.07
const HOP := 3.0
const QUICK := 34.0
const CALMS := 3.2
const SLIDES := 0.35

var _shaken := 0.0
var _clock := 0.0
var _slides := false

@onready var _body: Sprite2D = $Body
@onready var _dust: CPUParticles2D = $Dust


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	set_process(false)


func reset() -> void:
	_shaken = 0.0
	slide(false)
	stand_up()


func stand_up(_map := Transform2D.IDENTITY) -> void:
	scale.y = -1.0 if TurningHalls.of(self).mirror.is_copy(global_position) else 1.0


func shake(_at: Vector2) -> void:
	_shaken = 1.0
	set_process(true)


func slide(on: bool) -> void:
	_slides = on
	_dust.emitting = on
	set_process(true)


func _process(delta: float) -> void:
	_clock += delta
	_shaken = maxf(_shaken * exp(-CALMS * delta), SLIDES if _slides else 0.0)
	_body.rotation = sin(_clock * QUICK) * TILT * _shaken
	_body.position.y = -absf(sin(_clock * QUICK * 0.5)) * HOP * _shaken
	if _shaken < 0.02:
		_body.rotation = 0.0
		_body.position.y = 0.0
		set_process(false)
