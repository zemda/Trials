class_name GhostFloors
extends Node2D
## a thin line for each floor of a recording that is not there now

const THIN := 2.0
## rows it takes to come and to go
const FADE := 6.0
## px a floor of today may be off it
const CLOSE := 3.0
const POINTS := 25
const UNSEEN := -99
## ground of today may lie where it was
const OVER_GROUND := 1
## where along it one of today is looked for
const PROBES: Array[float] = [0.15, 0.5, 0.85]


class Shown:
	extends RefCounted
	var track: RecordedFloor
	var line := Line2D.new()
	var row := UNSEEN
	var is_there := false
	var strength := 0.0


var _player: Player
var _part: RecordingPart
var _shown: Array[Shown] = []
var _feet := Vector2.ZERO
var _ray := PhysicsRayQueryParameters2D.new()


func _init(player: Player) -> void:
	_player = player
	_feet = Vector2(0.0, player.body_rect().end.y - player.global_position.y)
	modulate = GhostPlayback.TINT
	z_as_relative = false
	z_index = OVER_GROUND


func show_at(part: RecordingPart, at: float, fade: float) -> void:
	if part != _part:
		_turn_to(part)
	if _player.collision_mask != 0:
		_ray.collision_mask = _player.collision_mask
	if _ray.collision_mask == 0:
		return
	for shown in _shown:
		var row := at - shown.track.first
		shown.line.visible = row >= -RecordedFloor.AROUND and row < shown.track.size() + _after(shown.track)
		if shown.line.visible:
			_place(shown, row, fade)
		else:
			shown.row = UNSEEN


func _turn_to(part: RecordingPart) -> void:
	_part = part
	for shown in _shown:
		shown.line.queue_free()
	_shown.clear()
	if part == null:
		return
	for track in FloorShelf.take_out(part):
		var shown := Shown.new()
		shown.track = track
		shown.line.width = THIN
		shown.line.visible = false
		add_child(shown.line)
		_shown.append(shown)


func _place(shown: Shown, at: float, fade: float) -> void:
	var track := shown.track
	var left := track.left_between(at)
	var run := track.run_between(at)
	if floori(at) != shown.row:
		shown.is_there = _is_floor_now(left, run)
		if shown.row == UNSEEN:
			shown.strength = float(not shown.is_there)
		shown.row = floori(at)
	shown.strength = move_toward(shown.strength, float(not shown.is_there), fade)
	shown.line.modulate.a = shown.strength * _share_of_fade(track, at)
	if shown.line.modulate.a == 0.0:
		return
	shown.line.position = left + Vector2(0.0, THIN * 0.5)
	if track.hangs():
		_bend(shown, left, run, at)
	else:
		shown.line.points = [Vector2.ZERO, run]


# a part may begin and end while he stands on it
func _share_of_fade(track: RecordedFloor, at: float) -> float:
	var comes := (at + RecordedFloor.AROUND + 1.0) / FADE if track.first > 0 else 1.0
	var goes := (track.size() + _after(track) - at) / FADE if track.first + track.size() < _part.samples else 1.0
	return clampf(minf(comes, goes), 0.0, 1.0)


func _after(track: RecordedFloor) -> float:
	return FADE if track.ends_with_him() else float(RecordedFloor.AROUND)


func _is_floor_now(left: Vector2, run: Vector2) -> bool:
	var space := get_world_2d().direct_space_state
	for share in PROBES:
		var spot := left + run * share
		_ray.from = spot - Vector2(0.0, CLOSE)
		_ray.to = spot + Vector2(0.0, CLOSE)
		if space.intersect_ray(_ray).is_empty():
			return false
	return true


# through his feet, and back once he is off it
func _bend(shown: Shown, left: Vector2, run: Vector2, at: float) -> void:
	var on := minf(at, shown.track.size() - 1)
	while on >= 0.0 and not shown.track.carries(int(on)):
		on -= 1.0
	if on < 0.0 or run.x < 1.0:
		shown.line.points = [Vector2.ZERO, run]
		return
	var feet := _part.player.place_between(shown.track.first + on) + _feet
	var share := clampf((feet.x - left.x) / run.x, 0.0, 1.0)
	var depth := maxf(feet.y - left.y - run.y * share, 0.0) * clampf(1.0 - (at - on) / FADE, 0.0, 1.0)
	var points := PackedVector2Array()
	for i in POINTS:
		var along := i / float(POINTS - 1)
		points.append(run * along + Vector2(0.0, depth * StringShape.loaded(along, share)))
	shown.line.points = points
