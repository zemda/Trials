class_name GorgonSpot
extends Node2D
## A round spot where her look falls straight. Who throws it back from here hits what is named, a flag rises beside him.
## Its place is on the floor.

const GLEAM := &"gleam"
const HIGH := 44.0

## what turns to stone, nothing is her own face
@export var snakes: Array[GorgonSnake] = []
@export_range(8.0, 96.0, 1.0) var radius := 30.0
## lights up after the hit
@export var flag: Checkpoint
## a thin ray that jumps out of it towards her as long as nobody has thrown a look back
@export var glint: GorgonRay

@export_storage var is_used := false

var _gleam := 0.0

@onready var _disc: Sprite2D = $Disc


func _ready() -> void:
	show_flag()


func holds(body: Rect2) -> bool:
	return absf(body.get_center().x - global_position.x) <= radius and absf(body.end.y - global_position.y) < HIGH


## halfway to her it dies
func beckon(her: Vector2) -> void:
	if glint != null:
		glint.fly(global_position, [global_position.lerp(her, 0.5)])


func box() -> Rect2:
	return Rect2(global_position - Vector2(radius, 0.0), Vector2(radius * 2.0, 0.0))


## the flag takes him as soon as it is there
func use(by: Player) -> void:
	is_used = true
	gleam(0.0)
	show_flag()
	if flag != null:
		flag.body_entered.emit(by)


func show_flag() -> void:
	_disc.visible = not is_used
	if flag != null:
		flag.visible = is_used
		flag.set_deferred(&"monitoring", is_used)


## with one before it only that one would turn to stone
func gleam(amount: float, barred_by: GorgonSnake = null) -> void:
	var shines := amount if barred_by == null else 0.0
	if not is_equal_approx(shines, _gleam):
		_gleam = shines
		_disc.set_instance_shader_parameter(GLEAM, shines)
	for snake in snakes:
		snake.gleam(amount if barred_by == null or snake == barred_by else 0.0)
