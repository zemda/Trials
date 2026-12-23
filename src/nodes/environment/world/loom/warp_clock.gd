class_name WarpClock
extends PhaseController
## the clack of the loom: warp fields, shuttles and iron frames go by it, after a death it starts from the beginning

signal fell_silent
## after a death a silenced loom beats again
signal woke

## seconds from clack to clack
@export var beat := 1.25

## clacks since the level or the last death
var beats := 0

var _kept_active := true

@onready var _voice := get_node_or_null(^"Voice") as LoomVoice


func _init() -> void:
	super()
	add_to_group(OnTheClack.CLOCK)
	mode = Mode.BEAT
	warn_ticks = 0
	swapped.connect(_count_clack)


func _ready() -> void:
	_kept_active = active
	_count_beat()
	super()


func _physics_process(delta: float) -> void:
	_count_beat()
	super(delta)
	if _voice != null:
		_voice.run((beats * beat_ticks + beat_phase) / float(Engine.physics_ticks_per_second) if active else -1.0, delta)


func register(block: PhaseBlock) -> void:
	super(block)
	if block is WarpField:
		(block as WarpField).clock = self


func seconds_to_clack() -> float:
	return ticks_to_swap() / float(Engine.physics_ticks_per_second)


func reset() -> void:
	beats = 0
	var wakes := _kept_active and not active
	active = _kept_active
	super()
	if wakes:
		woke.emit()


func fall_silent() -> void:
	active = false
	fell_silent.emit()


# the warp always begins with the same half, only a silenced one stays silent
func keep() -> void:
	_kept_active = active


func _count_clack(_group: int) -> void:
	beats += 1
	if _voice != null:
		_voice.strike(beats % 2)


func _count_beat() -> void:
	beat_ticks = roundi(beat * Engine.physics_ticks_per_second)
