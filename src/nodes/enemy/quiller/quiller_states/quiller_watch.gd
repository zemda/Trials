class_name QuillerWatch
extends FSMState


func update(_delta: float) -> void:
	var player: Player = host.get_player()
	if player != null and host.vision.sees_player:
		host.face(player.global_position)


func _transition() -> int:
	return states.AIM if host.sees_target() else states.NONE
