class_name HeartClock
extends Heartbeat
## it beats on its own at the same places of every bar, his key works beside it

## by itself
signal struck
## NEAR s before that
signal nears

const NEAR := 0.5

## s
@export var bar := 4.0
## s into the bar
@export var beats := PackedFloat32Array([0.0, 1.0, 2.5])

var _tick := 0
var _bar_ticks := 1
var _near_ticks := 0
var _at := PackedInt32Array()
## the age of the beat before the last, a muscle stays turned as long as either says so
var _before := INF


func _enter_tree() -> void:
	super()
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	super()
	var tps := Engine.physics_ticks_per_second
	_bar_ticks = maxi(roundi(bar * tps), 1)
	_near_ticks = roundi(NEAR * tps)
	for at in beats:
		_at.append(roundi(at * tps) % _bar_ticks)


func _physics_process(delta: float) -> void:
	_before += delta
	super(delta)
	if _tick in _at:
		_beat()
		struck.emit()
	if (_tick + _near_ticks) % _bar_ticks in _at:
		nears.emit()
	_tick = (_tick + 1) % _bar_ticks


func place_in_bar() -> float:
	return float(_tick) / Engine.physics_ticks_per_second


func until_beat() -> float:
	var ticks := _bar_ticks
	for at in _at:
		ticks = mini(ticks, posmod(at - _tick, _bar_ticks))
	return float(ticks) / Engine.physics_ticks_per_second


func is_tense(from := TENSE, to := SLACK) -> bool:
	return super(from, to) or (_before >= from and _before < to)


func reset() -> void:
	super()
	_tick = 0
	_before = INF


func _beat() -> void:
	_before = age
	super()
