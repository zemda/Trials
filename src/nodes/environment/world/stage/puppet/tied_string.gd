class_name TiedString
extends TickView
## A puppet's string, up into the flies. While it climbs it the string is tight to its fists and ends loose under them.
## Under a ledge it is tight up to the edge of it and slack from there on.

## a pull on it ends there
signal caught(at: Vector2)

const POINTS := 56
## px between the two lowest points, the next ones are always that much further apart
const STEP := 4.0
const SPREADS := 1.075
const EDGE := 3.0
## of its edge over the raised arms, a hard one would cut them off
const SOFT := 0.25
## px over which it bends from its strand to where it is tied
const BENDS := 40.0
## s the hands take to get it
const TAKES := 0.1
## how fast it is straight again after that (1/s)
const STRAIGHTENS := 12.0
const TELEPORT := 64.0
## px of it that jump while a pull runs up on it, and a place where none is seen
const PULL := 60.0
const AWAY := 10000.0
## s until it lies on an edge, and until it has slipped off
const LIES := 0.08
const SLIPS := 0.2
## px the slack part hangs out over the edge and down from it, and over which it does
const HANGS_OUT := 9.0
const HANGS_DOWN := 11.0
const SLACK_FOR := 90.0
## px its loose end hangs lower than the feet, and the least there is of it
const UNDER := 2.0
const SHORTEST := 12.0

@export var length := 620.0
@export var color := Color(0.94, 0.86, 0.68, 0.85)
@export_range(0.0, 1.0) var fades := 0.75
@export var knot := 1.2
## px from where it is tied up to the top of the head
@export var head := 19.0
@export var pull_speed := 1100.0
## px over its lower end in which something may be in its way
@export var looks_up := 320.0

## the hand up there that has its other end, INF without one
var led_from := Vector2.INF
## world y over which nothing is in its way
var sky := -INF
## x of it in the hands, NAN while they do not have it
var held_at := NAN
## px its upper end stays behind
var lean := 0.0

var _next := StringPose.new()
var _tied := Vector2.ZERO
var _fists := PackedVector2Array([Vector2.INF, Vector2.INF])
var _feet := 0.0
var _loose := StringTail.new()
var _trembles := 0.0
var _time := 0.0
var _shares := PackedFloat32Array()
var _tones := PackedColorArray()
var _edges := PackedColorArray()
var _up := PackedVector2Array()
var _end_tones := PackedColorArray()
var _end_edges := PackedColorArray()
var _lit := AWAY
var _lit_held := 0.0
var _edge := StringEdge.new()
## the edge it lies on from this tick on
var _corner := Vector2.ZERO
var _open := 0.0
var _bent := 0.0


func _ready() -> void:
	super()
	setup(StringPose, _paint)
	_up.resize(POINTS)
	_tones.resize(POINTS)
	_edges.resize(POINTS)
	_shares.resize(POINTS)
	for i in range(1, POINTS):
		_shares[i] = _shares[i - 1] + pow(SPREADS, i)
	for i in POINTS:
		_shares[i] /= _shares[-1]
	_end_tones.resize(StringPose.END)
	_end_tones.fill(color)
	_end_edges.resize(StringPose.END)
	for i in StringPose.END:
		_end_edges[i] = Color(Color.BLACK, color.a * lerpf(SOFT, 1.0, smoothstep(1.0, 3.0, i)))
	_light(AWAY, 0.0, length)


## until its loose end is drawn up again
func is_used() -> bool:
	return (_current as StringPose).held > 0.0


## 1 once the hands have it
func hold() -> float:
	return (_shown as StringPose).held


func pluck() -> void:
	_trembles = 1.0
	(_current as StringPose).pull = 0.0


## where it runs over an edge, INF while it hangs straight
func bends_at() -> Vector2:
	return Vector2(lerpf(held_at, _corner.x, _bent), _corner.y) if _bent > 0.0 else Vector2.INF


## the figure that climbs it, as it is in this tick
func hold_by(pose: RigPose) -> void:
	var left := pose.points[RigPose.HAND_L]
	var right := pose.points[RigPose.HAND_R]
	var is_left_up := left.y < right.y
	_fists[0] = left if pose.gripping[0] == 1 and (is_left_up or pose.gripping[1] == 0) else right if pose.gripping[1] == 1 else Vector2.INF
	_fists[1] = right if pose.gripping[1] == 1 and (is_left_up or pose.gripping[0] == 0) else left if pose.gripping[0] == 1 else Vector2.INF
	_feet = pose.points[RigPose.ROOT].y


## tie is where it is tied to the one that hangs from it
func step(tie: Vector2, delta: float) -> void:
	var last := _current as StringPose
	if _fresh or tie.distance_squared_to(_tied) > TELEPORT * TELEPORT:
		restart()
		_edge.forget()
		_bent = 0.0
		last = StringPose.new()
		last.tie = tie
		last.end.fill(tie)
		last.strand = tie.x
		last.pull = AWAY
		_tied = tie
	if is_nan(held_at):
		_let_go(last, tie, delta)
	else:
		_hold(last, tie, delta)
	_tied = tie
	_shake(last, delta)
	_next.edge = _corner
	_next.side = _open
	_next.bent = _bent
	_look_for_edge(last, tie, delta)
	_next = capture(_next)


func _look_for_edge(last: StringPose, tie: Vector2, delta: float) -> void:
	var from := tie if is_nan(held_at) else Vector2(held_at, tie.y)
	_edge.look(get_world_2d().direct_space_state, from, maxf(from.y - minf(looks_up, _next.length), sky))
	var lies := _edge.at.is_finite() and (_bent == 0.0 or _edge.at.is_equal_approx(_corner))
	if lies:
		_corner = _edge.at
		_open = _edge.side
	_bent = move_toward(_bent, float(lies), delta / (LIES if lies else SLIPS))
	if _edge.under.is_finite():
		var up := from.y - _edge.under.y
		if _next.pull >= up and _next.pull < AWAY:
			if last.pull < up:
				caught.emit(_edge.at if _edge.at.is_finite() else _edge.under)
			_next.pull = AWAY


func _hold(last: StringPose, tie: Vector2, delta: float) -> void:
	_next.held = minf(last.held + delta / TAKES, 1.0)
	_next.strand = held_at + (last.strand - held_at) * (1.0 - _next.held) / maxf(1.0 - last.held, 0.01)
	_next.taken = 0.0
	_next.tie = tie
	if not _fists[0].is_finite():
		_next.end.fill(tie)
		return
	if last.taken < 1.0:
		_loose.start(_fists[1], tie)
	_loose.step(_fists[1], maxf(_feet + UNDER - _fists[1].y, SHORTEST), delta)
	_next.taken = 1.0
	_next.tie = _fists[0]
	_next.end[0] = _fists[0]
	for i in StringTail.STICKS + 1:
		_next.end[i + 1] = _loose.points[i]


## it is drawn up into his back
func _let_go(last: StringPose, tie: Vector2, delta: float) -> void:
	_fists.fill(Vector2.INF)
	_next.held = maxf(last.held - delta / TAKES, 0.0)
	var left := _next.held / maxf(last.held, 0.01)
	if _next.held == 0.0 and last.held > 0.0:
		_trembles = 0.5
	_next.taken = last.taken * left
	_next.strand = tie.x + (last.strand - _tied.x) * exp(-STRAIGHTENS * delta)
	_next.tie = tie + (last.tie - _tied) * left
	for i in StringPose.END:
		_next.end[i] = tie + (last.end[i] - _tied) * left


func _shake(last: StringPose, delta: float) -> void:
	_time += delta
	_trembles = maxf(_trembles - delta * 3.2, 0.0)
	_next.length = length
	_next.lean = lean
	if led_from.is_finite():
		_next.length = _next.tie.y - led_from.y
		_next.lean = _next.strand - led_from.x
	_next.bow = (_next.lean * 0.35 + 2.2 * sin(_time * 1.3)) * (1.0 - _next.held)
	_next.shake = _trembles * 2.6 * sin(_time * 88.0)
	_next.pull = minf(last.pull + pull_speed * delta, AWAY)


func _paint(_canvas: CanvasItem, shown: StringPose) -> void:
	var pull := shown.pull if shown.pull < shown.length + PULL else AWAY
	_trace_up(shown)
	if pull < AWAY:
		_run_up(shown, pull)
	if pull != _lit or shown.held != _lit_held:
		_light(pull, shown.held, shown.length)
	draw_polyline_colors(_up, _edges, EDGE)
	if shown.taken > 0.0:
		draw_polyline_colors(shown.end, _end_edges, EDGE)
		draw_polyline_colors(shown.end, _end_tones, 1.0)
	draw_polyline_colors(_up, _tones, 1.0)
	if knot > 0.0 and shown.taken == 0.0:
		draw_circle(_up[0], knot + 1.0, Color.BLACK)
		draw_circle(_up[0], knot, Color(color, 1.0))


func _trace_up(shown: StringPose) -> void:
	for i in POINTS:
		var share := _shares[i]
		var up := share * shown.length
		var x := lerpf(shown.tie.x, shown.strand, lerpf(smoothstep(0.0, BENDS, up), share, shown.taken)) - shown.lean * share
		_up[i] = Vector2(x + shown.bow * sin(share * PI) + shown.shake * sin(share * PI * 5.0), shown.tie.y - up)
	if shown.bent > 0.0:
		_lay_over(shown)


func _lay_over(shown: StringPose) -> void:
	var high := maxf(shown.tie.y - shown.edge.y, 1.0)
	var is_over := false
	for i in POINTS:
		var up := _shares[i] * shown.length
		var straight := _up[i]
		var at := Vector2(lerpf(shown.tie.x, shown.edge.x, up / high) + shown.shake * sin(up / high * PI), shown.tie.y - up)
		if up < high:
			straight.x = lerpf(straight.x, lerpf(shown.tie.x, shown.strand, up / high), shown.taken)
		else:
			var past := (up - high) / SLACK_FOR
			var hangs := sin(minf(past * 3.0, 1.0) * PI) * HANGS_DOWN
			at = Vector2(shown.edge.x + shown.side * HANGS_OUT * (1.0 - exp(-past * 5.0)) + shown.bow + 3.0 * exp(-past) * sin(past * 7.0), at.y + hangs)
			if led_from.is_finite():
				at.x = lerpf(at.x, straight.x, smoothstep(high, shown.length, up))
			if not is_over:
				is_over = true
				at = shown.edge
		_up[i] = straight.lerp(at, shown.bent)


func _run_up(shown: StringPose, pull: float) -> void:
	for i in POINTS:
		var up := _shares[i] * shown.length
		var off := (up - pull) / PULL
		if absf(off) < 1.0:
			_up[i].x += 4.0 * (1.0 - off * off) * sin(off * 9.0) * smoothstep(0.0, BENDS, up)


## brighter where the pull is
func _light(pull: float, held: float, long: float) -> void:
	_lit = pull
	_lit_held = held
	for i in POINTS:
		var up := _shares[i] * long
		var off := (up - pull) / PULL
		var bright := maxf(1.0 - off * off, 0.0)
		var there := clampf(color.a * (1.0 - fades * _shares[i]) + bright, 0.0, 1.0)
		_tones[i] = Color(color.lerp(Color.WHITE, bright), there)
		_edges[i] = Color(Color.BLACK, there * lerpf(1.0, SOFT, smoothstep(-4.0, 2.0, up - head * (1.0 - held))))
