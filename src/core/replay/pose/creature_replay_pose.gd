class_name CreatureReplayPose
extends ReplayPose

enum { STATE, PROGRESS, LOOK_X, LOOK_Y, FIELDS }

const SHARES := 1000.0
const KIND_BITS := 3
const STATE_BITS := 19
const GAP := 30.0
const LOOSE := 1.2

var _live: CreatureView
var _root: Node2D
var _copy: CreatureView
var _part: RecordingPart
var _track: RecordedTrack
var _at := 0.0
var _time := -INF


func _init(live: CreatureView) -> void:
	_live = live


func stride() -> int:
	return FIELDS


func write(row: PackedInt32Array, at: int, names: NameTable) -> void:
	var now := _live.report()
	var look := now.look if now.noticed else Vector2.ZERO
	row[at + STATE] = names.number_of(now.state) << STATE_BITS | now.kind << KIND_BITS | int(now.ridden) << 2 | int(now.noticed) << 1 | int(now.on_floor)
	row[at + PROGRESS] = roundi(now.progress * SHARES)
	row[at + LOOK_X] = roundi(look.x)
	row[at + LOOK_Y] = roundi(look.y)


func build_copy(root: Node2D) -> void:
	_root = root
	_copy = _live.twin()
	root.add_child(_copy)


func play(part: RecordingPart, track: RecordedTrack, at: float) -> bool:
	_part = part
	_track = track
	_at = at
	if _copy.skin == null:
		_copy.live_in(CreatureSkin.for_ghost(_root))
		_copy.get_tree().physics_frame.connect(_tick)
	_copy.skin.self_modulate = _root.modulate
	return true


func _tick() -> void:
	var delta := 1.0 / Engine.physics_ticks_per_second
	var time := _part.start + (_track.first + _at) * _part.interval
	var behind := (time - _time) / delta
	if absf(behind) > GAP:
		_time = time - delta
		behind = 1.0
		_copy.rest()
	for i in (1 if absf(behind - 1.0) < LOOSE else roundi(behind)):
		_time += delta
		_step(clampf(_at - (time - _time) / _part.interval, 0.0, _track.size() - 1), delta)


func _step(at: float, delta: float) -> void:
	var row := int(at)
	var from := row * _track.columns + RecordedTrack.POSE
	var state := _track.rows[from + STATE]
	var now := _copy.now
	now.place = _track.place_between(at)
	now.facing = -1.0 if _track.is_flipped_at(row) else 1.0
	now.angle = _track.turn_at(row)
	now.state = _part.names.name_of(state >> STATE_BITS)
	now.kind = (state >> KIND_BITS) & 0xFFFF
	now.ridden = state & 4 != 0
	now.noticed = state & 2 != 0
	now.on_floor = state & 1 != 0
	now.progress = _track.rows[from + PROGRESS] / SHARES
	now.look = Vector2(_track.rows[from + LOOK_X], _track.rows[from + LOOK_Y])
	_copy.step(delta)
