class_name ThickBoards
extends StaticBody2D

signal broke
## he alone is too light
signal held

const GROUP := &"thick_boards"
const FEET := 10.0
const GIVES := 4.0
const BOOM := Vector2(2.0, 0.2)

@export_storage var broken := false

@onready var _shape: CollisionShape2D = $Shape
@onready var _whole: Node2D = $Whole
@onready var _torn: Node2D = $Torn
@onready var _dust: CPUParticles2D = $Dust
@onready var _chips: CPUParticles2D = $Chips


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(SlamShockwave.RECEIVERS)
	add_to_group(LevelManager.RESETS)


func reset() -> void:
	_shape.set_deferred(&"disabled", broken)
	_whole.visible = not broken
	_torn.visible = broken


func box() -> Rect2:
	return _shape.global_transform * _shape.shape.get_rect()


func smash() -> void:
	if broken:
		return
	broken = true
	reset()
	_dust.restart()
	_chips.restart()
	broke.emit()


func slammed(feet: Vector2) -> void:
	if broken or not box().grow(FEET).has_point(feet):
		return
	_dust.restart()
	_whole.position.y = GIVES
	create_tween().tween_property(_whole, ^"position:y", 0.0, BOOM.y)
	GameManager.get_player().camera.shake(BOOM.x, BOOM.y)
	held.emit()
