class_name HeldCue
extends SoundCue

@export var key: StringName


func _ready() -> void:
	(get_parent() as HookPoint).area_entered.connect(_on_held)


func _on_held(area: Area2D) -> void:
	if area.is_in_group(GrappleAnchor.GROUP):
		say(key)
