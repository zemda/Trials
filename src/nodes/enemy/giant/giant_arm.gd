class_name GiantArm
extends Node2D
## The arm between his shoulder and the palm. It is heavy: the shoulder heaves first, the hand hangs back, and stone crumbles from the joints.

@export var upper := 230.0
@export var lower := 245.0
## to which side the elbow bends
@export var elbow := Vector2.DOWN
@export_group("Weight")
## Hz and damping of the shoulder that lifts it all
@export var heave := Vector2(0.9, 0.45)
## px the shoulder goes down under a tenth of its full pull
@export var strain := 16.0
## Hz and damping of the hand in the wrist
@export var wrist := Vector2(1.6, 0.35)
## rad the hand sinks when the arm pulls
@export var sag := 0.05

var _shoulder := RigSpringVector.new()
var _bend := RigSpring.new()
var _last_pace := 0.0

@onready var _root := position
@onready var _upper: Sprite2D = $Upper
@onready var _lower: Sprite2D = $Lower
@onready var _hand: Sprite2D = $Hand
@onready var _joints: Array[CPUParticles2D] = [$Upper/Crumbs, $Lower/Crumbs, $Hand/Crumbs]
@onready var _grind: StoneGrind = $Hand/Grind


func _ready() -> void:
	_shoulder.frequency = heave.x
	_shoulder.damping = heave.y
	_bend.frequency = wrist.x
	_bend.damping = wrist.y


func follow(palm: StoneLift, delta: float) -> void:
	var pull := (palm.pace - _last_pace) / delta
	_last_pace = palm.pace
	var effort := clampf(pull / 160.0, -1.0, 1.0)
	_shoulder.step(Vector2(-0.35, 1.0) * effort * strain, delta)
	_bend.step(-effort * sag, delta)
	_pose(palm)


func settle(palm: StoneLift) -> void:
	_last_pace = 0.0
	_shoulder.snap(Vector2.ZERO)
	_bend.snap(0.0)
	_grind.hush()
	_pose(palm)
	for part: Node2D in [self, _upper, _lower, _hand]:
		part.reset_physics_interpolation()


func hand_place() -> Vector2:
	return _hand.global_position


## what is loose goes on falling when he has stopped
func crumble(pace: float) -> void:
	_grind.follow(pace)
	for joint in _joints:
		joint.emitting = absf(pace) > 20.0


func _pose(palm: StoneLift) -> void:
	var root := _shoulder.value
	var tip := palm.wrist() - _root
	var middle := TwoBone.joint(root, tip, upper, lower, elbow)
	_upper.position = root
	_upper.rotation = (middle - root).angle()
	_lower.position = middle
	_lower.rotation = (tip - middle).angle()
	_hand.position = tip
	_hand.rotation = _bend.value
