extends RefCounted
## Points joined by sticks, integrated with position Verlet. A chain is a body whose sticks run point to point.

const Probe := preload("res://core/rig/terrain_probe.gd")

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


func add_chain(count: int, spacing: float, start: Vector2, direction: Vector2) -> void:
	var first := points.size()
	for i in count:
		add_point(start + direction * spacing * i)
		if i > 0:
			link(first + i - 1, first + i)


func add_point(at: Vector2) -> int:
	points.append(at)
	previous.append(at)
	pinned.append(0)
	return points.size() - 1


func link(a: int, b: int, length := -1.0) -> void:
	_from.append(a)
	_to.append(b)
	_length.append(points[a].distance_to(points[b]) if length < 0.0 else length)


func pin(i: int, at: Vector2) -> void:
	pinned[i] = 1
	points[i] = at
	previous[i] = at


func push(i: int, velocity: Vector2, delta: float) -> void:
	previous[i] -= velocity * delta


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
	for n in iterations:
		_solve()


## Pulls points that entered terrain back along their own motion and lets them slide.
func collide(probe: Probe) -> void:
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


func _solve() -> void:
	for k in _from.size():
		var a := _from[k]
		var b := _to[k]
		var span := points[b] - points[a]
		var distance := span.length()
		if distance < 0.0001:
			continue
		var error := (distance - _length[k]) / distance
		var weight_a := 0.0 if pinned[a] == 1 else 1.0
		var weight_b := 0.0 if pinned[b] == 1 else 1.0
		var total := weight_a + weight_b
		if total == 0.0:
			continue
		points[a] += span * error * weight_a / total
		points[b] -= span * error * weight_b / total
