class_name ViewEdgeLayer
extends DepthLayer

enum Grows { FROM_ABOVE, FROM_BELOW, FROM_SIDES, FLOATS }

## px from what the player must see at which a piece starts to fade
const CLEARANCE := 48.0
## px on both sides of a cave mouth in which pieces come and go
const MOUTH := 64.0
const ENDLESS := 100000.0

## Scene repeated along one edge of the view, side pieces are drawn for the left edge and mirrored for the right.
@export var piece_scene: PackedScene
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
## Pixels per second the pieces drift to the right.
@export var drift := 6.0
@export var caves := true
@export var outdoors := true
@export var seed_value := 1

var _pieces: Array[ForegroundFade] = []
var _spots := PackedVector2Array()
var _shifts := PackedFloat32Array()
var _laps: Array[Vector2i] = []
var _across := 0.0
var _context: DepthContext
var _time := 0.0


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in count:
		var piece := piece_scene.instantiate() as ForegroundFade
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
		_vary(i)
		add_child(piece)
	set_process(drift != 0.0)
	super()


func build(context: DepthContext) -> void:
	_context = context


func _process(delta: float) -> void:
	_time += delta


func _follow_view() -> void:
	super()
	var view := view_rect(get_viewport())
	for i in _pieces.size():
		_place(i, view)
		_shade(i, view)


# a piece that comes round again has another size and place on the edge, so the pattern never repeats
func _vary(i: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, i, _laps[i]])
	var size := rng.randf_range(size_range.x, size_range.y)
	var mirrored := i % 2 == 1 if grows == Grows.FROM_SIDES else rng.randf() < 0.5
	_pieces[i].scale = Vector2(-size if mirrored else size, size)
	_shifts[i] = rng.randf_range(-0.5, 0.5)


func _place(i: int, view: Rect2) -> void:
	var center := view.get_center()
	var half := view.size * 0.5 / depth_scale
	var window := _window(i, half)
	var away := _spots[i] + Vector2(drift * _time, 0.0) - center
	var lap := Vector2i(((away - window.position) / window.size).floor())
	away -= Vector2(lap) * window.size
	if lap != _laps[i]:
		_laps[i] = lap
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


func _shade(i: int, view: Rect2) -> void:
	var piece := _pieces[i]
	var covered := piece.global_transform * piece.area
	var shown := covered.intersection(view)
	var alpha := 0.0
	if _context != null and shown.has_area():
		alpha = _rooted(covered, view, piece.scale.x < 0.0) * _in_place(shown.get_center())
	if alpha > 0.0:
		alpha *= smoothstep(0.0, CLEARANCE, _context.watch.gap(shown, CLEARANCE))
	piece.modulate.a = alpha
	piece.visible = alpha > 0.0


# a piece whose cut root shows would float, one that reaches the middle of the view is in the way
func _rooted(covered: Rect2, view: Rect2, mirrored: bool) -> float:
	if period_across <= 0.0:
		return 1.0
	var from_start := covered.position - view.position
	var from_end := view.end - covered.end
	var root := -reveal
	var tip := minf(minf(from_start.x, from_end.x) + covered.size.x, minf(from_start.y, from_end.y) + covered.size.y)
	match grows:
		Grows.FROM_ABOVE:
			root = from_start.y
			tip = root + covered.size.y
		Grows.FROM_BELOW:
			root = from_end.y
			tip = root + covered.size.y
		Grows.FROM_SIDES:
			root = from_end.x if mirrored else from_start.x
			tip = root + covered.size.x
	var limit := reach * view.size.y
	return (1.0 - smoothstep(0.0, reveal, root)) * (1.0 - smoothstep(limit, limit + CLEARANCE, tip))


func _in_place(point: Vector2) -> float:
	if caves and outdoors:
		return 1.0
	var inside := smoothstep(-MOUTH, MOUTH, _context.depth_in_walls(point))
	return inside if caves else 1.0 - inside
