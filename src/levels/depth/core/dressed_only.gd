class_name DressedOnly
extends Node2D


func _ready() -> void:
	if GameOptions.depth_quality() == DepthQuality.OFF:
		queue_free()
