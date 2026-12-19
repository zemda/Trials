class_name Plank
extends RigidBody2D

const EXTRA_GRAVITY := Vector2(0.0, 50.0)
const LEVELLING_TORQUE := 50.0
const PIN_OFFSET := Vector2(0.07, -1.684)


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
