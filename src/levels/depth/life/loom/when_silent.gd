class_name WhenSilent
extends Node
## Its parent once the loom is spent: a frame drops and hangs askew, a wheel runs back, light goes, lint comes down.

## seconds after the loom has stopped
@export var after := 0.2
@export var drops := Vector2.ZERO
## radians
@export var tilts := 0.0
## brightness that is left
@export var dims := 1.0
@export var hz := 1.3
@export_range(0.0, 1.0) var damping := 0.2

var _wait := 0.0
var _home := Vector2.ZERO
var _angle := 0.0
var _swing: RigSpring

@onready var _part: Node2D = get_parent()


func _ready() -> void:
	set_process(false)
	_swing = RigSpring.new(hz, damping)
	var beat := get_tree().get_first_node_in_group(OnTheClack.CLOCK) as LoomBeat
	if beat == null:
		return
	beat.fell_silent.connect(_on_silent)
	if beat.is_spent:
		_on_silent()


func _on_silent() -> void:
	_wait = after
	set_process(true)


func _process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_let_go()
		return
	var along := _swing.step(1.0, delta)
	_part.position = _home + drops * along
	_part.rotation = _angle + tilts * along
	var tone := lerpf(1.0, dims, clampf(along, 0.0, 1.0))
	_part.self_modulate = Color(tone, tone, tone)
	set_process(_swing.velocity != 0.0)


func _let_go() -> void:
	_home = _part.position
	_angle = _part.rotation
	if _part is CPUParticles2D:
		(_part as CPUParticles2D).emitting = true
