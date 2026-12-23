class_name BiteMark
extends Node2D
## The shadow of what comes down there, it fills to its rim until it does.

const FILLED := &"filled"
const WARDS := &"wards"

var _takes := 0.0
var _runs := 0.0
var _is_lit := false

@onready var _shade: Sprite2D = $Shade
@onready var _dust: CPUParticles2D = $Dust
@onready var _burst: CPUParticles2D = $Burst
@onready var _aims: SoundFuse = $Aims
@onready var _sound: SoundCue = $Sound


func _ready() -> void:
	set_physics_process(false)


## for so many s, 0 takes it away
func show_at(at: Vector2, takes: float) -> void:
	_takes = takes
	_runs = 0.0
	visible = takes > 0.0
	light(false)
	_dust.emitting = takes > 0.0
	set_process(takes > 0.0)
	set_physics_process(takes > 0.0)
	if takes > 0.0:
		global_position = at


## its rim says that the ward works now
func light(on: bool) -> void:
	if on != _is_lit:
		_is_lit = on
		_shade.set_instance_shader_parameter(WARDS, 1.0 if on else 0.0)


func hit() -> void:
	_burst.global_position = global_position
	_burst.restart()
	bang()


func bang() -> void:
	_sound.say_at(global_position, &"strike")


func _physics_process(delta: float) -> void:
	_runs = minf(_runs + delta, _takes)
	_aims.burn(_runs / _takes, _takes)


func _process(_delta: float) -> void:
	_shade.set_instance_shader_parameter(FILLED, _runs / _takes)
