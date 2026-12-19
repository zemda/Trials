class_name ChainSegment
extends RigidBody2D

var settings_resource: SegmentData


func _ready() -> void:
	if settings_resource == null:
		return
	collision_layer = settings_resource.collision_layer
	collision_mask = settings_resource.collision_mask
	mass = settings_resource.mass
	linear_damp = settings_resource.linear_damp
	angular_damp = settings_resource.angular_damp
