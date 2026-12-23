class_name StageGate
extends StaticBody2D
## A gate that falls shut behind him in the take. After it, it goes up for his old self.

signal shut

const TILE := 16.0
const ART: Texture2D = preload("res://assets/sprites/stage/village/3.5_gate.svg")
## px of it that stay in sight when it is up
const TIPS := 8.0

@export var stage: TakeStage
## tiles, its place is the middle of its floor
@export var size := Vector2(2.0, 7.0)
## px behind it he has to be, in the way of the take
@export var falls_behind := 28.0
@export var falls_in := 0.22
## 1 he goes through to the right, -1 to the left
@export var way := 1.0
## px his old self is before it when it goes up
@export var opens_before := 190.0
## once behind him it never opens again
@export var stays := false

## 1 open
var _open := 1.0
var _is_down := false

@onready var _shape: CollisionShape2D = $Shape
@onready var _thud: AudioStreamPlayer2D = $Thud


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	var box := RectangleShape2D.new()
	box.size = size * TILE
	_shape.shape = box
	_shape.position = Vector2(0.0, size.y * TILE * -0.5)
	stage.began.connect(reset)
	reset()


func reset() -> void:
	if stays and _is_down:
		return
	_set_down(stage.cast.knows_anyone())
	_open = 0.0 if _is_down else 1.0
	queue_redraw()


func _physics_process(delta: float) -> void:
	if stage.cast.knows_anyone():
		var puppet := stage.cast.puppets[0]
		_set_down(not (puppet.figure.visible and not puppet.is_held and absf(puppet.global_position.x - global_position.x) < opens_before))
	elif not _is_down and (stage.player.global_position.x - global_position.x) * way > size.x * TILE * 0.5 + falls_behind:
		_set_down(true)
		_thud.play()
		stage.player.camera.shake(3.0, 0.2)
		shut.emit()
	var wants := 0.0 if _is_down else 1.0
	if _open != wants:
		_open = move_toward(_open, wants, delta / falls_in)
		queue_redraw()


func _set_down(is_down: bool) -> void:
	_is_down = is_down
	_shape.set_deferred(&"disabled", not is_down)


func _draw() -> void:
	var art := ART.get_size()
	draw_texture(ART, Vector2(art.x * -0.5, -art.y - (size.y * TILE - TIPS) * _open))
