class_name BloodSign
extends Sprite2D
## red at the edge of the picture while the blood is out of it, the more the nearer

## tiles beyond the edge from where on it shows
@export var reach := 24.0
## tiles it reaches into the picture
@export var depth := 3.5
## tiles it comes into the picture behind rock, before he can see it
@export var covered := 0.0

@onready var _blood := get_parent() as Node as Wave
@onready var _player: Player = GameManager.get_player()


func _ready() -> void:
	visible = false


func _process(_delta: float) -> void:
	var clock := _blood.clock
	if clock == null or not _blood.visible or not clock.area().has_point(_player.global_position):
		visible = false
		return
	var screen := get_viewport_rect().size
	var seen := get_viewport().get_canvas_transform().affine_inverse() * Rect2(Vector2.ZERO, screen)
	var way := Vector2.from_angle(_blood.global_rotation)
	# how far the picture is from its front, along its way
	var half := (seen.size * 0.5).dot(way.abs())
	var gap := (seen.get_center() - _blood.global_position).dot(way) - half
	var near := 1.0 - gap / (reach * RoomClock.TILE)
	visible = gap > -covered * RoomClock.TILE and near > 0.0
	if not visible:
		return
	var deep := depth * RoomClock.TILE
	var across := (seen.size).dot(way.orthogonal().abs())
	global_position = seen.get_center() - way * (half - deep * 0.5)
	global_rotation = way.angle()
	scale = Vector2(deep, across) / texture.get_size()
	modulate.a = minf(near, 1.0)
