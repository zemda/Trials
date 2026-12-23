class_name Doorstep
extends Marker2D
## he falls in from the sky once, after that he comes back here

@export var house: WalkingHouse


func _physics_process(_delta: float) -> void:
	if WalkingHouse.mount() != house:
		return
	LevelManager.of(self).player_start_point.position = house.global_position + Vector2(position.x, position.y - house.build.top())
	set_physics_process(false)
