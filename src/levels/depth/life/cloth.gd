class_name Cloth
extends Dangle
## A banner or a rag, its picture bends along the chain and darkens where it turns away.

@export var texture: Texture2D
@export var links := 6
@export_range(0.0, 1.0) var fold_shade := 0.5

var _corners := PackedVector2Array()
var _uvs := PackedVector2Array()
var _colors := PackedColorArray()
var _triangles := PackedInt32Array()


func _ready() -> void:
	for i in links:
		add_link(texture.get_height() / float(links))
		_triangles.append_array(PackedInt32Array([2 * i, 2 * i + 1, 2 * i + 2, 2 * i + 1, 2 * i + 3, 2 * i + 2]))
	for i in links + 1:
		_uvs.append_array(PackedVector2Array([Vector2(0.0, i / float(links)), Vector2(1.0, i / float(links))]))
	_corners.resize(_uvs.size())
	_colors.resize(_uvs.size())
	_colors.fill(Color.WHITE)
	settle()


func _process(delta: float) -> void:
	super(delta)
	queue_redraw()


func _draw() -> void:
	var half := texture.get_width() * 0.5
	for i in points.size():
		var along := (points[mini(i + 1, links)] - points[i - 1]).normalized() if i > 0 else Vector2.DOWN
		var side := Vector2(along.y, -along.x) * half
		_corners[2 * i] = points[i] - side
		_corners[2 * i + 1] = points[i] + side
		var shade := clampf(1.0 + along.x * fold_shade * 3.0, 0.4, 1.4)
		_colors[2 * i] = Color(shade, shade, shade)
		_colors[2 * i + 1] = _colors[2 * i]
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _triangles, _corners, _colors, _uvs, PackedInt32Array(), PackedFloat32Array(), texture.get_rid())
