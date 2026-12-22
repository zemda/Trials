class_name StringWatch
extends Node
## The hands up there feel when he pulls his string, and strike where he did it.

## none is only for those who call
@export var string: OwnString
## they take turns
@export var hands: Array[BoneHand]
## s until the shadow lies there
@export var feels_after := 0.4
## heights between which they feel it, the upper first
@export var feels_between := Vector2(-INF, INF)
## in there they do not feel it, such as another way beside theirs
@export var quiet: ReferenceRect
## when all of them are busy they come for him as soon as one is free, if he still hangs there
@export var remembers := false

var _left := -1.0
var _place := Vector2.ZERO


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	if string != null:
		string.pulled.connect(feel)


func reset() -> void:
	_left = -1.0


func _physics_process(delta: float) -> void:
	if _left < 0.0:
		return
	_left -= delta
	if _left < 0.0:
		_strike()


## somebody has pulled a string there
func feel(at: Vector2) -> void:
	if at.y < feels_between.x or at.y > feels_between.y:
		return
	if quiet != null and quiet.get_global_rect().has_point(at):
		return
	_place = at
	_left = feels_after


func _strike() -> void:
	for hand in hands:
		if hand.is_resting():
			hand.strike(_ground_under(_place))
			return
	if remembers and string != null and string.is_held():
		_left = 0.0


func _ground_under(at: Vector2) -> Vector2:
	var space := hands[0].get_world_2d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters2D.create(at + Vector2(0.0, -4.0), at + Vector2(0.0, 900.0), 1))
	return hit["position"] if not hit.is_empty() else at
