class_name SeenThrough
extends Polygon2D
## Lies behind a hole in the wall, is cut to it and stays back when the view moves past it.

const AGE := &"age"
const OVER := 4.0
const AFTER_THROBS := 1

## 0 lies in the wall, 1 is as far as the sky
@export_range(0.0, 1.0, 0.05) var away := 0.3

var _heart: Heartbeat
var _cut := Transform2D()

@onready var _home := position
@onready var _hole: Polygon2D = get_parent()
@onready var _skin := material as ShaderMaterial


func _ready() -> void:
	process_priority = AFTER_THROBS
	texture_offset = texture.get_size() / 2.0
	if _skin == null:
		return
	_heart = Heartbeat.of(self)
	_skin.set_shader_parameter(&"tones", Sheet.shrink(texture))
	_skin.set_shader_parameter(&"thin_tones", Sheet.shrink(_skin.get_shader_parameter(&"thin") as Texture2D))


func _process(_delta: float) -> void:
	if _skin != null:
		_skin.set_shader_parameter(AGE, minf(_heart.age, OVER))
	var view := get_viewport().get_camera_2d()
	if view != null:
		var at := _hole.global_position
		global_position = (_hole.to_global(_home) + (view.get_screen_center_position() - at) * away).round()
	if _cut != transform:
		_cut = transform
		polygon = _cut.affine_inverse() * _hole.polygon
