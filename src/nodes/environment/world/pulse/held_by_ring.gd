class_name HeldByRing
extends Node2D
## stuck between the lips of a shut ring, the first beat lets go of it

@export var ring: MuscleRing

@onready var _fall: AnimationPlayer = $Fall


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	ring.turned.connect(_on_turned)


func reset() -> void:
	_fall.play(&"RESET")


func _on_turned(solid: bool) -> void:
	if not solid and _fall.assigned_animation != &"fall":
		_fall.play(&"fall")
