class_name SpiderReplayPose
extends CreatureReplayPose
## a spider cannot find its feet again by itself, so they are kept too, and where its silk is

enum { LEGS = FIELDS, ANCHOR_X, ANCHOR_Y, PROBE, FEET }

## of a foot, in the place it stands on or as it hangs from the body
const FOOT_SCALE := 2.0
const SIDES := 8
const HANGS := 1 << 16
const PROBES := 1 << 17
const BUMPED := 1 << 18
## a line that ends further from where it is stuck was let go
const SHORT := 14.0

var _silk := SpiderSilk.new()
var _stepped := -INF


func stride() -> int:
	return FEET + SpiderLegs.COUNT * 2


func write(row: PackedInt32Array, at: int, names: NameTable) -> void:
	super(row, at, names)
	var now := _live.now as SpiderInput
	var silk := now.silk
	var legs := now.free | (HANGS if silk.is_on(SpiderSilk.MAIN) else 0) | (BUMPED if now.bumps % 2 == 1 else 0)
	var body := Transform2D(now.tilt, now.place)
	for i in SpiderLegs.COUNT:
		if now.bends[i] > 0.0:
			legs |= 1 << SIDES + i
		var foot := now.feet[i]
		if now.free & 1 << i:
			foot = body.affine_inverse() * foot
		row[at + FEET + 2 * i] = roundi(foot.x * FOOT_SCALE)
		row[at + FEET + 2 * i + 1] = roundi(foot.y * FOOT_SCALE)
	row[at + PROBE] = 0
	if silk.is_on(SpiderSilk.PROBE):
		legs |= PROBES
		row[at + PROBE] = roundi(silk.to[SpiderSilk.PROBE].y - now.place.y)
	row[at + LEGS] = legs
	row[at + ANCHOR_X] = roundi(silk.from[SpiderSilk.MAIN].x)
	row[at + ANCHOR_Y] = roundi(silk.from[SpiderSilk.MAIN].y)


func build_copy(root: Node2D) -> void:
	super(root)
	(_copy.now as SpiderInput).silk = _silk


func _step(at: float, delta: float) -> void:
	# when the recording starts over nothing may hang there from its end
	var jumps := _time != _stepped + delta
	_stepped = _time
	if jumps:
		for k in SpiderSilk.COUNT:
			_silk.cut(k)
	var bent := 2.0 if jumps else SpiderLegRig.BEND_RATE * delta
	var now := _copy.now as SpiderInput
	var row := int(at)
	var from := row * _track.columns + RecordedTrack.POSE
	var next := mini(row + 1, _track.size() - 1) * _track.columns + RecordedTrack.POSE
	var rows := _track.rows
	var legs := rows[from + LEGS]
	now.tilt = _track.turn_between(at)
	now.free = legs & 255
	now.bumps = int(legs & BUMPED != 0)
	var place := _track.place_between(at)
	var body := Transform2D(now.tilt, place)
	for i in SpiderLegs.COUNT:
		var foot := from + FEET + 2 * i
		var then := next + FEET + 2 * i
		# a foot that lets go or takes hold in between is told in another way there
		if (rows[from + LEGS] ^ rows[next + LEGS]) & 1 << i:
			then = foot
		var stands := Vector2(rows[foot], rows[foot + 1]).lerp(Vector2(rows[then], rows[then + 1]), at - row) / FOOT_SCALE
		now.feet[i] = body * stands if now.free & 1 << i else stands
		now.bends[i] = move_toward(now.bends[i], 1.0 if legs & 1 << SIDES + i else -1.0, bent)
	_spin(rows, from, place, now, delta)
	super(at, delta)


func _spin(rows: PackedInt32Array, from: int, place: Vector2, now: SpiderInput, delta: float) -> void:
	var legs := rows[from + LEGS]
	var anchor := Vector2(rows[from + ANCHOR_X], rows[from + ANCHOR_Y])
	var end := Transform2D(now.tilt, Vector2(-1.0 if _track.is_flipped_at((from - RecordedTrack.POSE) / _track.columns) else 1.0, 1.0), 0.0, place) * Spider.SPINNERET
	if legs & HANGS:
		if not _silk.is_on(SpiderSilk.MAIN):
			_silk.attach(SpiderSilk.MAIN, anchor, end, Vector2.DOWN)
		_silk.hold(SpiderSilk.MAIN, anchor, end)
	elif _silk.is_on(SpiderSilk.MAIN):
		if anchor.distance_squared_to(end) > SHORT * SHORT:
			_silk.release(Vector2.ZERO)
		_silk.cut(SpiderSilk.MAIN)
	if legs & PROBES:
		var tip := place + Vector2(0.0, rows[from + PROBE])
		if not _silk.is_on(SpiderSilk.PROBE):
			_silk.attach(SpiderSilk.PROBE, place, tip)
		_silk.hold(SpiderSilk.PROBE, place, tip)
	else:
		_silk.cut(SpiderSilk.PROBE)
	_silk.step(delta, _is_solid)


func _is_solid(_at: Vector2) -> bool:
	return false
