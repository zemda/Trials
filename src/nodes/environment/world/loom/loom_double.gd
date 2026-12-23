class_name LoomDouble
extends Node2D
## A white one of him who runs on the other side and sews there. Under a hole he cannot cross it waits, waves with the needle, and jumps once each time he comes up to it again.

## seconds between two looks
const STITCHES := 0.07
## how fast it waves, in radians a second
const WAVES := 9.0

## px of a hole nobody can jump over
@export var too_wide := 120.0
## px from the end of the hole
@export var inside := 28.0
## seconds until it jumps, px it gets on, px up, seconds in the air
@export var hop_after := 0.5
@export var hop_wide := 80.0
@export var hop_high := 70.0
@export var hop_time := 0.66
## px from its shoulder to its hand
@export var arm := 17.0

var _runs := WovenFigure.new()
var _waits := WovenFigure.new()
var _look := RigPose.new()
var _stands: RigPose
var _steps := 0.0
var _time := 0.0
## the strip under the hole and the near and far end of it in px, -1 there is none
var _strip := -1
var _hole := Vector2.ZERO
var _level := -1
var _hop := INF
var _cloth: LoomCloth
var _player: Player

@onready var _needle: Sprite2D = $Needle


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	_cloth = owner
	_player = GameManager.get_player()
	_stands = StoneSkin.pose_of(self, Vector2.ZERO, 1.0)
	add_child(_runs)
	add_child(_waits)
	reset()


func reset() -> void:
	_strip = -1
	_level = -1
	_hop = INF
	_runs.hide()
	_waits.hide()
	_needle.hide()


func _physics_process(delta: float) -> void:
	var level := _cloth.his_level()
	if not _cloth.mirrors or _cloth.sinks or level < 0 or level >= _cloth.ways.size() or _player.is_dead:
		if _runs.visible or _waits.visible:
			reset()
		return
	_time += delta
	_steps -= delta
	var at := to_local(_player.global_position)
	at.x = _cloth.needle_over(at.x)
	if _steps <= 0.0:
		_steps = STITCHES
		if _hop > hop_time:
			_find_hole(level)
		WovenFigure.take(_player, _look, true)
		_runs.show_as(_look.points, _look.yaw)
	if level > _level and _strip == level - 1 and _level >= 0:
		_hop = -hop_after
	_level = level
	var is_there := _strip == level and at.x > minf(_hole.x, _hole.y) and at.x < maxf(_hole.x, _hole.y)
	_runs.visible = _strip != level or is_there
	_runs.position = at
	_waits.visible = _strip >= 0 and not is_there
	_needle.visible = _waits.visible
	if _waits.visible:
		_wait(at.x, level, delta)


## the floor before him first, then what is over him
func _find_hole(level: int) -> void:
	_strip = -1
	if level > 0:
		_look_at(level - 1, _player.global_position.x)
	if _strip < 0 and _cloth.done > level:
		_look_at(level, _cloth.edges[level + 1].ends_at(-_way(level + 1)))


func _look_at(strip: int, from: float) -> void:
	var hole := _cloth.edges[strip + 1].gap_ahead(from, _way(strip + 1), too_wide)
	if is_finite(hole.x):
		_strip = strip
		_hole = hole - Vector2.ONE * global_position.x


## the way he crosses this edge
func _way(edge: int) -> float:
	return _cloth.ways[mini(edge, _cloth.ways.size() - 1)]


func _wait(his_x: float, level: int, delta: float) -> void:
	var way := signf(_hole.y - _hole.x)
	var spot := Vector2(_hole.x + way * inside, _floor(_strip))
	if _strip == level:
		var ends := _hole + Vector2(way, -way) * inside
		spot.x = clampf(his_x, minf(ends.x, ends.y), maxf(ends.x, ends.y))
	if _hop <= hop_time:
		_hop += delta
		var share := clampf(_hop / hop_time, 0.0, 1.0)
		var up := 4.0 * hop_high * share * (1.0 - share)
		spot = Vector2(_hole.x + way * (hop_wide * share - 8.0), _floor(_strip) - up)
		if up >= _cloth.sewn_from * _cloth.cell:
			_cloth.edges[_strip + 1].sew(spot.x - LoomCloth.HALF, spot.x + LoomCloth.HALF)
	_waits.position = spot.round()
	_wave(way)


func _floor(strip: int) -> float:
	return -strip * _cloth.strip * _cloth.cell


## the arm on the side of the hole goes up and down
func _wave(way: float) -> void:
	if _steps < STITCHES:
		return
	var side := 1 if way > 0.0 else 0
	var at := _stands.points[RigPose.SHOULDER_L + side]
	var out := Vector2.from_angle(-PI * 0.5 + way * (0.55 + 0.45 * sin(_time * WAVES)))
	_look.copy_from(_stands)
	_look.points[RigPose.ELBOW_L + side] = (at + out * arm * 0.5).round()
	_look.points[RigPose.HAND_L + side] = (at + out * arm).round()
	_waits.show_as(_look.points, way * 0.5)
	_needle.position = _waits.position + _look.points[RigPose.HAND_L + side]
	_needle.rotation = out.angle() - PI * 0.5
