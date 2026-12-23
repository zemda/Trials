class_name HungStone
extends AnimatableBody2D
## A disc on its chain, a broken beam. A hand that comes up under it takes it along, unless he stands under it.
## Its place is the middle of its underside.

const OUT_OF_SIGHT := 900.0

@export var size := Vector2(80.0, 24.0)
@export var hands: Array[StoneLift] = []
## what its chain hangs from, from its place. Without it two chains run up out of sight
@export var hook := Vector2.ZERO

var _gaze: PlayerGaze
var _look := 1.0

@onready var _home := global_position.y
@onready var _art: Node2D = $Art
@onready var _bar: NinePatchRect = $Art/Bar
@onready var _chain: Line2D = $Art/Chain


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	# after the hands, before him
	process_physics_priority = -19


func _ready() -> void:
	_gaze = PlayerGaze.of(self)
	var box := RectangleShape2D.new()
	box.size = size
	var shape: CollisionShape2D = $Shape
	shape.shape = box
	shape.position.y = -size.y * 0.5
	_bar.size = size
	_bar.position = Vector2(-size.x * 0.5, -size.y)
	_chain.points = _links(0.0)


func _physics_process(_delta: float) -> void:
	var y := _home
	for hand in hands:
		var line := hand.floor_line()
		if absf(line.get_center().x - global_position.x) < (line.size.x + size.x) * 0.5:
			y = minf(y, hand.top())
	_art.position.y = global_position.y - y
	if y != global_position.y:
		global_position.y = y
		_slacken()


func _process(delta: float) -> void:
	_look = move_toward(_look, 1.0 if _gaze.sees(global_position) else 0.0, delta / SeenStone.FADE)
	_bar.set_instance_shader_parameter(GiantHand.LOOK, _look)
	_bar.set_instance_shader_parameter(GiantHand.EYES, _gaze.eyes())


func reset() -> void:
	global_position.y = _home
	_art.position.y = 0.0
	_slacken()
	reset_physics_interpolation()


func _slacken() -> void:
	_chain.points = _links(_home - global_position.y)


func _links(lifted: float) -> PackedVector2Array:
	var end := Vector2(size.x * 0.5 - 8.0, 6.0 - size.y)
	var up := Vector2(end.x, lifted - OUT_OF_SIGHT)
	if hook != Vector2.ZERO:
		return PackedVector2Array([Vector2(-end.x, end.y), hook + Vector2(0.0, lifted), end])
	return PackedVector2Array([Vector2(-end.x, end.y), Vector2(-up.x, up.y), up, end])
