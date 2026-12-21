extends "res://tests/routes/level19_moves.gd"
## Level 19 "Pale Chapel"

const CHECKPOINTS: Array[Vector2] = [Vector2(22.5, 9), Vector2(67.5, 60), Vector2(2.5, 80), Vector2(3.5, 101), Vector2(3.5, 128), Vector2(11.5, 150), Vector2(27.5, 164), Vector2(34.5, 178), Vector2(65.5, 178)]


func _init() -> void:
	super("res://levels/level19/Level19.tscn")
	leg("glass nave", _glass_nave)
	leg("bell shaft", _bell_shaft, CHECKPOINTS[0])
	leg("ward and the rail", _ward_and_rail, CHECKPOINTS[1])
	leg("twin tiers", _twin_tiers, CHECKPOINTS[2])
	leg("recall pocket", _recall_pocket, CHECKPOINTS[3])
	leg("pit and plate", _pit_and_plate, CHECKPOINTS[4])
	leg("spring wall", _spring_wall, CHECKPOINTS[5])
	leg("mirror and veil", _mirror_and_veil, CHECKPOINTS[6])
	leg("inverted nave", _inverted_nave, CHECKPOINTS[7])
	leg("crypt well", _crypt_well, CHECKPOINTS[8])


func _glass_nave() -> bool:
	return await play_nave_crusher() and await play_nave_jump() and await walk_to_the_checkpoint()


func _bell_shaft() -> bool:
	return await play_saw() and await play_high_glass() and await play_nave_crushers() and await play_bell_shaft() \
			and await walk_to_the_checkpoint()


func _ward_and_rail() -> bool:
	return await play_ward_glide() and await play_rail() and await walk_to_the_checkpoint()


func _twin_tiers() -> bool:
	return await play_tier_crusher() and await play_tier_spikes() and await play_glass_bridge() and await walk_to_the_checkpoint()


func _recall_pocket() -> bool:
	return await play_pocket_crusher() and await play_recall_pocket() and await play_stairwell()


func _pit_and_plate() -> bool:
	return await play_plate_hall() and await walk_to_the_checkpoint()


func _spring_wall() -> bool:
	return await play_spring_wall() and await walk_to_the_checkpoint()


func _mirror_and_veil() -> bool:
	return await play_veil_hall() and await walk_to_the_checkpoint()


func _inverted_nave() -> bool:
	return await play_inverted_nave() and await play_saw_overhead() and await walk_to_the_checkpoint()


func _crypt_well() -> bool:
	return await play_crypt_well()
