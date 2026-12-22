class_name Cough
extends Heartbeat
## one beat of his and what hangs under it stays open, and he is thrown off the floor into its wind

## px around it in which his key is heard
@export var size := Vector2(320.0, 160.0)
## px per s it throws him up
@export var kick := 240.0
## s until it can cough again, for him who fell back out of the wind
@export var rest := 4.0


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func is_tense() -> bool:
	return age >= TENSE and age < INF


# it stays open, nothing tells him to hurry
func is_trembling() -> bool:
	return false


func _answer() -> void:
	if age < rest or not Rect2(global_position - size / 2.0, size).has_point(_player.global_position):
		return
	_beat()
	_player.launch(Vector2(_player.velocity.x, -kick))
