class_name VerletBody
extends RefCounted
## Points joined by sticks, integrated with position Verlet. A chain is a body whose sticks run point to point.

## share of its length a tie that is too long keeps each tick
const REEL_IN := 0.86

var points := PackedVector2Array()
var previous := PackedVector2Array()
var pinned := PackedByteArray()
## Share of velocity kept per tick.
var keep := 0.98
var iterations := 4
## Share of sideways velocity a point keeps when it slides on a surface.
var friction := 0.6

var _from := PackedInt32Array()
var _to := PackedInt32Array()
var _length := PackedFloat32Array()
## the length a tie gets down to, 0 for a stick
var _tie := PackedFloat32Array()


func add_point(at: Vector2) -> int:
	points.append(at)
	previous.append(at)
	pinned.append(0)
	return points.size() - 1


func link(a: int, b: int) -> void:
	_join(a, b, points[a].distance_to(points[b]), 0.0)


## a tie only pulls, points closer than that are free
func tie(a: int, b: int, length: float) -> void:
	_join(a, b, maxf(points[a].distance_to(points[b]), length), length)


## a line that is paid out or reeled in
func set_stick_length(length: float) -> void:
	_length.fill(length)


## which counts links and ties in the order they were made. a stiff one does not only pull
func stretch(which: int, length: float, stiff: bool) -> void:
	_tie[which] = 0.0 if stiff else length
	if stiff:
		_length[which] = length


func push(i: int, velocity: Vector2, delta: float) -> void:
	previous[i] -= velocity * delta


## Moves points out of a circle, they keep a share of the speed this gives them.
func push_out(center: Vector2, radius: float, share: float) -> void:
	for i in points.size():
		var away := points[i] - center
		if pinned[i] == 0 and away.length_squared() < radius * radius:
			var out := center + (away.normalized() if away != Vector2.ZERO else Vector2.DOWN) * radius
			previous[i] += (out - points[i]) * (1.0 - share)
			points[i] = out


func teleport(offset: Vector2) -> void:
	for i in points.size():
		points[i] += offset
		previous[i] += offset


func step(acceleration: Vector2, delta: float) -> void:
	for i in points.size():
		if pinned[i] == 1:
			continue
		var moved := (points[i] - previous[i]) * keep
		previous[i] = points[i]
		points[i] += moved + acceleration * delta * delta
	for k in _length.size():
		if _tie[k] > 0.0:
			_length[k] = maxf(_length[k] * REEL_IN, _tie[k])
	for n in iterations:
		_solve()


## Pulls points that entered terrain back along their own motion and lets them slide.
func collide(probe: TerrainProbe) -> void:
	for i in points.size():
		if pinned[i] == 1 or previous[i].is_equal_approx(points[i]):
			continue
		var hit := probe.cast(previous[i], points[i])
		if hit == null:
			continue
		var motion := points[i] - previous[i]
		var along := motion - hit.normal * motion.dot(hit.normal)
		points[i] = hit.point + hit.normal * 0.5
		previous[i] = points[i] - along * friction


## keeps a point this high over the floor
func hold_up(i: int, height: float, probe: TerrainProbe) -> void:
	var hit := probe.cast(points[i], points[i] + Vector2(0.0, height))
	if hit == null:
		return
	points[i].y = hit.point.y - height
	previous[i].x = lerpf(points[i].x, previous[i].x, friction)


func _join(a: int, b: int, length: float, tie_to: float) -> void:
	_from.append(a)
	_to.append(b)
	_length.append(length)
	_tie.append(tie_to)


func _solve() -> void:
	for k in _from.size():
		var a := _from[k]
		var b := _to[k]
		var span := points[b] - points[a]
		var distance := span.length()
		if distance < 0.0001 or (_tie[k] > 0.0 and distance < _length[k]):
			continue
		var error := (distance - _length[k]) / distance
		var weight_a := 0.0 if pinned[a] == 1 else 1.0
		var weight_b := 0.0 if pinned[b] == 1 else 1.0
		var total := weight_a + weight_b
		if total == 0.0:
			continue
		points[a] += span * error * weight_a / total
		points[b] -= span * error * weight_b / total
