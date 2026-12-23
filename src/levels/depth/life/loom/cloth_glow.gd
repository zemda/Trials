class_name ClothGlow
extends Node2D
## What the cloth lights round it, more of it with every strip.

@export var hours: HallHours
## what of it grows
@export var grows := ^"self_modulate:a"
## with the bare warp, and with a whole cloth
@export var span := Vector2(0.0, 1.0)
## strips of a whole cloth
@export var strips := 3.0
## seconds for a whole cloth
@export var takes := 1.2

var _glow := 0.0
var _woven := 0.0


func _ready() -> void:
	hours.wove.connect(_on_wove)
	_shine()


func _process(delta: float) -> void:
	_glow = move_toward(_glow, _woven, delta / takes)
	_shine()


func _shine() -> void:
	var value := lerpf(span.x, span.y, _glow)
	set_indexed(grows, value)
	visible = value > 0.0
	set_process(_glow != _woven)


func _on_wove(count: int) -> void:
	_woven = minf(count / strips, 1.0)
	set_process(true)
