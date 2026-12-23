class_name BeamCrack
extends Node2D
## Where the beam gives way. It works a little under everybody who comes down on it.

signal worked

const SHUT := 0
const OPEN := 1

@export var beam: StringBeam
## s it stands open
@export var gapes := 0.35
## s he has to stand still until it works by itself, once
@export var tires := 6.0

@onready var _crack: Sprite2D = $Crack
@onready var _dust: CPUParticles2D = $Dust

var _player: Player
var _left := 0.0
var _still := 0.0
var _has_tired := false


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	_player = GameManager.get_player()
	_player.landed.connect(_on_landed)
	beam.split.connect(hide.unbind(1))


func reset() -> void:
	show()
	_left = 0.0
	_still = 0.0
	_has_tired = false
	_crack.frame = SHUT


func _physics_process(delta: float) -> void:
	_left -= delta
	_crack.frame = OPEN if _left > 0.0 else SHUT
	if _has_tired or not visible:
		return
	_still = _still + delta if _player.is_on_floor() and _player.velocity.is_zero_approx() and _is_on_beam() else 0.0
	if _still >= tires:
		_has_tired = true
		_work()


func _on_landed(_speed: float) -> void:
	if visible and _is_on_beam():
		_work()


func _is_on_beam() -> bool:
	return beam.holds(_player.global_position)


func _work() -> void:
	_left = gapes
	_dust.restart()
	worked.emit()
