class_name MaskHinge
extends Node
## The hook in its ring turns a mask round, whoever stood in its light is behind its eyes then.

signal turned

@export var mask: Mask
@export var ring: HookPoint

@onready var _first := mask.side()


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)


func _ready() -> void:
	ring.area_entered.connect(_on_ring_entered)


func reset() -> void:
	if mask.side() != _first:
		mask.turn_round()


func _on_ring_entered(area: Area2D) -> void:
	if area.is_in_group(GrappleAnchor.GROUP):
		mask.turn_round()
		turned.emit()
