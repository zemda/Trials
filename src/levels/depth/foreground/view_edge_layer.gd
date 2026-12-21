class_name ViewEdgeLayer
extends DepthLayer

## Scene repeated along one edge of the view.
@export var piece_scene: PackedScene
@export var count := 8
## Width after which the pieces repeat, wider than the view and a piece together.
@export var period := 1000.0
## Where the pieces sit in the view, from its top (0) to its bottom (1).
@export var band := Vector2(0.5, 1.0)
## Height after which the pieces repeat in the world, 0 keeps them on the view band. Above 0 they hang from beyond the top of the view, so it must exceed the view and two pieces.
@export var period_y := 0.0
## How far the top of a hanging piece may come into the view before it is gone.
@export var reveal := 64.0
@export var size_range := Vector2(0.8, 1.4)
## Pixels per second the pieces drift to the right.
@export var drift := 6.0
@export var seed_value := 1

var _pieces: Array[Node2D] = []
var _holders: Array[Node2D] = []
var _lanes := PackedFloat32Array()
var _spots := PackedFloat32Array()
var _rows := PackedFloat32Array()
var _time := 0.0


func _ready() -> void:
	super()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in count:
		var piece := piece_scene.instantiate() as Node2D
		var size := rng.randf_range(size_range.x, size_range.y)
		piece.scale = Vector2(size if rng.randf() < 0.5 else -size, size)
		var holder := Node2D.new()
		holder.add_child(piece)
		add_child(holder)
		_holders.append(holder)
		_pieces.append(piece)
		_spots.append(period * (i + rng.randf()) / count)
		_rows.append(period_y * fposmod(i * 0.618 + rng.randf() * 0.2, 1.0))
		_lanes.append(rng.randf_range(band.x, band.y))


func build(context: DepthContext) -> void:
	for piece in _pieces:
		if piece is ForegroundFade:
			piece.watch = context.watch


func _process(delta: float) -> void:
	_time += delta
	var viewport := get_viewport()
	var center := view_center(viewport)
	var height := viewport.get_visible_rect().size.y / viewport.get_canvas_transform().get_scale().y / depth_scale
	for i in _holders.size():
		var x := wrapf(_spots[i] + drift * _time - center.x, -period * 0.5, period * 0.5)
		var y := (_lanes[i] - 0.5) * height
		if period_y > 0.0:
			y = wrapf(_rows[i] - center.y, -period_y * 0.5, period_y * 0.5)
			_hang(_holders[i], y + height * 0.5)
		_holders[i].position = Vector2(center.x + x, center.y + y)


# a piece whose cut top shows inside the view would float, so it is gone before that
func _hang(holder: Node2D, top_inside: float) -> void:
	holder.modulate.a = 1.0 - smoothstep(0.0, reveal, top_inside)
	holder.visible = holder.modulate.a > 0.0
