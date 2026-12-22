class_name GhostRecorder
extends Node

signal part_closed(part: RecordingPart)

const SAMPLE_RATE := 30.0
const PART_SAMPLES := 450
## a part starts before the last one ends, a figure steps back that far
const OVERLAP := 3

var _open: PartRecorder
var _next: PartRecorder
var _ticks_per_sample := maxi(roundi(Engine.physics_ticks_per_second / SAMPLE_RATE), 1)
var _ticks := 0
var _clock := -1.0


func setup(player: Player, level: Node = null) -> void:
	_open = PartRecorder.new(player, level)
	_next = PartRecorder.new(player, level)


func _physics_process(delta: float) -> void:
	var time := GameManager.get_level_time()
	if time == _clock:
		return
	if absf(time - _clock - delta) > delta * 0.5:
		close_part()
		_ticks = 0
	_clock = time
	if _ticks == 0:
		_sample(time, delta * _ticks_per_sample)
	_ticks = (_ticks + 1) % _ticks_per_sample


func close_part() -> void:
	_next.take()
	_hand_over()


func _sample(time: float, interval: float) -> void:
	if _open.part == null:
		_open.begin(time, interval)
	elif _open.part.samples == PART_SAMPLES - OVERLAP:
		_next.begin(time, interval)
	_open.sample()
	if _next.part != null:
		_next.sample()
	if _open.part.samples == PART_SAMPLES:
		_hand_over()


func _hand_over() -> void:
	var full := _open.take()
	var next := _open
	_open = _next
	_next = next
	if full != null:
		part_closed.emit(full)
