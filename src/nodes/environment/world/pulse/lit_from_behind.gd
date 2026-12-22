class_name LitFromBehind
extends Node
## Light stands behind the sheet it hangs on, and every beat of the heart runs through it from below.

const AGE := &"age"
const FROM := &"from"
const LAMP := &"lamp"
const LEFT := &"left"
const THIN := &"thin"
const OVER := 4.0

@export var light: LightBehind

var _hurt_at := Vector2.ZERO
var _since_hurt := INF
var _heart: Heartbeat

@onready var _sheet: Sprite2D = get_parent()
@onready var _plane := _sheet.get_viewport() as VistaPlane
@onready var _skin := _sheet.material as ShaderMaterial
@onready var _deep: Vector2 = _skin.get_shader_parameter(FROM)
@onready var _halls := TurningHalls.of(self)


func _ready() -> void:
	light.apply(_skin)
	_name_tones()
	_heart = Heartbeat.of(self)
	_heart.hurt.connect(_on_hurt)
	if _halls != null:
		_halls.turned.connect(func() -> void: _on_hurt(_halls.mirror.upright()))


func _process(delta: float) -> void:
	_since_hurt += delta
	var since_beat := _heart.age + Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second
	var is_hurt := _since_hurt < since_beat
	_skin.set_shader_parameter(AGE, minf(_since_hurt if is_hurt else since_beat, OVER))
	_skin.set_shader_parameter(FROM, _hurt_at if is_hurt else _deep)
	_skin.set_shader_parameter(LAMP, _on_sheet(light.behind(_plane)))
	_skin.set_shader_parameter(LEFT, light.left_at(_plane.view_center()))


func _name_tones() -> void:
	_skin.set_shader_parameter(&"tones", Sheet.shrink(_sheet.texture))
	var thin := _skin.get_shader_parameter(THIN) as Texture2D
	if thin != null:
		_skin.set_shader_parameter(&"thin_tones", Sheet.shrink(thin))


func _on_hurt(world: Vector2) -> void:
	if not can_process():
		return
	if _halls != null and _halls.mirror.is_copy(world):
		world = _halls.mirror.flip * world
	_since_hurt = 0.0
	_hurt_at = _on_sheet(_plane.behind(world))


func _on_sheet(texel: Vector2) -> Vector2:
	var on_sprite := _sheet.get_transform().affine_inverse() * texel - _sheet.get_rect().position
	return on_sprite + _sheet.region_rect.position if _sheet.region_enabled else on_sprite
