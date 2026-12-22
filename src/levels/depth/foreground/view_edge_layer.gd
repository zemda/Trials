class_name ViewEdgeLayer
extends DepthLayer

enum Grows { FROM_ABOVE, FROM_BELOW, FROM_SIDES, FLOATS }

## px from what the player must see at which a piece goes and at which it comes back
const CLEARANCE := 48.0
const RETURN := 72.0
## px beyond the view that count as in it, for a view that starts to move
const BESIDE := 32.0
## px from the player and the things around him over which it goes at once
const TOUCH := 16.0
## seconds it takes to go and to come back
const GOING := 0.2
const COMING := 0.7
## seconds it takes at least, also when something is suddenly there
const HURRIED := 0.1
## seconds it must be able to stay when it comes
const STAY := 0.5
## seconds over which the speed of the view is evened out
const STEADY := 0.05
## a slower frame counts as this long, so a piece never goes in one step
const LONGEST_FRAME := 1.0 / 30.0
## a view that moves further than this in one frame was sent there, that says nothing about where it goes
const JUMP := 64.0
## px on both sides of a cave mouth in which a piece stays as it is
const MOUTH := 16.0
const ENDLESS := 100000.0

## Scene repeated along one edge of the view, side pieces are drawn for the left edge and mirrored for the right.
@export var piece_scene: PackedScene
## The piece for the right edge, drawn for the left one too but lit from the other side. The mirrored piece when empty.
@export var far_scene: PackedScene
@export var count := 8
## Distance along the edge after which the pieces repeat, longer than the view and a piece together.
@export var period := 1000.0
## Distance across the edge after which a piece comes round again, the shorter the more of them are in view. 0 keeps the pieces on the view band.
@export var period_across := 0.0
## Where the pieces sit in the view, from its top (0) to its bottom (1).
@export var band := Vector2(0.5, 1.0)
## Where the pieces are rooted beyond the view, only with period_across.
@export var grows := Grows.FROM_ABOVE
## How far the root of a piece may come into the view before it is gone.
@export var reveal := 64.0
## Share of the view height a piece may reach into the view before it fades, so the middle stays free.
@export_range(0.0, 1.0) var reach := 0.35
@export var size_range := Vector2(0.8, 1.4)
## Pieces from above and below come mirrored too, off when their light would then come from the wrong side.
@export var mirrors := true
## Pixels per second the pieces drift to the right.
@export var drift := 6.0
@export var caves := true
@export var outdoors := true
## World rectangles the pieces stay inside, empty leaves them free.
@export var bounds: Array[Rect2] = []
@export var seed_value := 1
## Where the pieces are rooted, one for each, instead of places by chance. The period has to be longer than the level.
@export var spots := PackedVector2Array()

var _pieces: Array[ForegroundFade] = []
var _spots := PackedVector2Array()
var _shifts := PackedFloat32Array()
var _laps: Array[Vector2i] = []
# 1 for a piece that stands there, 0 for one that made way
var _presence := PackedFloat32Array()
var _across := 0.0
var _context: DepthContext
var _time := 0.0
var _view := Rect2(Vector2.INF, Vector2.ZERO)
# px per second the view moves
var _speed := Vector2.ZERO


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in count:
		var far := far_scene != null and grows == Grows.FROM_SIDES and i % 2 == 1
		var piece := (far_scene if far else piece_scene).instantiate() as ForegroundFade
		var along := period * (i + rng.randf()) / count
		var across := fposmod(i * 0.618 + rng.randf() * 0.2, 1.0)
		if period_across > 0.0:
			var length := piece.area.size.x if grows == Grows.FROM_SIDES else piece.area.size.y
			_across = maxf(period_across, length * size_range.y + reveal / depth_scale)
			across *= _across
		else:
			across = lerpf(band.x, band.y, across)
		_spots.append(Vector2(across, along) if grows == Grows.FROM_SIDES else Vector2(along, across))
		piece.position = _spots[i]
		_pieces.append(piece)
		_laps.append(Vector2i.ZERO)
		_shifts.append(0.0)
		_presence.append(1.0)
		_vary(i)
		add_child(piece)
	if not spots.is_empty():
		_spots = spots
	set_process(drift != 0.0)
	super()


func build(context: DepthContext) -> void:
	_context = context
	# what does not belong in this view is gone at once, not in front of the player
	_view = Rect2(Vector2.INF, Vector2.ZERO)


func _process(delta: float) -> void:
	_time += delta


func _follow_view() -> void:
	super()
	var view := _picture * view_rect(get_viewport())
	var moved := view.get_center() - _view.get_center()
	# nothing that showed is still there
	var elsewhere := not view.intersects(_view)
	_view = view
	var delta := minf(get_process_delta_time(), LONGEST_FRAME)
	if delta <= 0.0 or not moved.length() < JUMP:
		_speed = Vector2.ZERO
	else:
		_speed = _speed.lerp(moved / delta, 1.0 - exp(-delta / STEADY))
	for i in _pieces.size():
		_place(i, view, elsewhere)
		_shade(i, view, INF if elsewhere else delta)


# a piece that comes round again has another size and place on the edge, so the pattern never repeats
func _vary(i: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, i, _laps[i]])
	var size := rng.randf_range(size_range.x, size_range.y)
	var mirrored := i % 2 == 1 if grows == Grows.FROM_SIDES else mirrors and rng.randf() < 0.5
	_pieces[i].scale = Vector2(-size if mirrored else size, size)
	_shifts[i] = rng.randf_range(-0.5, 0.5) if spots.is_empty() else 0.0


func _place(i: int, view: Rect2, elsewhere: bool) -> void:
	var center := view.get_center()
	var half := view.size * 0.5 / depth_scale
	var window := _window(i, half)
	var away := _spots[i] + Vector2(drift * _time, 0.0) - center
	var lap := Vector2i(((away - window.position) / window.size).floor())
	# one that still shows goes out where it stands
	if _pieces[i].visible and not elsewhere:
		lap = _laps[i]
	away -= Vector2(lap) * window.size
	if lap != _laps[i]:
		_laps[i] = lap
		_presence[i] = 0.0
		_pieces[i].modulate.a = 0.0
		_vary(i)
	if period_across <= 0.0:
		away.y = (_spots[i].y * 2.0 - 1.0) * half.y
	_pieces[i].position = center + away + _shift(i, half)


# moves a piece along its edge, but never so far that it comes round again in view
func _shift(i: int, half: Vector2) -> Vector2:
	var piece := _pieces[i]
	var room := Vector2(period, period) - half * 2.0 - piece.area.size * piece.scale.abs()
	if grows == Grows.FROM_SIDES:
		return Vector2(0.0, _shifts[i] * clampf(room.y, 0.0, period / count))
	return Vector2(_shifts[i] * clampf(room.x, 0.0, period / count), 0.0)


# where a piece may be, from the middle of the view: it leaves on one side out of view or faded and comes back on the other
func _window(i: int, half: Vector2) -> Rect2:
	if period_across <= 0.0:
		return Rect2(-period * 0.5, -ENDLESS * 0.5, period, ENDLESS)
	var root := reveal / depth_scale
	match grows:
		Grows.FROM_ABOVE:
			return Rect2(-period * 0.5, root - half.y - _across, period, _across)
		Grows.FROM_BELOW:
			return Rect2(-period * 0.5, half.y - root, period, _across)
		Grows.FROM_SIDES:
			return Rect2(half.x - root if _pieces[i].scale.x < 0.0 else root - half.x - _across, -period * 0.5, _across, period)
	var area := _pieces[i].area
	var tall := maxf(_across, half.y * 2.0 + area.size.y * size_range.y)
	return Rect2(-period * 0.5, -tall * 0.5 - area.get_center().y * _pieces[i].scale.y, period, tall)


func _shade(i: int, view: Rect2, delta: float) -> void:
	var piece := _pieces[i]
	var covered := _picture * (piece.global_transform * piece.area)
	var in_view := _context != null and covered.intersects(view)
	var alpha := 1.0
	if _context == null or not covered.intersects(view.grow(RETURN)):
		_presence[i] = 1.0
	elif not in_view:
		var nearest := view.get_center().clamp(covered.position, covered.end)
		_presence[i] = float(_room(piece, covered) >= CLEARANCE and _in_place(nearest) > 0.0 and _can_stay(piece, covered, view))
		alpha = _presence[i]
	else:
		var shown := covered.intersection(view)
		var ends := _ends(covered, view, piece.scale.x < 0.0)
		# the view by the time a piece that goes now is gone
		var next := Rect2(view.position + _speed * depth_scale * GOING, view.size)
		var root := maxf(ends.x, _ends(covered, next, piece.scale.x < 0.0).x)
		var over := ends.y - reach * view.size.y
		var place := _in_place(shown.get_center())
		var room := _room(piece, covered.intersection(view.merge(next).grow(BESIDE)))
		# in between a piece stays as it is, one that is half gone finishes what is closer
		var goal := roundf(_presence[i])
		if room < CLEARANCE or over > CLEARANCE or root > 0.0 or place < -MOUTH:
			goal = 0.0
		elif room >= RETURN and over <= 0.0 and place > MOUTH and (goal > 0.0 or _can_stay(piece, covered, view)):
			goal = 1.0
		_presence[i] = move_toward(_presence[i], goal, delta / (COMING if goal > 0.0 else GOING))
		# what has not shown yet need not fade out
		if not piece.visible:
			_presence[i] = minf(_presence[i], goal)
		# what is far from the wider strip is far from this one too
		var touch := _room(piece, shown, true) if room < TOUCH and _presence[i] > 0.0 else TOUCH
		alpha = minf(smoothstep(0.0, TOUCH, touch), 1.0 - smoothstep(0.15 * reveal, 0.85 * reveal, ends.x))
		alpha = minf(alpha, smoothstep(0.0, 1.0, _presence[i]))
		if piece.visible or alpha > piece.modulate.a:
			alpha = move_toward(piece.modulate.a, alpha, delta / HURRIED)
	piece.modulate.a = alpha
	piece.visible = in_view and alpha > 0.0


# whether a piece still has its place in the view when that has moved on for a while
func _can_stay(piece: ForegroundFade, covered: Rect2, view: Rect2) -> bool:
	var later := Rect2(view.position + _speed * STAY, view.size)
	var slide := _speed * STAY * (1.0 - depth_scale)
	var there := Rect2(covered.position + slide, covered.size)
	if not there.intersects(later):
		return true
	var ends := _ends(there, later, piece.scale.x < 0.0)
	var shown := there.intersection(later)
	return ends.x <= 0.0 and ends.y <= reach * view.size.y + CLEARANCE and _in_place(shown.get_center()) > -MOUTH \
		and _room(piece, shown, false, slide) >= CLEARANCE


# px between a piece and what the player must see, at most RETURN, slide is how far the piece has moved until then
func _room(piece: ForegroundFade, shown: Rect2, bodies_only := false, slide := Vector2.ZERO) -> float:
	var room := _context.watch.gap(shown, RETURN, bodies_only)
	if room >= RETURN or piece.parts.is_empty():
		return room
	room = RETURN
	for part in piece.parts:
		var spot := _picture * (piece.global_transform * part)
		var seen := Rect2(spot.position + slide, spot.size).intersection(shown)
		if seen.has_area():
			room = minf(room, _context.watch.gap(seen, room, bodies_only))
	return room


# how far the cut root of a piece and its tip have come into the view, a piece that floats has no root
func _ends(covered: Rect2, view: Rect2, mirrored: bool) -> Vector2:
	if period_across <= 0.0:
		return Vector2(-ENDLESS, -ENDLESS)
	var from_start := covered.position - view.position
	var from_end := view.end - covered.end
	match grows:
		Grows.FROM_ABOVE:
			return Vector2(from_start.y, from_start.y + covered.size.y)
		Grows.FROM_BELOW:
			return Vector2(from_end.y, from_end.y + covered.size.y)
		Grows.FROM_SIDES:
			var root := from_end.x if mirrored else from_start.x
			return Vector2(root, root + covered.size.x)
	return Vector2(-ENDLESS, minf(minf(from_start.x, from_end.x) + covered.size.x, minf(from_start.y, from_end.y) + covered.size.y))


# px from a point to the next cave mouth or the end of the bounds, positive where the pieces belong
func _in_place(point: Vector2) -> float:
	var place := INF if bounds.is_empty() else ZoneArea.depth_in(bounds, point)
	if caves and outdoors:
		return place
	var inside := _context.depth_in_walls(point)
	return minf(place, inside if caves else -inside)
