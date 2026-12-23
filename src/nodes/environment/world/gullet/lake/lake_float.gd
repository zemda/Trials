class_name LakeFloat
extends AnimatableBody2D

signal placed

const TILE := Lake.TILE

## in tiles
@export var size := Vector2(12.0, 0.75)
## tiles its top stands out of the water
@export var freeboard := 0.5

var speed := 0.0
## the lake's, below zero while it hangs from a turned ceiling
var up := 1.0

var _home_x := 0.0


func _ready() -> void:
	_home_x = position.x
	($Shape as FittedShape).fit(size * TILE)
	var lake := Lake.around(self)
	if lake == null:
		push_error("%s is in no lake" % name)
		return
	lake.join(self)


func run(lake: Lake, goal: float, change: float, delta: float) -> bool:
	var before := speed
	speed = move_toward(speed, goal, change)
	var room := (lake.size.x - size.x) * TILE / 2.0
	var to := global_position.x + (before + speed) / 2.0 * TILE * delta
	var held := clampf(to, lake.global_position.x - room, lake.global_position.x + room)
	if held != to:
		speed = 0.0
	var moved := held != global_position.x
	global_position.x = held
	return moved


func lie_on(lake: Lake) -> void:
	var depth := lake.size.y * TILE
	var out := depth / 2.0 + (freeboard - size.y / 2.0) * TILE
	global_position.y = lake.global_position.y - depth / 2.0 - lake.under * out
	up = lake.under
	placed.emit()


func go_home() -> void:
	speed = 0.0
	position.x = _home_x
	reset_physics_interpolation()
