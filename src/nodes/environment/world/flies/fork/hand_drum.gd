class_name HandDrum
extends Marker2D
## While he only stands and looks a hand strikes here, blow after blow.

@export var hand: BoneHand
## he has to be in there, px round its place
@export var sees := Rect2(-320.0, -200.0, 110.0, 220.0)


func _physics_process(_delta: float) -> void:
	var player := GameManager.get_player()
	if hand.is_resting() and not player.is_dead and sees.has_point(to_local(player.global_position)):
		hand.strike(global_position)
