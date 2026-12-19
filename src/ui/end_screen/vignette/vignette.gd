class_name Vignette
extends Node2D

@onready var chest: RewardChest = %RewardChest


func _ready() -> void:
	$Camera2D.make_current()
