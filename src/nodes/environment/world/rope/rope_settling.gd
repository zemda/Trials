class_name RopeSettling
extends RefCounted

const LONGEST := 4  # times a rope needs to fall asleep

static var _kinds: Dictionary[Array, WeakRef] = {}

var _chain: LongRopeChain
var _ticks: Array[Tick] = []
var _job := BackgroundJob.new()


class Tick:
	var swung: PackedVector2Array
	var previous: PackedVector2Array
	var tightened: PackedVector2Array


static func of(chain: LongRopeChain, start: PackedVector2Array) -> RopeSettling:
	var kind := [start.to_byte_array(), chain.gravity_step, chain.delta, chain.damping]
	var found: WeakRef = _kinds.get(kind)
	if found != null and found.get_ref() != null:
		return found.get_ref()
	for other: Array in _kinds.keys():
		if _kinds[other].get_ref() == null:
			_kinds.erase(other)
	var settling := RopeSettling.new()
	settling._chain = chain
	var still_ticks := roundi(RopeSolver.SLEEP_TIME * Engine.physics_ticks_per_second)
	settling._job.start(_work_out.bind(chain, start.duplicate(), still_ticks), true)
	_kinds[kind] = weakref(settling)
	return settling


func fits(chain: LongRopeChain) -> bool:
	return chain.delta == _chain.delta and chain.damping == _chain.damping


# null once the rope sleeps
func tick(index: int) -> Tick:
	if _ticks.is_empty():
		_ticks = _job.finish()
	return _ticks[index] if index < _ticks.size() else null


static func _work_out(chain: LongRopeChain, local: PackedVector2Array, still_ticks: int) -> Array[Tick]:
	var ticks: Array[Tick] = []
	var previous := local.duplicate()
	var still := 0
	while still < still_ticks and ticks.size() < still_ticks * LONGEST:
		var start := local.duplicate()
		chain.swing(local, previous, start, start, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)
		var made := Tick.new()
		made.swung = local.duplicate()
		made.previous = previous.duplicate()
		chain.tighten(local, Vector2.ZERO)
		made.tightened = local.duplicate()
		ticks.append(made)
		var moved := LongRopeChain.fastest_move(local, previous, chain.substeps)
		still = still + 1 if moved < RopeSolver.SLEEP_SPEED * chain.delta else 0
	return ticks
