extends "res://tests/routes/level17_deep_moves.gd"
## Level 17 "Cinderdeep"


func _init() -> void:
	super("res://levels/level17/Level17.tscn")
	leg("ash ledge", _ash_ledge)
	leg("staircase", _staircase, Vector2(52.5, 38.0))
	leg("the well", _well, Vector2(98.5, 14.0))
	leg("ember gate", _ember_gate, Vector2(125.5, 14.0))
	leg("span", _span, Vector2(147.5, 14.0))
	leg("chimney", _chimney, Vector2(200.5, 44.0))
	leg("heavy plate", _heavy_plate, Vector2(222.5, 14.0))
	leg("crossfire", _crossfire, Vector2(247.5, 11.0))
	leg("fire walk", _fire_walk, Vector2(312.5, 38.0))


func _ash_ledge() -> bool:
	return await play_first_ledge() and await walk_to_the_checkpoint()


func _staircase() -> bool:
	return await play_staircase() and await walk_on_to(98.0) and await walk_to_the_checkpoint()


func _well() -> bool:
	return await play_well() and await walk_on_to(125.0) and await walk_to_the_checkpoint()


func _ember_gate() -> bool:
	return await play_gate() and await walk_on_to(148.0) and await walk_to_the_checkpoint()


func _span() -> bool:
	return await play_span_to_pillar() and await play_span_to_ledge() and await walk_on_to(195.0) and await play_drop() \
			and await walk_to_the_checkpoint()


func _chimney() -> bool:
	return await play_chimney_low() and await play_chimney_high() and await walk_on_to(219.0) and await walk_to_the_checkpoint()


func _heavy_plate() -> bool:
	return await play_heavy_plate() and await walk_to_the_checkpoint()


func _crossfire() -> bool:
	return await play_tunnel() and await play_crossfire() and await walk_on_to(311.0) and await walk_to_the_checkpoint()


func _fire_walk() -> bool:
	return await play_fire_walk() and await hop_to_the_exit() and await run_on_to_the_checkpoint(1)
