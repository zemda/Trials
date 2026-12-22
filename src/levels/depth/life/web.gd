class_name Web
extends Node2D
## Heavy cloth without an end, it comes over a drum and runs down in folds.

const BENDS := 5
const COLUMNS := 44
const ROWS := 9

@export var texture: Texture2D
@export var width := 200.0
## px it falls below the axis of the drum
@export var fall := 420.0
@export var drum := 40.0
## px per second
@export var speed := 12.0
## corner of the picture it starts with
@export var start := Vector2.ZERO
## share it is wider at its lower end
@export var flare := 0.1
## how often each goes across, where it starts, how deep it is and how far it wanders
@export var folds: Array[Vector4] = [Vector4(2.3, 0.4, 1.0, 1.2), Vector4(4.1, 2.0, 0.6, -1.6), Vector4(7.4, 4.0, 0.34, 2.4)]
@export var tone := 1.0

var _run := 0.0
var _shown := -1
var _corners := PackedVector2Array()
var _uvs := PackedVector2Array()
var _moved := PackedVector2Array()
var _colors := PackedColorArray()
var _triangles := PackedInt32Array()


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for row in BENDS + ROWS + 1:
		var bent := minf(row / float(BENDS), 1.0) * PI * 0.5
		var hung := maxf(row - BENDS, 0.0) / ROWS
		for column in COLUMNS + 1:
			_add_corner(column / float(COLUMNS), bent, hung)
			if row > 0 and column > 0:
				var corner := row * (COLUMNS + 1) + column
				var above := corner - COLUMNS - 1
				_triangles.append_array(PackedInt32Array([above - 1, above, corner - 1, above, corner, corner - 1]))
	_moved = _uvs.duplicate()


func _process(delta: float) -> void:
	_run = fposmod(_run + speed * delta, texture.get_height())
	if int(_run) != _shown:
		_shown = int(_run)
		queue_redraw()


func _draw() -> void:
	var gone := _shown / float(texture.get_height())
	for i in _uvs.size():
		_moved[i].y = _uvs[i].y - gone
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _triangles, _corners, _colors, _moved, PackedInt32Array(), PackedFloat32Array(), texture.get_rid())


func _add_corner(across: float, bent: float, hung: float) -> void:
	var deep := 0.0
	var turned := 0.0
	var whole := 0.0
	for fold in folds:
		var at := across * fold.x * TAU + fold.y + fold.w * hung
		deep += sin(at) * fold.z
		turned += cos(at) * fold.z
		whole += fold.z
	var loose := lerpf(0.12, 1.0, pow(hung, 0.6))
	var x := (across - 0.5) * width * (1.0 + flare * hung)
	var y := -cos(bent) * drum + hung * fall
	_corners.append(Vector2(x, y))
	_uvs.append(Vector2(start.x + across * width + deep * loose * 4.0, start.y + bent * drum + hung * fall + deep * loose * 5.0) / texture.get_size())
	var lit := pow(0.54 - 0.46 * turned / whole * loose, 1.5) * 2.4
	var shade := tone * lit * (0.4 + 0.7 * cos(bent - 0.6))
	_colors.append(Color(shade, shade, shade))
