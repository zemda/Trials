extends RefCounted
## The spider's silk: the line it hangs on, the strand it lets fall or shoots up first, and a line it has let go of; each bows and sags like a light elastic line.

const MAIN := 0
const PROBE := 1
const LOOSE := 2
const COUNT := 3
const TAUT_STIFFNESS := 520.0
const TAUT_DAMPING := 16.0
const TAUT_BOW := 0.05
const TAUT_BOW_MAX := 3.0
const SLACK_STIFFNESS := 70.0
const SLACK_DAMPING := 4.5
const SLACK_SAG := 0.07
const SLACK_BOW := 0.3
const END_STIFFNESS := 55.0
const END_DAMPING := 3.2
const RECOIL := 0.4
const RECOIL_SPEED := 6.0
const LOOSE_LIFE := 1.8
const LOOSE_FADE := 0.7

var from := PackedVector2Array()
var to := PackedVector2Array()
var mid := PackedVector2Array()
var alpha := PackedFloat32Array()
var bead := PackedByteArray()
## Outward normal of the surface each strand is stuck to at `from`, zero where it is not stuck to one.
var blob := PackedVector2Array()

var _mid_speed := PackedVector2Array()
var _end_speed := Vector2.ZERO
var _loose_length := 0.0
var _loose_time := 0.0


func _init() -> void:
	from.resize(COUNT)
	to.resize(COUNT)
	mid.resize(COUNT)
	alpha.resize(COUNT)
	bead.resize(COUNT)
	blob.resize(COUNT)
	_mid_speed.resize(COUNT)


func is_on(k: int) -> bool:
	return alpha[k] > 0.0


func attach(k: int, start: Vector2, end: Vector2, normal := Vector2.ZERO, with_bead := false) -> void:
	from[k] = start
	to[k] = end
	mid[k] = (start + end) * 0.5
	_mid_speed[k] = Vector2.ZERO
	alpha[k] = 1.0
	blob[k] = normal
	bead[k] = 1 if with_bead else 0


func hold(k: int, start: Vector2, end: Vector2) -> void:
	from[k] = start
	to[k] = end


func cut(k: int) -> void:
	alpha[k] = 0.0


func clear() -> void:
	alpha.fill(0.0)


## The spider lets go of the line it hung on: the line springs back towards its anchor and hangs there until it fades.
func release(kick: Vector2) -> void:
	if not is_on(MAIN):
		return
	attach(LOOSE, from[MAIN], to[MAIN], blob[MAIN])
	mid[LOOSE] = mid[MAIN]
	_loose_length = from[MAIN].distance_to(to[MAIN])
	_end_speed = (from[MAIN] - to[MAIN]).normalized() * minf(_loose_length * RECOIL_SPEED, 420.0) + kick
	_loose_time = 0.0
	cut(MAIN)


func step(delta: float, solid: Callable) -> void:
	if is_on(LOOSE):
		_step_loose(delta, solid)
	for k in COUNT:
		if is_on(k):
			_step_middle(k, delta, solid)


func _step_loose(delta: float, solid: Callable) -> void:
	_loose_time += delta
	var down := Vector2.DOWN if blob[LOOSE] == Vector2.ZERO else blob[LOOSE]
	var rest := from[LOOSE] + Vector2.DOWN * _loose_length * (1.0 - RECOIL)
	_end_speed += (END_STIFFNESS * (rest - to[LOOSE]) - END_DAMPING * _end_speed) * delta
	var moved := to[LOOSE] + _end_speed * delta
	if (moved - from[LOOSE]).dot(down) < 2.0:
		moved -= down * ((moved - from[LOOSE]).dot(down) - 2.0)
		_end_speed = _end_speed.slide(down)
	if solid.call(moved):
		_end_speed *= -0.3
	else:
		to[LOOSE] = moved
	alpha[LOOSE] = clampf((LOOSE_LIFE - _loose_time) / LOOSE_FADE, 0.0, 1.0)


func _step_middle(k: int, delta: float, solid: Callable) -> void:
	var chord_middle := (from[k] + to[k]) * 0.5
	var span := from[k].distance_to(to[k])
	var slack := k == LOOSE
	var target := chord_middle + (Vector2.DOWN * span * SLACK_SAG if slack else Vector2.ZERO)
	var stiffness := SLACK_STIFFNESS if slack else TAUT_STIFFNESS
	var damping := SLACK_DAMPING if slack else TAUT_DAMPING
	_mid_speed[k] += (stiffness * (target - mid[k]) - damping * _mid_speed[k]) * delta
	mid[k] += _mid_speed[k] * delta
	var most := span * SLACK_BOW if slack else minf(span * TAUT_BOW, TAUT_BOW_MAX)
	var bow := mid[k] - chord_middle
	if bow.length() > most:
		mid[k] = chord_middle + bow.limit_length(most)
	if bow.length_squared() < 0.04:
		return
	if solid.call(mid[k]) or solid.call(point_at(from[k], mid[k], to[k], 0.25)) or solid.call(point_at(from[k], mid[k], to[k], 0.75)):
		mid[k] = chord_middle
		_mid_speed[k] = Vector2.ZERO


## The point `t` of the way along the quadratic curve from `start` through `middle` to `end`.
static func point_at(start: Vector2, middle: Vector2, end: Vector2, t: float) -> Vector2:
	var control := middle * 2.0 - (start + end) * 0.5
	var u := 1.0 - t
	return start * (u * u) + control * (2.0 * u * t) + end * (t * t)


static func curve(start: Vector2, middle: Vector2, end: Vector2, points: PackedVector2Array) -> void:
	var count := points.size()
	for i in count:
		points[i] = point_at(start, middle, end, float(i) / (count - 1))
