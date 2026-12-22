class_name StageGate
extends StaticBody2D
## A gate that falls shut behind him in the take. After it, it goes up for his old self.

signal shut

const TILE := 16.0
const IRON := Color(0.46, 0.44, 0.42)
const DARK := Color(0.1, 0.1, 0.12)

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
	var tall := size.y * TILE
	var wide := size.x * TILE
	draw_set_transform(Vector2(wide * -0.5, 0.0))
	draw_rect(Rect2(0.0, -tall, wide, tall), DARK)
	var low := -tall * _open
	for i in 5:
		var x := wide * (i + 0.5) / 5.0
		draw_line(Vector2(x, -tall), Vector2(x, low), IRON, 2.0)
	for i in 4:
		var y := low - 10.0 - 26.0 * i
		if y > -tall:
			draw_line(Vector2(0.0, y), Vector2(wide, y), IRON, 3.0)
