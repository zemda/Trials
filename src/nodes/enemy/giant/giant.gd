class_name Giant
extends Node2D
## A giant of stone kneels at the end of the street, his open palm is a piece of the floor.
## It lifts whoever stands on it up to his face, but only as long as he does not look at the giant.

## s until his stone has gone dark
const FADE := 0.3
const LOOK := &"look"
const EYES := &"eyes"

## what he has to look at to stop him
@export var heart: Marker2D
@export var palm: GiantPalm
@export var arm: GiantArm
@export var head: GiantHead

var _gaze: PlayerGaze
var _look := 0.0
var _player: Player
var _stones: Array[Sprite2D] = []


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	# the palm moves before he does
	process_physics_priority = -20


func _ready() -> void:
	_gaze = PlayerGaze.of(self)
	_player = GameManager.get_player()
	_stones.assign(find_children("*", "Sprite2D").filter(func(part: Sprite2D) -> bool: return part.material != null))
	reset()


func _physics_process(delta: float) -> void:
	var seen := _sees_him()
	_look = 1.0 if seen else maxf(_look - delta / FADE, 0.0)
	if seen:
		palm.halt()
	else:
		palm.move(delta, _player)
		arm.follow(palm, delta)
		head.follow(palm, delta)
	arm.crumble(palm.pace)


func _process(_delta: float) -> void:
	for stone in _stones:
		stone.set_instance_shader_parameter(LOOK, _look)
		stone.set_instance_shader_parameter(EYES, _gaze.eyes())


# from below his hand counts as well, whoever rides on it only has to look away from the rest
func _sees_him() -> bool:
	return _gaze.sees(heart.global_position) or (not palm.holds(_player) and _gaze.sees(palm.tail()))


func reset() -> void:
	palm.reset()
	arm.settle(palm)
	head.settle(palm)
	_look = 0.0
