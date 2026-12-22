class_name StoneSkin
extends RigSnapshot
## His figure as stone, lit by his eyes like everything of stone.

const STONE := preload("res://assets/shaders/stone/rig_stone.tres")
const FIGURE := preload("res://nodes/player/rig/tinted_rig.tscn")
const LOOK := &"look"
const EYES := &"eyes"
const RIM := &"rim"
const PIVOT := &"pivot"
const SETTLES := 40


func _init() -> void:
	super()
	top_level = false
	z_as_relative = true
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_INHERIT
	material = STONE


## what he looks like with this speed, standing without any
static func pose_of(host: Node, speed: Vector2, facing: float) -> RigPose:
	var figure := FIGURE.instantiate() as TintedRig
	host.add_child(figure)
	var rig := figure.rig
	rig.input.on_floor = speed == Vector2.ZERO
	rig.reset_pose(Vector2.ZERO, facing)
	rig.input.velocity = speed
	for i in SETTLES:
		rig.step(1.0 / 60.0)
	var settled := RigPose.new()
	settled.copy_from(rig.view.current_pose())
	figure.free()
	return settled


## between two ticks of a figure that moves
func show_between(from: RigPose, to: RigPose) -> void:
	pose.blend(from, to, Engine.get_physics_interpolation_fraction() if get_tree().physics_interpolation else 1.0)
	_canvas.queue_redraw()


func light(eyes: Vector2, look: float, pivot: Vector2) -> void:
	set_instance_shader_parameter(EYES, eyes)
	set_instance_shader_parameter(LOOK, look)
	set_instance_shader_parameter(PIVOT, pivot)


## world y above which he is not stone yet
func climb_to(y: float) -> void:
	set_instance_shader_parameter(RIM, y)
