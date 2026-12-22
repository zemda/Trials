class_name DressedOnly
extends Node2D
## A piece of the depth look set straight into a level, gone with depth off.


func _ready() -> void:
	if GameOptions.depth_quality() == DepthQuality.OFF:
		queue_free()
