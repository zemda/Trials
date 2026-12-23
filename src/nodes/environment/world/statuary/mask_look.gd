class_name MaskLook
extends Node2D
## What a mask sees, a band of light along its own x that ends at the first wall. Stone in it is held as if he looked at it.
## Its place is the lower edge of the band, scale.x -1 looks to the left.

signal turned_back

const STRIP := 8.0
## beyond the walls, hidden behind their tiles
const INTO_WALL := 6.0
## px around the band in which it looks after what moves in it
const AWAKE := Vector2(640.0, 320.0)
## s between two looks for walls, shades are looked for all the time
const WALLS_EVERY := 0.05
const EDGE := 1.0
const FLOOR := 2.0
## px between two looks for the ground under it
const GROUND := 8.0
## px of the eyes over the lower edge
const HEAD := 56.0

## px the band is thick, he must not get over it in a jump
@export_range(8.0, 256.0, 8.0) var thick := 96.0
@export_range(16.0, 4096.0, 16.0) var far := 1024.0
@export_flags_2d_physics var walls := 1
@export var light := Color(0.96, 0.74, 0.26, 0.3)
@export var edge := Color(1.0, 0.86, 0.45, 0.95)
## px its light goes on down where the ground is missing, without a line
@export_range(0.0, 256.0, 8.0) var falls := 0.0

var is_open := true

var _gaze: PlayerGaze
var _since := 0.0
var _ends := PackedFloat32Array()
var _shades: Array[Rect2] = []
var _gaps := PackedVector2Array()
var _knows_ground := false
var _to_local := Transform2D()
var _ray := PhysicsRayQueryParameters2D.new()


func _enter_tree() -> void:
	# after his own look, before the stone
	process_physics_priority = -25


func _ready() -> void:
	_gaze = PlayerGaze.of(self)
	_gaze.others.append(self)
	_ends.resize(ceili(thick / STRIP))
	_ray.collision_mask = walls
	_look_around.call_deferred()


func _exit_tree() -> void:
	if is_instance_valid(_gaze):
		_gaze.others.erase(self)


func _physics_process(delta: float) -> void:
	_since += delta
	if not _band().grow_individual(AWAKE.x, AWAKE.y, AWAKE.x, AWAKE.y).has_point(to_local(_gaze.eyes())):
		return
	if falls > 0.0 and not _knows_ground:
		_find_gaps()
	if _since >= WALLS_EVERY:
		_look_around()
	elif _find_shades():
		queue_redraw()


func lights(point: Vector2) -> bool:
	if not is_open:
		return false
	var at := _to_local * point
	if at.x <= 0.0 or at.y >= 0.0 or at.y <= -thick or at.x >= _ends[int(-at.y / STRIP)]:
		return false
	for shade in _shades:
		if shade.has_point(at):
			return false
	return true


## whoever looks to this side looks towards it
func is_met_by(side: int) -> bool:
	return global_transform.x.x * side < 0.0


## where the look comes from
func eyes() -> Vector2:
	return to_global(Vector2(0.0, -minf(thick * 0.5, HEAD)))


## the shield throws it back
func turn_back() -> void:
	turned_back.emit()


func turn_round() -> void:
	scale.x = -scale.x
	_look_around()


func _band() -> Rect2:
	return Rect2(0.0, -thick, far, thick)


func _look_around() -> void:
	_since = 0.0
	_to_local = global_transform.affine_inverse()
	var changed := _find_shades()
	if _find_walls() or changed:
		queue_redraw()


func _find_walls() -> bool:
	var changed := false
	var space := get_world_2d().direct_space_state
	for i in _ends.size():
		var from := Vector2(0.0, -(i + 0.5) * STRIP)
		_ray.from = to_global(from)
		_ray.to = to_global(from + Vector2(far, 0.0))
		var hit := space.intersect_ray(_ray)
		var end := far if hit.is_empty() else _ray.from.distance_to(hit.position)
		if not is_equal_approx(end, _ends[i]):
			_ends[i] = end
			changed = true
	return changed


func _find_gaps() -> void:
	_knows_ground = true
	var space := get_world_2d().direct_space_state
	var from := -1.0
	for i in ceili(far / GROUND) + 1:
		var x := i * GROUND
		_ray.from = to_global(Vector2(x + GROUND * 0.5, -1.0))
		_ray.to = to_global(Vector2(x + GROUND * 0.5, GROUND))
		var is_gap := x < far and space.intersect_ray(_ray).is_empty()
		if is_gap and from < 0.0:
			from = x
		elif not is_gap and from >= 0.0:
			_gaps.append(Vector2(from, x))
			from = -1.0
	queue_redraw()


func _find_shades() -> bool:
	var count := 0
	var changed := false
	for thrower in LookShade.all:
		var box := _to_local * thrower.box()
		if not thrower.is_visible_in_tree() or not _band().intersects(box):
			continue
		var shade := Rect2(box.end.x, box.position.y, thrower.length if thrower.length > 0.0 else far, box.size.y)
		if thrower.is_pillar:
			shade = shade.expand(box.position)
		if count == _shades.size():
			_shades.append(shade)
			_let_through(thrower)
			changed = true
		elif _shades[count] != shade:
			_shades[count] = shade
			_let_through(thrower)
			changed = true
		count += 1
	if count < _shades.size():
		_shades.resize(count)
		changed = true
	return changed


# what throws a shade of its own is no wall
func _let_through(thrower: LookShade) -> void:
	var body := thrower.get_parent() as CollisionObject2D
	if body != null and not _ray.exclude.has(body.get_rid()):
		_ray.exclude = _ray.exclude + [body.get_rid()]


func _draw() -> void:
	var from := 0
	var lit := _lit_parts(0)
	for i in range(1, _ends.size() + 1):
		var next := _lit_parts(i) if i < _ends.size() else PackedVector2Array()
		if i < _ends.size() and next == lit:
			continue
		for part in lit:
			_draw_part(part, -i * STRIP, -from * STRIP)
		from = i
		lit = next


func _draw_part(part: Vector2, top: float, bottom: float) -> void:
	draw_rect(Rect2(part.x, top, part.y - part.x, bottom - top), light)
	for x: float in [part.x, part.y - EDGE]:
		draw_rect(Rect2(x, top, EDGE, bottom - top), edge)
	if bottom == 0.0:
		_draw_floor(part)


func _draw_floor(part: Vector2) -> void:
	var x := part.x
	for gap in _gaps:
		var from := maxf(gap.x, part.x)
		var to := minf(gap.y, part.y)
		if from >= to:
			continue
		draw_rect(Rect2(x, -FLOOR, from - x, FLOOR), edge)
		var gone := Color(light, 0.0)
		draw_polygon([Vector2(from, 0.0), Vector2(to, 0.0), Vector2(to, falls), Vector2(from, falls)], [light, light, gone, gone])
		x = to
	draw_rect(Rect2(x, -FLOOR, part.y - x, FLOOR), edge)


## from and to of what is lit in this strip
func _lit_parts(strip: int) -> PackedVector2Array:
	var y := -(strip + 0.5) * STRIP
	var parts := PackedVector2Array([Vector2(0.0, _ends[strip] + INTO_WALL)])
	for shade in _shades:
		if y < shade.position.y or y >= shade.end.y:
			continue
		var left := PackedVector2Array()
		for part in parts:
			if shade.position.x > part.x:
				left.append(Vector2(part.x, minf(part.y, shade.position.x)))
			if shade.end.x < part.y:
				left.append(Vector2(maxf(part.x, shade.end.x), part.y))
		parts = left
	return parts
