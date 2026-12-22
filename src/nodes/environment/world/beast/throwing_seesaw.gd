class_name ThrowingSeesaw
extends AnimatableBody2D
## Its near end is up. What falls on that throws whoever stands on the other end.

signal threw

const FEET := 3.0
const THICK := 6.0

@export var house: TurnedSet
@export var crate: PushedCrate
## px from end to end, and how high its middle is over the floor
@export var length := 160.0
@export var height := 16.0
## px/s, 620 is 12 tiles
@export var throws := 620.0
## px from its far end that are thrown
@export var far_end := 72.0
@export var tips_in := 0.08

var _tipped := 0.0
var _is_hit := false

@onready var _shape: CollisionShape2D = $Shape


func _ready() -> void:
	process_physics_priority = 6
	var box := RectangleShape2D.new()
	box.size = Vector2(length, THICK)
	_shape.shape = box
	house.went_back.connect(_go_back)
	house.stage.cast.round_began.connect(_go_back)
	_go_back()


func _go_back() -> void:
	_tipped = 0.0
	_is_hit = false
	_lean()
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if not house.is_turned:
		return
	if _is_hit:
		if _tipped < 1.0:
			_tipped = minf(_tipped + delta / tips_in, 1.0)
			_lean()
		crate.global_position.y = _surface(crate.global_position.x) - crate.side / 2.0
	elif absf(crate.global_position.x - global_position.x) < length / 2.0 and crate.global_position.y + crate.side / 2.0 >= _surface(crate.global_position.x):
		_is_hit = true
		crate.lies()
		_throw(house.stage.player)


func _throw(player: Player) -> void:
	var along := player.global_position.x - global_position.x
	if player.is_dead or not player.is_on_floor() or along > length / 2.0 + 4.0 or along < length / 2.0 - far_end:
		return
	if absf(player.global_position.y + FEET - _surface(player.global_position.x)) > 10.0:
		return
	player.launch(Vector2(player.velocity.x, -throws))
	threw.emit()


func _slope() -> float:
	return asin(height / (length / 2.0)) * (1.0 - 2.0 * _tipped)


func _surface(x: float) -> float:
	return global_position.y + tan(_slope()) * (x - global_position.x) - THICK / 2.0


## its near end is on the left, whichever way up it hangs
func _lean() -> void:
	global_transform = Transform2D(_slope() * (1.0 if house.is_turned else -1.0), global_position)


func _draw() -> void:
	draw_rect(Rect2(-length / 2.0, -THICK / 2.0, length, THICK), Color(0.6, 0.48, 0.34))
	draw_circle(Vector2.ZERO, 5.0, Color(0.85, 0.65, 0.42))
	draw_rect(Rect2(length / 2.0 - far_end, -THICK / 2.0, far_end, THICK), Color(0.85, 0.65, 0.42), false, 1.0)
