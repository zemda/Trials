class_name ThinSkin
extends StaticBody2D

signal tore

const GROUP := &"thin_skins"
const TILE := 16.0

## in tiles
@export var size := Vector2(7.0, 1.0)
@export var whole: Texture2D

@export_storage var torn := false
@export_storage var kept_torn := false

@onready var _shape: CollisionShape2D = $Shape
@onready var _whole: Sprite2D = $Whole
@onready var _shreds: Node2D = $Shreds
@onready var _flakes: CPUParticles2D = $Flakes


func _enter_tree() -> void:
	add_to_group(GROUP)
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.KEEPS)


func _ready() -> void:
	var box := RectangleShape2D.new()
	box.size = size * TILE
	_shape.shape = box
	_whole.texture = whole
	($Shreds/Left as Node2D).position.x = -box.size.x / 2.0
	($Shreds/Right as Node2D).position.x = box.size.x / 2.0
	_show()


func tear() -> void:
	tore.emit()
	torn = true
	_flakes.restart()
	_show()
	var halls := TurningHalls.of(self)
	if halls == null:
		return
	for skin: ThinSkin in get_tree().get_nodes_in_group(GROUP):
		if not skin.torn and skin.global_position.distance_to(halls.mirror.flip * global_position) < 1.0:
			skin.tear()


func keep() -> void:
	kept_torn = torn


func reset() -> void:
	torn = kept_torn
	_show()


func _show() -> void:
	_shape.set_deferred(&"disabled", torn)
	_whole.visible = not torn
	_shreds.visible = torn
