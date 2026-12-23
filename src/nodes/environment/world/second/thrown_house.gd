class_name ThrownHouse
extends Node2D
## tips over by a quarter with every step of its clock, whoever is inside goes along upright and falls from where it leaves him

## px he may be moved to the side when he does not fit where the turn puts him
const NUDGE := 24
const WAYS: Array[Vector2] = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]

@export var shake_strength := 4.0
@export var shake_time := 0.3

var _player: Player:
	get:
		return GameManager.get_player()
var _quarters := 0.0
var _holding := false
var _mask := 0
## in the frame, where it took him and where it will leave him
var _taken_at := Vector2.ZERO
var _left_at := Vector2.ZERO
var _taken_when := 0.0
var _feet := Vector2.ZERO
## his body as it lies across until the house has turned
var _across := PhysicsShapeQueryParameters2D.new()

@onready var clock: JumpClock = $Clock
@onready var _frame: Node2D = $Frame
@onready var _thud: AudioStreamPlayer2D = $Thud


func _ready() -> void:
	var body := _player.body_rect().size
	var box := RectangleShape2D.new()
	box.size = Vector2(body.y, body.x) - Vector2.ONE
	_across.shape = box
	_across.exclude = [_player.get_rid()]
	clock.moved.connect(_tip)


func _exit_tree() -> void:
	_let_go()


## what he cannot go through, also while the house holds him
func stopped_by() -> int:
	return _mask if _holding else _player.collision_mask


## the nearest place to that one where he fits when the house has turned
func free_spot(middle: Vector2) -> Vector2:
	var space := get_world_2d().direct_space_state
	_across.collision_mask = stopped_by()
	for far in NUDGE + 1:
		for way in WAYS:
			_across.transform = Transform2D(0.0, middle + way * far)
			if space.intersect_shape(_across, 1).is_empty():
				return _across.transform.origin
	push_warning("%s has no room for him at %s" % [name, middle])
	return middle


func _tip(ticks: int) -> void:
	var to := clock.steps_at(ticks)
	if to == _quarters:
		return
	if not _holding and not _player.is_dead and clock.holds(_player.body_rect()):
		_take()
	var fell := to > _quarters
	var back_at_once := absf(to - _quarters) > 0.5
	_quarters = to
	# it gathers speed like all that falls
	var share := to - floorf(to)
	_frame.rotation = (floorf(to) + share * share) * PI / 2.0
	if _holding:
		var spot := _taken_at.lerp(_left_at, absf(to - _taken_when))
		_player.global_position = _frame.to_global(spot) + _feet
	if share == 0.0:
		_rest(fell)
	if back_at_once:
		reset_physics_interpolation()


func _take() -> void:
	var middle := _player.body_rect().get_center()
	_mask = _player.collision_mask
	_holding = true
	_taken_when = _quarters
	_taken_at = _frame.to_local(middle)
	_left_at = _frame.to_local(free_spot(middle))
	_feet = _player.global_position - middle
	_player.launch(Vector2.ZERO)
	_player.hook.cleanup_current_hook()
	_player.collision_mask = 0
	_player.fsm.steps_itself = false


func _rest(fell: bool) -> void:
	# or he would still collide with where it was
	_frame.propagate_call(&"force_update_transform")
	if _player.is_dead:
		# a death comes from the middle of the physics step, no shape may change there
		_frame.propagate_call.call_deferred(&"settle")
	else:
		_frame.propagate_call(&"settle")
	if fell:
		_thud.play()
		_player.camera.shake(shake_strength, shake_time)
	_let_go()


func _let_go() -> void:
	if not _holding:
		return
	_holding = false
	_player.collision_mask = _mask
	_player.fsm.steps_itself = true
