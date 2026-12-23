class_name LitByBeat
extends Node

const AGE := &"age"
const DEEP := &"deep"
const OVER := 4.0

var _age := OVER

@onready var _sheet: Sprite2D = get_parent()
@onready var _skin := _sheet.material as ShaderMaterial
@onready var _deep: Vector2 = _skin.get_shader_parameter(DEEP)
@onready var _halls := TurningHalls.of(self)


func _ready() -> void:
	set_process(false)
	var heart := Heartbeat.of(self)
	# the window in the list of levels has none
	if heart == null:
		return
	heart.beat.connect(func() -> void: _start(_deep))
	heart.hurt.connect(_start_at)
	if _halls != null:
		_halls.turned.connect(func() -> void: _start_at(_halls.mirror.upright()))


func _process(delta: float) -> void:
	_age += delta
	_skin.set_shader_parameter(AGE, _age)
	set_process(_age < OVER)


func _start(from: Vector2) -> void:
	if not can_process():
		return
	_age = 0.0
	_skin.set_shader_parameter(DEEP, from)
	set_process(true)


func _start_at(world: Vector2) -> void:
	if _halls != null and _halls.mirror.is_copy(world):
		world = _halls.mirror.flip * world
	var seen := (_sheet.get_viewport() as VistaPlane).behind(world)
	_start(_sheet.get_transform().affine_inverse() * seen - _sheet.get_rect().position)
