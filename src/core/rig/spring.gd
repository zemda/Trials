class_name RigSpring
extends RefCounted
## A damped spring on one number, stepped with implicit Euler so a stiff spring stays stable at any tick rate.

var value := 0.0
var velocity := 0.0
## Natural frequency in Hz.
var frequency := 4.0
## 1 settles without overshoot, lower values wobble.
var damping := 0.7


func _init(hz := 4.0, ratio := 0.7, start := 0.0) -> void:
	frequency = hz
	damping = ratio
	value = start


func step(target: float, delta: float) -> float:
	var omega := TAU * frequency
	var stiffness := omega * omega
	velocity = (velocity + delta * stiffness * (target - value)) / (1.0 + delta * 2.0 * damping * omega + delta * delta * stiffness)
	value += delta * velocity
	return value


func kick(impulse: float) -> void:
	velocity += impulse


func snap(to: float) -> void:
	value = to
	velocity = 0.0
