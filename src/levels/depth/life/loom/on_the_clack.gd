class_name OnTheClack
extends Node
## Its parent goes along with the loom: with every clack a wheel turns on by a tooth, a frame sinks or rises, one half of the warp comes forward, a sprite shows its next picture.

const CLOCK := &"loom_clock"

## radians it turns on
@export var turn := 0.0
## px to its other place and back
@export var travel := Vector2.ZERO
## radians to its other place and back
@export var rocks := 0.0
## brightness in its first place and in the other
@export var tones := Vector2.ONE
## seconds one step takes
@export var takes := 0.16

var _age := 0.0
var _away := false

@onready var _part: Node2D = get_parent()
@onready var _home := _part.position
@onready var _start_angle := _part.rotation
@onready var _angle := _start_angle


func _ready() -> void:
	set_process(false)
	add_to_group(LevelManager.RESETS)
	_part.modulate = Color(tones.x, tones.x, tones.x)
	var clock := get_tree().get_first_node_in_group(CLOCK)
	if clock is LoomBeat:
		(clock as LoomBeat).clacked.connect(_step)
	elif clock is WarpClock:
		(clock as WarpClock).swapped.connect(_step)


func _process(delta: float) -> void:
	_go_to(minf(_age + delta / takes, 1.0))
	set_process(_age < 1.0)


## the loom begins again with the same half of the warp
func reset() -> void:
	_away = false
	_angle = _start_angle
	_go_to(1.0)
	if _part is Sprite2D:
		(_part as Sprite2D).frame = 0
	set_process(false)


func _go_to(age: float) -> void:
	_age = age
	var along := ease(_age, 0.3)
	var place := along if _away else 1.0 - along
	_part.position = _home + travel * place
	_part.rotation = _angle + turn * (along - 1.0) + rocks * place
	var tone := lerpf(tones.x, tones.y, place)
	_part.modulate = Color(tone, tone, tone)


func _step(count: int) -> void:
	_away = count % 2 == 1
	_angle = fposmod(_angle + turn, TAU)
	_age = 0.0
	if _part is Sprite2D:
		var sprite := _part as Sprite2D
		sprite.frame = (sprite.frame + 1) % (sprite.vframes * sprite.hframes)
	set_process(true)
