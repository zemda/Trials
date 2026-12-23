class_name SlackWarp
extends Node2D
## A sheet of threads. It stands tight until the loom is spent, then every thread bows as far as it likes.

const GRID := Vector2i(24, 10)

@export var texture: Texture2D
## px a thread bows aside and sinks
@export var bows := Vector2(13.0, 9.0)
## waves over its width, and where they begin
@export var waves := 2.6
@export var phase := 0.0
@export var hz := 0.8
@export_range(0.0, 1.0) var damping := 0.2

var _tight := PackedVector2Array()
var _loose := PackedVector2Array()
var _points := PackedVector2Array()
var _spots := PackedVector2Array()
var _corners := PackedInt32Array()
var _tones := PackedColorArray([Color.WHITE])
var _slack: RigSpring


func _ready() -> void:
	set_process(false)
	_slack = RigSpring.new(hz, damping)
	_weave()
	var beat := get_tree().get_first_node_in_group(OnTheClack.CLOCK) as LoomBeat
	if beat == null:
		return
	beat.fell_silent.connect(set_process.bind(true))
	set_process(beat.is_spent)


func _process(delta: float) -> void:
	var slack := _slack.step(1.0, delta)
	for i in _points.size():
		_points[i] = _tight[i] + _loose[i] * slack
	queue_redraw()
	set_process(_slack.velocity != 0.0)


func _draw() -> void:
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _corners, _points, _tones, _spots, PackedInt32Array(), PackedFloat32Array(), texture.get_rid())


func _weave() -> void:
	for y in GRID.y + 1:
		for x in GRID.x + 1:
			var spot := Vector2(x, y) / Vector2(GRID)
			_spots.append(spot)
			_tight.append(spot * texture.get_size())
			var belly := sin(PI * spot.y)
			var wave := TAU * waves * spot.x + phase
			_loose.append(Vector2(sin(wave + 1.7 * spot.y), 0.5 + 0.5 * sin(1.3 * wave)) * bows * belly)
			if x < GRID.x and y < GRID.y:
				var at := y * (GRID.x + 1) + x
				_corners.append_array([at, at + 1, at + GRID.x + 1, at + 1, at + GRID.x + 2, at + GRID.x + 1])
	_points = _tight.duplicate()
