class_name HuntHound
extends StoneHound

const FROM := &"from"
const TURNED := &"turned"
const GAPE := &"gape"
const CALLED := &"called"
const STONE := 110.0
const GLOWS := 0.8
const DARK_EYES := -0.44
const POSES := 8
const BOUND := 100.0

@onready var _flank: Marker2D = $Art/Flank
@onready var _shade: Sprite2D = $Art/Shade


func light(_eyes: Vector2, seen: bool) -> void:
	var stone := 1.0 if seen else held
	_art.set_instance_shader_parameter(FROM, _flank.global_position)
	_art.set_instance_shader_parameter(TURNED, STONE * stone)
	_art.set_instance_shader_parameter(CALLED, 1.0 - stone)
	_art.set_instance_shader_parameter(GAPE, lerpf(GLOWS, DARK_EYES, stone))
	_step(posmod(floori(along / BOUND * POSES), POSES))


func _step(pose: int) -> void:
	var row := pose * _art.region_rect.size.y
	if _art.region_rect.position.y != row:
		_art.region_rect.position.y = row
		_shade.region_rect.position.y = row
