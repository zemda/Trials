extends RefCounted
## Two straight arms: hands sprung towards the mode's targets in world space, or held exactly where they grip. A free
## hand stays within reach of its shoulder, a gripping one within the longer grip reach.

const Damped2 := preload("res://core/rig/spring2.gd")
const Intent := preload("res://core/rig/rig_intent.gd")

var hands := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var reach := 8.0
var grip_reach := 12.0

var _springs: Array[Damped2] = [Damped2.new(10.0, 0.55), Damped2.new(10.0, 0.55)]
var _facing := 1.0


func _init(arm_reach: float, arm_grip_reach: float) -> void:
	reach = arm_reach
	grip_reach = arm_grip_reach


func reset(shoulders: PackedVector2Array, rest: Vector2) -> void:
	for i in 2:
		_springs[i].snap(shoulders[i] + rest)
		hands[i] = _springs[i].value


func kick(i: int, impulse: Vector2) -> void:
	_springs[i].kick(impulse)


func update(intent: Intent, shoulders: PackedVector2Array, carried: Vector2, delta: float) -> void:
	if intent.facing != _facing:
		_facing = intent.facing
		_springs.reverse()
	for i in 2:
		var spring := _springs[i]
		if intent.gripping[i] == 1:
			spring.snap(intent.hands[i])
		else:
			spring.value += carried
			spring.frequency = intent.hand_follow
			spring.damping = intent.hand_bounce
			spring.step(intent.hands[i], delta)
		var limit := grip_reach if intent.gripping[i] == 1 else reach
		hands[i] = shoulders[i] + (spring.value - shoulders[i]).limit_length(limit)
