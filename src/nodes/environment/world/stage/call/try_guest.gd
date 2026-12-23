class_name TryGuest
extends Node2D
## One who fell in an act. He walks from the wings into a light of his own, where a piece of that act stands, and bows.

@export_file("*.tscn") var act: String
## px beside its light
@export var comes_from := -300.0
@export var walks := 170.0
## how much of him one sees outside of the light
@export var in_the_dark := Color(0.3, 0.29, 0.32)
@export var wood: Material
@export var light: CanvasItem

const REACH := 34.0
const LIGHTS_UP := 0.35
const STRINGS_SEEN := 0.3
const FLOOR := RigStateCodec.BIT_FLOOR

var _puppet: TryPuppet
var _waits := 0.0
var _time := 0.0
var _glow := 0.0


func _ready() -> void:
	put_away()


func come(room: SubViewport, after: float, nth: int) -> void:
	visible = true
	light.modulate.a = 0.0
	_waits = after
	_time = 0.0
	_glow = 0.0
	_puppet = TryPuppet.new()
	add_child(_puppet)
	_puppet.act_in(room, _walk(), nth)
	_puppet.waits = after
	_puppet.strings_seen = STRINGS_SEEN
	_puppet.material = wood
	_puppet.modulate = in_the_dark
	_puppet.ceiling = -900.0
	_puppet.visible = false


func put_away() -> void:
	visible = false
	if _puppet != null:
		_puppet.queue_free()
		_puppet = null


func arrives_at() -> float:
	return _puppet.ends_at()


## seen 0 to 1 is how much of its light is left
func act_on(delta: float, bow: float, seen: float) -> void:
	_time += delta
	if _time < _waits:
		return
	_puppet.visible = true
	if _puppet.hangs():
		_puppet.thank(1.0, bow)
	else:
		_puppet.act(_time, delta)
		if _time >= _puppet.ends_at():
			_puppet.hang()
	_glow = move_toward(_glow, 1.0, delta / LIGHTS_UP)
	light.modulate.a = _glow * seen
	modulate.a = seen


func _process(_delta: float) -> void:
	if _puppet == null or not _puppet.visible:
		return
	_puppet.show_at(Engine.get_physics_interpolation_fraction())
	_puppet.modulate = in_the_dark.lerp(Color.WHITE, smoothstep(REACH, REACH * 0.3, absf(_puppet.position.x)))


func _walk() -> RecordedPlayer:
	var track := RecordedPlayer.new()
	var steps := ceili(absf(comes_from) / walks * GhostRecorder.SAMPLE_RATE)
	var stops := ceili(GhostRecorder.SAMPLE_RATE * 0.3)
	var steers := 1 if comes_from > 0.0 else 2
	for step in steps + stops:
		var is_there := step >= steps
		var state := FLOOR | (0 if is_there else steers << FigureState.STEERS)
		var looks := 0 if comes_from < 0.0 else FigureState.WAYS / 2
		state |= looks << FigureState.LOOKS
		track.rows.append_array([
			roundi(comes_from * maxf(1.0 - float(step) / steps, 0.0) * track.grain), 0,
			RecordedTrack.SHOWN | (RecordedTrack.FLIPPED if comes_from > 0.0 else 0), 0])
		for bits in RecordedPlayer.FIGURE_BITS:
			track.rows.append(state & ((1 << bits) - 1))
			state >>= bits
	return track
