extends Enemy

@export var white_sprite: bool = true


func shot_down() -> void:
	queue_free()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var moving := velocity != Vector2.ZERO
	if white_sprite:
		sprite.play(&"run1" if moving else &"idle1")
	else:
		sprite.play(&"run2" if moving else &"idle2")
