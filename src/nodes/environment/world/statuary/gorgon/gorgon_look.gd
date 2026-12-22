class_name GorgonLook
extends MaskLook
## Her look fills the whole hall and falls straight on her spots. Only what hangs before her face is out of it.

const WASH := 0.16
const BEAM := 0.3

## from her place
@export var hall := Rect2(-768.0, -640.0, 768.0, 640.0)

## what a snake before her face keeps dark
var veil := Rect2()

var _beams: Array[PackedVector2Array] = []
var _room := Rect2()


func _ready() -> void:
	super()
	_room = Rect2(get_parent().get_parent().global_position + hall.position, hall.size)


func _physics_process(_delta: float) -> void:
	pass


func lights(point: Vector2) -> bool:
	return is_open and _room.has_point(point) and not veil.has_point(point)


## where her look falls straight, everywhere
func fall_on(spots: Array[Rect2]) -> void:
	_beams.clear()
	for spot in spots:
		_beams.append(PackedVector2Array([global_position, Vector2(spot.end.x, spot.end.y), Vector2(spot.position.x, spot.end.y)]))
	queue_redraw()


func _look_around() -> void:
	queue_redraw()


func _draw() -> void:
	draw_set_transform_matrix(global_transform.affine_inverse())
	var bright := Color(light, WASH)
	var dim := Color(light, WASH * 0.35)
	draw_polygon([_room.position, Vector2(_room.end.x, _room.position.y), _room.end, Vector2(_room.position.x, _room.end.y)], [dim, bright, bright, dim])
	for beam in _beams:
		draw_colored_polygon(beam, Color(light, BEAM))
