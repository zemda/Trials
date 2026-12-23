class_name ShuttleBox
extends Node2D
## Where a shuttle lies. Its lamp goes on and its stick is drawn back before one flies, it gives when one comes home.

@export var shuttle: Shuttle
@export var is_far := false

@export_group("Look")
## radians the stick is drawn back, and swings over when it has struck
@export var drawn := 0.6
@export var struck := 0.62
## seconds it stays over
@export var stays := 0.12
## px a second one that comes home pushes it with
@export var pushed := 120.0
## strength of the light, and what is left of it after a second
@export var shines := 0.9
@export var fades := 0.004

var _out := 1.0
var _home := 0.0
var _over := 0.0
var _goal := 0.0
var _swing := RigSpring.new(3.2, 0.42)
var _push := RigSpring.new(5.0, 0.3)

@onready var _body: Sprite2D = $Body
@onready var _stick: Sprite2D = $Stick
@onready var _lamp: Sprite2D = $Lamp
@onready var _glow: Sprite2D = $Glow


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	_out = signf(shuttle.reach) * (1.0 if is_far else -1.0)
	position.x = shuttle.reach * Shuttle.TILE if is_far else 0.0
	_body.frame = int(_out > 0.0)
	for part: Node2D in [$Dark, _body, _stick, _lamp, _glow]:
		part.position.x *= -_out
	_home = _body.position.x
	shuttle.warned.connect(_on_warned)
	shuttle.shot.connect(_on_shot)
	shuttle.landed.connect(_on_landed)
	shuttle.called_off.connect(reset)
	reset()


func reset() -> void:
	_goal = 0.0
	_over = 0.0
	_swing.snap(0.0)
	_push.snap(0.0)
	_light(false)
	_glow.modulate.a = 0.0
	_show()
	set_process(false)


func _process(delta: float) -> void:
	if _over > 0.0:
		_over -= delta
		if _over <= 0.0:
			_goal = 0.0
	_swing.step(_goal, delta)
	_push.step(0.0, delta)
	if _lamp.frame == 0:
		_glow.modulate.a *= pow(fades, delta)
	_show()
	if _goal == 0.0 and _swing.value == 0.0 and _push.value == 0.0 and _glow.modulate.a < 0.01:
		_glow.modulate.a = 0.0
		set_process(false)


func _show() -> void:
	_stick.rotation = _swing.value * _out
	_body.position.x = _home + _push.value * _out


func _light(on: bool) -> void:
	_lamp.frame = int(on)
	if on:
		_glow.modulate.a = shines


func _on_warned(from_far: bool) -> void:
	if from_far != is_far:
		return
	_light(true)
	_goal = drawn
	set_process(true)


func _on_shot(from_far: bool) -> void:
	if from_far != is_far:
		return
	_light(false)
	_goal = -struck
	_swing.velocity = -40.0
	_over = stays
	set_process(true)


func _on_landed(from_far: bool) -> void:
	if from_far == is_far:
		return
	_push.velocity = pushed
	set_process(true)
