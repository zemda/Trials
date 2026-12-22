class_name LoomBatten
extends Sprite2D
## The beam that waits over a strip and beats it tight when it is through.

signal beaten

## px over the strip it waits at
@export var wait := 34.0
## seconds down
@export var strike := 0.09
## strips it beats
@export var strikes := 3

var _rest := 0.0
var _spring := RigSpring.new(1.7, 0.7, 0.0)
var _down := 0.0
var _cloth: LoomCloth

@onready var _blow: AudioStreamPlayer2D = $Blow


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	_cloth = get_parent()
	_cloth.strip_done.connect(_on_strip_done)
	reset()


func reset() -> void:
	_down = 0.0
	_rest = _height(0)
	_spring.snap(_rest)
	position.y = _rest


func _physics_process(delta: float) -> void:
	if _down > 0.0:
		_down -= delta
		position.y = lerpf(_rest + wait, _spring.value, clampf(_down / strike, 0.0, 1.0) ** 2.0)
		if _down <= 0.0:
			_spring.snap(position.y)
			beaten.emit()
			_blow.play()
	else:
		_rest = _height(_cloth.done)
		position.y = _spring.step(_rest, delta)


func _on_strip_done(index: int) -> void:
	if index < strikes:
		_rest = _height(index)
		_down = strike


func _height(k: int) -> float:
	return _cloth.corner().y + _cloth.extent().y - (_cloth.hem + (k + 1) * _cloth.strip) * _cloth.cell - wait
