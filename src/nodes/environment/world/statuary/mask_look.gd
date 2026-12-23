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
## px between two corners of a slanting edge, and px over which it is soft
const STEP := 4.0
const SOFT := 8.0
## how high the shade of a figure still is at the end of the safe place, and px after which it has come down
const LOW := 30.0
const DOWN := 52.0
## px it begins further in front, at the head
const BACK := 16.0
## the lower side of the light opens faster
const FALLS := 2.0
## px a soft light goes on round what it meets, and px up from the ground that shine with it
const ROUND := 10.0
const POOL := 10.0
const SHINES := 3.0

## px the band is thick, he must not get over it in a jump
@export_range(8.0, 256.0, 8.0) var thick := 96.0
@export_range(16.0, 4096.0, 16.0) var far := 1024.0
@export_flags_2d_physics var walls := 1
@export var light := Color(0.96, 0.74, 0.26, 0.3)
@export var edge := Color(1.0, 0.86, 0.45, 0.95)
## px its light goes on down where the ground is missing, without a line
@export_range(0.0, 256.0, 8.0) var falls := 0.0
## px over which it opens from the eyes to all it is thick
@export_range(0.0, 256.0, 4.0) var opens := 28.0

## its line runs along its top instead of its ends, for a look he jumps over
@export var has_top := false
## px behind a shade and at its top in which it fades in, it lies on the ground and goes round what it meets, without a line
@export_range(0.0, 128.0, 4.0) var fades := 0.0

var is_open := true

var _gaze: PlayerGaze
var _since := 0.0
var _ends := PackedFloat32Array()
var _shades: Array[Rect2] = []
## the near sides of the pillars among them, no head reaches in front of those
var _walled := PackedFloat32Array()
## from and to of what is not lit from top to bottom
var _slants: Array[Vector2] = []
var _corners := PackedVector2Array()
var _tones := PackedColorArray()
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
	# more blue than this is drawn as a line
	set_instance_shader_parameter(&"is_line", 2.0 if fades > 0.0 else (light.b + edge.b) / 2.0)
	if fades > 0.0:
		set_instance_shader_parameter(&"fades", Vector2(thick, fades))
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
	return to_global(Vector2(0.0, -_eyes_over()))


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
	_walled.clear()
	for thrower in LookShade.all:
		var box := _to_local * thrower.box()
		if not thrower.is_visible_in_tree() or not _band().intersects(box):
			continue
		var shade := Rect2(box.end.x, box.position.y, thrower.length if thrower.length > 0.0 else far, box.size.y)
		if thrower.is_pillar:
			shade = shade.expand(box.position)
			_walled.append(shade.position.x)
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
	_find_slants()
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
	if fades > 0.0:
		for shade in _shades:
			_draw_over(shade)


func _draw_part(part: Vector2, top: float, bottom: float) -> void:
	if fades > 0.0:
		_draw_soft(part, top, bottom, light, light)
		if bottom == 0.0:
			_draw_pools(part)
		return
	_draw_light(part, top, bottom)
	if not has_top:
		for x: float in [part.x, part.y - EDGE]:
			if x == 0.0:
				continue
			draw_rect(Rect2(x, top, EDGE, bottom - top), edge)
	elif top == -thick and part.y > opens:
		_draw_top(Vector2(maxf(part.x, opens), part.y))
	if bottom < 0.0:
		return
	var from := part.x
	for slant in _slants:
		if slant.y > from and slant.x < part.y:
			if slant.x > from:
				_draw_floor(Vector2(from, slant.x))
			from = slant.y
	if from < part.y:
		_draw_floor(Vector2(from, part.y))


# the line stops where a shade keeps the top of the band dark
func _draw_top(part: Vector2) -> void:
	var lines := PackedVector2Array([part])
	var y := EDGE * 0.5 - thick
	for shade in _shades:
		if y >= shade.position.y and y < shade.end.y:
			lines = _without(lines, shade)
	for line in lines:
		draw_rect(Rect2(line.x, -thick, line.y - line.x, EDGE), edge)


func _draw_light(part: Vector2, top: float, bottom: float) -> void:
	var x := part.x
	for slant in _slants:
		var from := maxf(slant.x, x)
		var to := minf(slant.y, part.y)
		if from >= to:
			continue
		if from > x:
			draw_rect(Rect2(x, top, from - x, bottom - top), light)
		_draw_slant(from, to, Vector2(-bottom, -top))
		x = to
	if x < part.y:
		draw_rect(Rect2(x, top, part.y - x, bottom - top), light)


## heights are px over the lower edge
func _draw_slant(from: float, to: float, strip: Vector2) -> void:
	_corners.clear()
	_tones.clear()
	var x := from
	while x < to:
		var next := minf(x + STEP, to)
		var under := Vector2(_shade_at(x), _shade_at(next))
		var over := Vector2(_fan_at(x), _fan_at(next)).max(under + 2.0 * SOFT * Vector2.ONE)
		var soft := SOFT * Vector2.ONE
		_add_piece(Vector2(x, next), under, under + soft, Vector2(0.0, 1.0), strip)
		_add_piece(Vector2(x, next), under + soft, over - soft, Vector2.ONE, strip)
		_add_piece(Vector2(x, next), over - soft, over, Vector2(1.0, 0.0), strip)
		x = next
	if not _corners.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array(range(_corners.size())), _corners, _tones)


## the piece between two x, x of the heights and tones is its left or lower side
func _add_piece(across: Vector2, low: Vector2, high: Vector2, share: Vector2, strip: Vector2) -> void:
	var from := low.clampf(strip.x, strip.y)
	var to := high.clampf(strip.x, strip.y)
	if from.is_equal_approx(to):
		return
	for corner: Vector3 in [
			Vector3(across.x, from.x, low.x), Vector3(across.y, from.y, low.y), Vector3(across.y, to.y, low.y),
			Vector3(across.x, from.x, low.x), Vector3(across.y, to.y, low.y), Vector3(across.x, to.x, low.x)]:
		_corners.append(Vector2(corner.x, -corner.y))
		_tones.append(Color(light, light.a * lerpf(share.x, share.y, clampf((corner.y - corner.z) / SOFT, 0.0, 1.0))))


func _find_slants() -> void:
	_slants.clear()
	if opens > 0.0:
		_slants.append(Vector2(0.0, opens))
	for shade in _shades:
		if _is_slanting(shade):
			_slants.append(Vector2(shade.position.x - _back(shade), shade.end.x + DOWN))
	_slants.sort()
	for i in range(_slants.size() - 1, 0, -1):
		if _slants[i].x <= _slants[i - 1].y:
			_slants[i - 1].y = maxf(_slants[i - 1].y, _slants[i].y)
			_slants.remove_at(i)


## a pillar has no end, what hangs in the air has no foot, and a soft light fades in behind it
func _is_slanting(shade: Rect2) -> bool:
	return fades == 0.0 and shade.size.x < far and shade.end.y > -STRIP


func _shade_at(x: float) -> float:
	var height := lerpf(_eyes_over(), -SOFT, x / opens * FALLS) if x < opens else -SOFT
	for shade in _shades:
		if not _is_slanting(shade):
			continue
		var past := x - shade.position.x
		var all := shade.size.x + DOWN
		if past < -_back(shade) or past > all:
			continue
		var top := -shade.position.y - SOFT
		var bend := log(1.0 - minf(LOW / top, 0.9)) / log(shade.size.x / all)
		height = maxf(height, lerpf(top, -SOFT, pow(maxf(past, 0.0) / all, bend)))
	return height


func _back(shade: Rect2) -> float:
	return 0.0 if _walled.has(shade.position.x) else BACK


func _fan_at(x: float) -> float:
	return lerpf(_eyes_over(), thick + SOFT, x / opens) if x < opens else thick + SOFT


func _eyes_over() -> float:
	return minf(thick * 0.5, HEAD)


func _draw_soft(part: Vector2, top: float, bottom: float, above: Color, below: Color) -> void:
	var full := minf(part.x + fades, part.y)
	var ends := [part.x, full, part.y, part.y + ROUND]
	var strong := [0.0, 1.0, 1.0, 0.0]
	for i in 3:
		if ends[i + 1] <= ends[i]:
			continue
		var from := Color(1.0, 1.0, 1.0, strong[i])
		var to := Color(1.0, 1.0, 1.0, strong[i + 1])
		draw_polygon(
			[Vector2(ends[i], top), Vector2(ends[i + 1], top), Vector2(ends[i + 1], bottom), Vector2(ends[i], bottom)],
			[above * from, above * to, below * to, below * from])


## the light over a shade reaches down into it
func _draw_over(shade: Rect2) -> void:
	var strip := int(-shade.position.y / STRIP)
	if strip >= _ends.size():
		return
	var to := minf(shade.end.x, _ends[strip] + INTO_WALL)
	if to > shade.position.x:
		draw_polygon(
			[shade.position, Vector2(to, shade.position.y), Vector2(to, shade.position.y + fades), Vector2(shade.position.x, shade.position.y + fades)],
			[light, light, Color(light, 0.0), Color(light, 0.0)])


func _draw_pools(part: Vector2) -> void:
	var gone := Color(light, 0.0)
	var ground := Color(light, light.a * SHINES)
	var x := part.x
	for gap in _gaps:
		var from := maxf(gap.x, part.x)
		var to := minf(gap.y, part.y)
		if from >= to:
			continue
		if from > x:
			_draw_soft(Vector2(x, from), -POOL, 0.0, gone, ground)
		_draw_soft(Vector2(from, to), 0.0, falls, light, gone)
		x = to
	if part.y > x:
		_draw_soft(Vector2(x, part.y), -POOL, 0.0, gone, ground)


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
		if _is_slanting(shade) or y < shade.position.y or y >= shade.end.y:
			continue
		parts = _without(parts, shade)
	return parts


static func _without(parts: PackedVector2Array, shade: Rect2) -> PackedVector2Array:
	var left := PackedVector2Array()
	for part in parts:
		if shade.position.x > part.x:
			left.append(Vector2(part.x, minf(part.y, shade.position.x)))
		if shade.end.x < part.y:
			left.append(Vector2(maxf(part.x, shade.end.x), part.y))
	return left
