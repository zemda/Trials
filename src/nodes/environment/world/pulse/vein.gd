class_name Vein
extends Heartbeat
## the heart of its act: his key writes the knot the light is on, it beats whenever the light comes back to a written one

signal struck(knot: int)
signal moved
signal wrote(knot: int)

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


## ticks until the light is on the knot again
func ticks_to(knot: int) -> int:
	var away := posmod(knot * _knot_ticks - _tick, knots * _knot_ticks)
	return away + knots * _knot_ticks if knot == _fresh else away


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
		_arrive()
		moved.emit()
	if _is_pressed() and is_here():
		_write(_target())
		moved.emit()


func _arrive() -> void:
	if light == _fresh:
		_fresh = -1
	elif light in written:
		if is_here():
			_beat()
		struck.emit(light)


func _target() -> int:
	if _is_thick(light):
		return light
	var side := 1 if 2 * (_tick % _knot_ticks) >= _knot_ticks else -1
	for near: int in [posmod(light + side, knots), posmod(light - side, knots)]:
		if _is_thick(near) and not near in written:
			return near
	return light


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
	light = _nearest_way().begins
	_tick = light * _knot_ticks
	_fresh = -1
	# back from a save
	if written.is_empty():
		written = kept.duplicate()
	moved.emit()


func keep() -> void:
	kept = written.duplicate()
