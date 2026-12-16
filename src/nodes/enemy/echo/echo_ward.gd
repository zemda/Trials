class_name EchoWard
extends Node2D
## Passing it ends the echoes of shrines with the same tag: each one walks on to this spot and dissolves here.

const TRIGGER := Rect2(-8.0, -96.0, 16.0, 96.0)
const GLOW_TIME := 0.5

## Ends the echoes of shrines with this tag.
@export var tag: String = ""

var _glow := 0.0

@onready var _rune: Sprite2D = $Rune


func _ready() -> void:
	add_to_group(&"echo_wards")
	EchoDirector.of(self).add_ward(self)
	_rune.modulate.a = 0.0


func _process(delta: float) -> void:
	if _glow <= 0.0:
		set_process(false)
		return
	_glow = maxf(_glow - delta / GLOW_TIME, 0.0)
	_rune.modulate.a = _glow


func trigger_rect() -> Rect2:
	return Rect2(global_position + TRIGGER.position, TRIGGER.size)


func flare() -> void:
	_glow = 1.0
	_rune.modulate.a = 1.0
	set_process(true)
