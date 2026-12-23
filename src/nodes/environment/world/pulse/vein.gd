class_name Vein
extends Heartbeat
## the heart of its act: his key writes the knot the light is on, it beats whenever the light comes back to a written one

signal struck(knot: int)
signal moved
signal wrote(knot: int)
## the light starts from somewhere else
signal set_out

@export var knots := 16
## s the light stays on a knot
@export var knot_time := 0.25
## beats it remembers, one more puts out the oldest
@export var holds := 3
## px around its ways in which the key reaches it and its beat is heard
@export var reach := 160.0

## the knot the light is on
var light := 0
## oldest first
var written := PackedByteArray()
## the one the last write put out, -1 for none
var lost := -1
@export_storage var kept := PackedByteArray()

var _tick := 0
var _knot_ticks := 15
## caught just ahead of the light, it waits for the next round
var _fresh := -1
## knots the answer is behind the light, 0 for none
var _echo := 0
var _ways: Array[VeinWay] = []
var _rooms: Array[Rect2] = []


static func of(node: Node) -> Vein:
	return node.get_tree().get_first_node_in_group(GROUP) as Vein


func _enter_tree() -> void:
	super()
	add_to_group(LevelManager.STANDS_STILL)
	add_to_group(LevelManager.KEEPS)


func _ready() -> void:
	# after its branches have aged, before everything that listens
	process_physics_priority = -2
	_knot_ticks = maxi(roundi(knot_time * Engine.physics_ticks_per_second), 1)


func join(way: VeinWay) -> void:
	_ways.append(way)
	_rooms.append(way.bounds().grow(reach))


func place_in_bar() -> float:
	return float(_tick) / Engine.physics_ticks_per_second


func is_here() -> bool:
	for room in _rooms:
		if room.has_point(_player.global_position):
			return true
	return false


## a branch leaves the way he is at there, so the knot catches a beat made one beside it
func _is_thick(knot: int) -> bool:
	return _nearest_way().is_thick(knot)


func _nearest_way() -> VeinWay:
	var nearest: VeinWay = null
	for way in _ways:
		if nearest == null or way.distance_to(_player.global_position) < nearest.distance_to(_player.global_position):
			nearest = way
	return nearest


## 0 for the oldest, -1 for a knot nobody wrote
func rank(knot: int) -> int:
	return written.find(knot)


## ticks until the light or its answer is on the knot
func ticks_to(knot: int) -> int:
	var bar := knots * _knot_ticks
	var away := posmod(knot * _knot_ticks - _tick, bar)
	if knot == _fresh:
		away += bar
	return mini(away, posmod((knot + _echo) * _knot_ticks - _tick, bar)) if _echo > 0 else away


## where the light is, in knots from the first one on
func phase() -> float:
	return float(_tick) / _knot_ticks


func _physics_process(delta: float) -> void:
	age += delta
	_tick = (_tick + 1) % (knots * _knot_ticks)
	@warning_ignore("integer_division")
	var now := _tick / _knot_ticks
	if now != light:
		light = now
		_echo = _nearest_way().knots_behind()
		_arrive()
		moved.emit()
	if _is_pressed() and is_here():
		_write(_target())
		moved.emit()


func _arrive() -> void:
	var behind := posmod(light - _echo, knots)
	var is_round := light != _fresh and light in written
	var is_answered := _echo > 0 and behind in written
	if light == _fresh:
		_fresh = -1
	if (is_round or is_answered) and is_here():
		_beat()
	if is_round:
		struck.emit(light)
	if is_answered:
		struck.emit(behind)


func _target() -> int:
	if _is_thick(light):
		return light
	var side := 1 if 2 * (_tick % _knot_ticks) >= _knot_ticks else -1
	var burns := light
	for near: int in [posmod(light + side, knots), posmod(light - side, knots)]:
		if _is_thick(near):
			if not near in written:
				return near
			# elsewhere he may want to forget it
			if _echo > 0 and burns == light:
				burns = near
	return burns


func _write(knot: int) -> void:
	var old := written.find(knot)
	if old >= 0:
		written.remove_at(old)
	lost = written[0] if written.size() >= holds else -1
	written.append(knot)
	wrote.emit(knot)
	if written.size() > holds:
		written.remove_at(0)
	_fresh = knot if knot == posmod(light + 1, knots) else -1


## death puts out nothing, only the light starts over
func reset() -> void:
	super()
	# back from a save
	if written.is_empty():
		written = kept.duplicate()
	_set_out(_nearest_way().begins)


## where it is answered the light sets out beside him at a new flag, so he can run with it
func keep() -> void:
	kept = written.duplicate()
	var way := _nearest_way()
	if way.echo > 0.0:
		_set_out(way.knot_at(_player.global_position))


func _set_out(from: float) -> void:
	_tick = roundi(from * _knot_ticks) % (knots * _knot_ticks)
	@warning_ignore("integer_division")
	light = _tick / _knot_ticks
	_fresh = -1
	set_out.emit()
	moved.emit()
