class_name WhenSilent
extends Node
## Its parent once the loom is spent: a frame drops and hangs askew, a wheel runs back, light goes, lint comes down.

## seconds after the loom has stopped
@export var after := 0.2
@export var drops := Vector2.ZERO
## radians
@export var tilts := 0.0
## `tilts` is where it comes to rest, wherever it was
@export var settles := false
## brightness that is left
@export var dims := 1.0
@export var hz := 1.3
@export_range(0.0, 1.0) var damping := 0.2
## key of the map's sound kit, heard when it gets there
@export var lands_with := &""

var _wait := 0.0
var _is_loose := false
var _has_landed := false
var _cue: SoundCue
var _home := Vector2.ZERO
var _angle := 0.0
var _swing: RigSpring

@onready var _part: Node2D = get_parent()


func _ready() -> void:
	set_process(false)
	_swing = RigSpring.new(hz, damping)
	if lands_with != &"":
		_cue = SoundCue.new()
		_cue.reach = 900.0
		add_child(_cue)
	var clock := get_tree().get_first_node_in_group(OnTheClack.CLOCK)
	if clock is LoomBeat:
		(clock as LoomBeat).fell_silent.connect(_on_silent)
		if (clock as LoomBeat).is_spent:
			_on_silent()
	elif clock is WarpClock:
		(clock as WarpClock).fell_silent.connect(_on_silent)
		(clock as WarpClock).woke.connect(_take_back)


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
	_part.rotation = lerpf(_angle, tilts, along) if settles else _angle + tilts * along
	var tone := lerpf(1.0, dims, clampf(along, 0.0, 1.0))
	_part.self_modulate = Color(tone, tone, tone)
	if not _has_landed and along >= 1.0:
		_has_landed = true
		if _cue != null:
			_cue.say_at(_part.global_position, lands_with)
	set_process(_swing.velocity != 0.0)


func _let_go() -> void:
	_is_loose = true
	_has_landed = false
	_home = _part.position
	_angle = _part.rotation
	if settles:
		_angle = tilts + angle_difference(tilts, _angle)
	if _part is CPUParticles2D:
		(_part as CPUParticles2D).emitting = true


func _take_back() -> void:
	set_process(false)
	_wait = 0.0
	if not _is_loose:
		return
	_is_loose = false
	_swing = RigSpring.new(hz, damping)
	_part.position = _home
	_part.rotation = _angle
	_part.self_modulate = Color.WHITE
	if _part is CPUParticles2D:
		(_part as CPUParticles2D).emitting = false
