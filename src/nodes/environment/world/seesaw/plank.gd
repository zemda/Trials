class_name Plank
extends RigidBody2D

signal rocked(force: float)

const EXTRA_GRAVITY := Vector2(0.0, 50.0)
const LEVELLING_TORQUE := 50.0
const PIN_OFFSET := Vector2(0.07, -1.684)
const STILL := 0.06
const STEEP := 0.5

var _spin := 0.0


func attach_to_chain(hook: PhysicsBody2D) -> void:
	var joint := PinJoint2D.new()
	joint.node_a = hook.get_path()
	joint.node_b = get_path()
	joint.softness = 0.0
	joint.bias = 0.2
	add_child(joint)
	joint.position = PIN_OFFSET


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	state.apply_central_force(EXTRA_GRAVITY)
	state.apply_torque(-state.transform.get_rotation() * LEVELLING_TORQUE)
	var lean := absf(state.transform.get_rotation())
	if _spin * state.angular_velocity < 0.0 and lean > STILL:
		rocked.emit(minf(lean / STEEP, 1.0))
	_spin = state.angular_velocity
