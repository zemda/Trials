class_name TiedString
extends TickView
## A puppet's string, up into the flies. What it has climbed of it runs down in front of it and up again behind it.
## Under a ledge it is tight up to the edge of it and slack from there on.

## a pull on it ends there
signal caught(at: Vector2)

const POINTS := 56
const LOOP := 14
## px between the two lowest points, the next ones are always that much further apart
const STEP := 4.0
const SPREADS := 1.075
const EDGE := 3.0
## of its edge over the raised arms, a hard one would cut them off
const SOFT := 0.25
## px between the strands of the loop, and how far it swings out for its length
const APART := 4.0
const MOST_ASLANT := 0.6
## px over which it bends from its strand to where it is tied, and of the loop that take this over
const BENDS := 40.0
const SLACK := 24.0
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
## it runs over the figure, the far side of the loop under it
const BEHIND := -2

@export var length := 620.0
@export var color := Color(0.94, 0.86, 0.68, 0.85)
@export_range(0.0, 1.0) var fades := 0.75
@export var knot := 1.2
## px from where it is tied up to the top of the head
@export var head := 19.0
@export var pull_speed := 1100.0
## px/s with which a loop is drawn up, and px/s² until then
@export var reel := 1300.0
@export var reel_gain := 5200.0
## px over its lower end in which something may be in its way
@export var looks_up := 320.0

## somebody up there has its other end in his hand
var is_led := false
## world y over which nothing is in its way
var sky := -INF
## x of it in the hands, NAN while they do not have it
var held_at := NAN
## px its upper end stays behind
var lean := 0.0

var _next := StringPose.new()
var _reels := 0.0
var _swing := RigSpring.new(1.0, 0.25)
var _trembles := 0.0
var _time := 0.0
var _shares := PackedFloat32Array()
var _tones := PackedColorArray()
var _edges := PackedColorArray()
var _up := PackedVector2Array()
var _down := PackedVector2Array()
var _far := PackedVector2Array()
var _is_lit := false
var _behind := Node2D.new()
var _edge := StringEdge.new()


func _ready() -> void:
	super()
	setup(StringPose, _paint)
	_behind.z_index = BEHIND
	_behind.draw.connect(_paint_behind)
	add_child(_behind)
	_down.resize(LOOP)
	_far.resize(LOOP)
	_up.resize(POINTS)
	_tones.resize(POINTS)
	_edges.resize(POINTS)
	_shares.resize(POINTS)
	for i in range(1, POINTS):
		_shares[i] = _shares[i - 1] + pow(SPREADS, i)
	for i in POINTS:
		_shares[i] /= _shares[-1]
	_light(AWAY)


## until the hands are off it and its loop is drawn up again
func is_used() -> bool:
	var now := _current as StringPose
	return now.held > 0.0 or now.loose > 0.0


## 1 once the hands have it
func hold() -> float:
	return (_shown as StringPose).held


func pluck() -> void:
	_trembles = 1.0
	(_current as StringPose).pull = 0.0


## tie is where it ends while it is tight, back the x its loop goes up to, climbed the px since the last tick
func step(tie: Vector2, back: float, climbed: float, delta: float) -> void:
	var last := _current as StringPose
	if _fresh or tie.distance_squared_to(last.tie) > TELEPORT * TELEPORT:
		restart()
		_edge.forget()
		last = StringPose.new()
		last.tie = tie
		last.strand = tie.x
		last.pull = AWAY
		_swing.snap(0.0)
	_next.tie = tie
	_next.back = back
	if is_nan(held_at):
		_draw_up(last, delta)
	else:
		_hold(last, climbed, delta)
	_shake(last, delta)
	_bend(last, delta)
	_next = capture(_next)


func _bend(last: StringPose, delta: float) -> void:
	_edge.look(get_world_2d().direct_space_state, _next.tie, maxf(_next.tie.y - minf(looks_up, length), sky))
	var lies := _edge.at.is_finite() and (last.bent == 0.0 or _edge.at.is_equal_approx(last.edge))
	_next.edge = _edge.at if lies else last.edge
	_next.side = _edge.side if lies else last.side
	_next.bent = move_toward(last.bent, float(lies), delta / (LIES if lies else SLIPS))
	if _edge.under.is_finite():
		var up := _next.tie.y - _edge.under.y
		if _next.pull >= up and _next.pull < AWAY:
			if last.pull < up:
				caught.emit(_edge.at if _edge.at.is_finite() else _edge.under)
			_next.pull = AWAY


func _hold(last: StringPose, climbed: float, delta: float) -> void:
	_reels = 0.0
	_next.loose = maxf(last.loose + climbed, 0.0)
	_next.held = minf(last.held + delta / TAKES, 1.0)
	_next.strand = held_at + (last.strand - held_at) * (1.0 - _next.held) / maxf(1.0 - last.held, 0.01)


func _draw_up(last: StringPose, delta: float) -> void:
	_reels = minf(_reels + reel_gain * delta, reel)
	_next.loose = maxf(last.loose - _reels * delta - maxf(_next.tie.y - last.tie.y, 0.0), 0.0)
	if _next.loose == 0.0 and last.loose > 0.0:
		_trembles = 0.5
	_next.held = maxf(last.held - delta / TAKES, 0.0)
	_next.strand = _next.tie.x + (last.strand - last.tie.x) * exp(-STRAIGHTENS * delta)


func _shake(last: StringPose, delta: float) -> void:
	_time += delta
	_trembles = maxf(_trembles - delta * 3.2, 0.0)
	_swing.frequency = clampf(5.0 / sqrt(_next.loose * 0.5 + 1.0), 0.5, 2.0)
	_swing.value -= (_next.strand - last.strand) * 0.8
	_next.sway = _swing.step(0.0, delta)
	_next.lean = lean
	_next.bow = (lean * 0.35 + 2.2 * sin(_time * 1.3)) * (1.0 - _next.held)
	_next.shake = _trembles * 2.6 * sin(_time * 88.0)
	_next.pull = minf(last.pull + pull_speed * delta, AWAY)


func _paint(_canvas: CanvasItem, shown: StringPose) -> void:
	var depth := shown.loose * 0.5
	# x of the front strand where it passes the tie
	var end := lerpf(shown.tie.x, shown.strand, maxf(shown.held, smoothstep(0.0, SLACK, depth)))
	_trace_up(shown, end)
	if depth > 1.0:
		_trace_loop(shown, end, depth)
		draw_polyline(_down, Color(Color.BLACK, color.a), EDGE)
	draw_polyline_colors(_up, _edges, EDGE)
	if depth > 1.0:
		draw_polyline(_down, color, 1.0)
	draw_polyline_colors(_up, _tones, 1.0)
	if knot > 0.0 and shown.held < 1.0:
		draw_circle(_up[0], knot + 1.0, Color.BLACK)
		draw_circle(_up[0], knot, Color(color, 1.0))
	_behind.queue_redraw()


func _paint_behind() -> void:
	if (_shown as StringPose).loose > 2.0:
		_behind.draw_polyline(_far, Color(Color.BLACK, color.a), EDGE)
		_behind.draw_polyline(_far, color.darkened(0.4), 1.0)


func _trace_up(shown: StringPose, end: float) -> void:
	var bends := BENDS * (1.0 - shown.held) + 0.01
	for i in POINTS:
		var share := _shares[i]
		var up := share * length
		var x := lerpf(end, shown.strand, smoothstep(0.0, bends, up)) - shown.lean * share
		_up[i] = Vector2(x + shown.bow * sin(share * PI) + shown.shake * sin(share * PI * 5.0), shown.tie.y - up)
	if shown.bent > 0.0:
		_lay_over(shown, end)
	if shown.pull < length + PULL:
		_run_up(shown.pull)
	elif _is_lit:
		_light(AWAY)


func _lay_over(shown: StringPose, end: float) -> void:
	var high := maxf(shown.tie.y - shown.edge.y, 1.0)
	var is_over := false
	for i in POINTS:
		var up := _shares[i] * length
		var at := Vector2(lerpf(end, shown.edge.x, up / high) + shown.shake * sin(up / high * PI), shown.tie.y - up)
		if up >= high:
			var past := (up - high) / SLACK_FOR
			var hangs := sin(minf(past * 3.0, 1.0) * PI) * HANGS_DOWN
			at = Vector2(shown.edge.x + shown.side * HANGS_OUT * (1.0 - exp(-past * 5.0)) + shown.bow + 3.0 * exp(-past) * sin(past * 7.0), at.y + hangs)
			if is_led:
				at.x = lerpf(at.x, _up[i].x, smoothstep(high, length, up))
			if not is_over:
				is_over = true
				at = shown.edge
		_up[i] = _up[i].lerp(at, shown.bent)


func _run_up(pull: float) -> void:
	_light(pull)
	for i in POINTS:
		var up := _shares[i] * length
		var off := (up - pull) / PULL
		if absf(off) < 1.0:
			_up[i].x += 4.0 * (1.0 - off * off) * sin(off * 9.0) * smoothstep(0.0, BENDS, up)


## brighter where the pull is
func _light(pull: float) -> void:
	_is_lit = pull < AWAY
	for i in POINTS:
		var up := _shares[i] * length
		var off := (up - pull) / PULL
		var bright := maxf(1.0 - off * off, 0.0)
		var there := clampf(color.a * (1.0 - fades * _shares[i]) + bright, 0.0, 1.0)
		_tones[i] = Color(color.lerp(Color.WHITE, bright), there)
		_edges[i] = Color(Color.BLACK, there * lerpf(1.0, SOFT, smoothstep(-4.0, 2.0, up - head)))


func _trace_loop(shown: StringPose, end: float, depth: float) -> void:
	var apart := APART * 0.5 * (1.0 if shown.back >= shown.strand else -1.0)
	var aslant := clampf(shown.sway / depth, -MOST_ASLANT, MOST_ASLANT) * depth
	for i in LOOP:
		# down from the tie to the lowest point, then the same way up behind
		var turn := PI * 0.5 * i / (LOOP - 1)
		var deep := sin(turn)
		var swung := aslant * deep * deep
		var y := shown.tie.y + depth * deep
		_down[i] = Vector2(end + apart * (1.0 - cos(turn)) + swung, y)
		_far[i] = Vector2(lerpf(shown.back, end + apart * (1.0 + cos(turn)), deep) + swung, y)
