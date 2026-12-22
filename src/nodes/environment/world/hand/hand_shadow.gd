class_name HandShadow
extends CanvasGroup
## The shadow of the hand on the wall behind the place it is going to strike. It shrinks and gets sharp as the hand comes closer.

@export var figure: BoneHandFigure
@export var from_size := 1.75
@export var from_soft := 20.0
@export var to_soft := 2.5
@export_range(0.0, 1.0) var darkest := 0.86

var _shapes: Array[Sprite2D] = []


func _ready() -> void:
	visible = false


## share of the way it has come, at is where the wrist ends
func fall_on(at: Vector2, share: float) -> void:
	if _shapes.is_empty():
		_copy_shapes()
	visible = share > 0.0
	var size := lerpf(from_size, 1.0, share)
	position = at - figure.wrist * size + Vector2(0.0, -46.0 * (1.0 - share))
	scale = Vector2(size, size)
	var parts := figure.parts()
	for i in parts.size():
		_shapes[i].transform = parts[i].transform
	var shader := material as ShaderMaterial
	shader.set_shader_parameter(&"soft", lerpf(from_soft, to_soft, share))
	shader.set_shader_parameter(&"dark", darkest * smoothstep(0.0, 0.45, share))


func _copy_shapes() -> void:
	for part in figure.parts():
		var shape := Sprite2D.new()
		shape.texture = part.texture
		shape.centered = false
		shape.offset = part.offset
		add_child(shape)
		_shapes.append(shape)
