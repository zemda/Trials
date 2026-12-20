class_name CloudLayer
extends DepthPlane

@export var cloud: PackedScene
@export var count := 8
## Width after which the clouds repeat, wider than the view and a cloud together.
@export var period := 1000.0
## Where the clouds sit in the view, from its top (0) to its bottom (1).
@export var band := Vector2(0.5, 1.0)
@export var size_range := Vector2(0.8, 1.4)
## Pixels per second the clouds drift to the right.
@export var drift := 6.0
@export var seed_value := 1

var _clouds: Array[Node2D] = []
var _lanes := PackedFloat32Array()
var _spots := PackedFloat32Array()
var _time := 0.0


func _ready() -> void:
	super()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in count:
		var piece := cloud.instantiate() as Node2D
		var size := rng.randf_range(size_range.x, size_range.y)
		piece.scale = Vector2(size if rng.randf() < 0.5 else -size, size)
		add_child(piece)
		_clouds.append(piece)
		_spots.append(period * (i + rng.randf()) / count)
		_lanes.append(rng.randf_range(band.x, band.y))


func _process(delta: float) -> void:
	_time += delta
	var viewport := get_viewport()
	var center := view_center(viewport)
	var height := viewport.get_visible_rect().size.y / viewport.get_canvas_transform().get_scale().y / depth_scale
	for i in _clouds.size():
		var x := wrapf(_spots[i] + drift * _time - center.x, -period * 0.5, period * 0.5)
		_clouds[i].position = Vector2(center.x + x, center.y + (_lanes[i] - 0.5) * height)
