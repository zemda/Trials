class_name RigSpringVector
extends RefCounted
## The vector twin of spring.gd, same integration.

var value := Vector2.ZERO
var velocity := Vector2.ZERO
var frequency := 4.0
var damping := 0.7


func _init(hz := 4.0, ratio := 0.7, start := Vector2.ZERO) -> void:
	frequency = hz
	damping = ratio
	value = start


func step(target: Vector2, delta: float) -> Vector2:
	var omega := TAU * frequency
	var stiffness := omega * omega
	velocity = (velocity + delta * stiffness * (target - value)) / (1.0 + delta * 2.0 * damping * omega + delta * delta * stiffness)
	value += delta * velocity
	return value


func kick(impulse: Vector2) -> void:
	velocity += impulse


func snap(to: Vector2) -> void:
	value = to
	velocity = Vector2.ZERO
