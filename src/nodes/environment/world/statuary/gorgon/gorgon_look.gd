class_name GorgonLook
extends MaskLook

const HER := &"her"
const SPOTS := &"spots"
const MOST := 3

## from her place
@export var hall := Rect2(-768.0, -640.0, 768.0, 640.0)

var veil := Rect2()

var _room := Rect2()

@onready var _light: ShaderMaterial = $Light.material


func _ready() -> void:
	super()
	_room = Rect2(get_parent().get_parent().global_position + hall.position, hall.size)
	_light.set_shader_parameter(HER, global_position)


func _physics_process(_delta: float) -> void:
	pass


func lights(point: Vector2) -> bool:
	return is_open and _room.has_point(point) and not veil.has_point(point)


func fall_on(spots: Array[Rect2]) -> void:
	var places := PackedVector3Array()
	for spot in spots:
		places.append(Vector3(spot.get_center().x, spot.end.y, spot.size.x * 0.5))
	places.resize(MOST)
	_light.set_shader_parameter(SPOTS, places)


func _look_around() -> void:
	pass


func _draw() -> void:
	pass
