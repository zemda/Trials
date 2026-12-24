extends "res://tests/routes/level19_moves.gd"
## Level 19 "Pale Chapel"

const PLATE_HALL := Vector2(3.5, 128)
const PORTAL := Vector2(58.5, 286)
const STAIRS := Vector2(159.5, 320)
const SLABS := Vector2(154.5, 197)
const PANES := Vector2(90.5, 226)


func _init() -> void:
	super("res://levels/level19/Level19.tscn")
	leg("glass nave to the recall pocket", _the_first_halls)
	leg("plate hall to the crypt portal", _down_to_the_portal, PLATE_HALL)
	new_leg("under the chapel", _under_the_chapel, PORTAL)
	new_leg("the tower", _the_tower, STAIRS)
	new_leg("the slabs and the fall", _slabs_and_fall, SLABS)
	new_leg("four panes and the door", _panes_and_door, PANES)


func _the_first_halls() -> bool:
	return await _glass_nave() and await _bell_shaft() and await _ward_and_rail() and await _twin_tiers() and await _recall_pocket()


func _down_to_the_portal() -> bool:
	return await _pit_and_plate() and await _spring_wall() and await _mirror_and_veil() and await _inverted_nave() \
			and await play_crypt_well() and await play_crypt_portal() and await walk_to_the_checkpoint()


func _under_the_chapel() -> bool:
	return await play_high_and_deep() and await play_stair_he_holds() and await play_place_for_two() and await play_moth_holes() \
			and await play_where_he_walked() and await walk_to_the_checkpoint()


func _the_tower() -> bool:
	return await play_nails() and await play_two_mirrors() and await play_one_second() and await play_rosary() \
			and await play_up_to_the_slabs() and await walk_to_the_checkpoint()


func _slabs_and_fall() -> bool:
	return await play_stone() and await play_ride() and await play_giving_floor() and await play_one_breath() \
			and await play_blow() \
			and await walk_to_the_checkpoint()


func _panes_and_door() -> bool:
	return await play_four_panes() and await play_door()


func _glass_nave() -> bool:
	return await play_nave_crusher() and await play_nave_jump() and await stand_at(22.5)


func _bell_shaft() -> bool:
	return await play_saw() and await play_high_glass() and await play_nave_crushers() and await play_bell_shaft() \
			and await stand_at(67.5)


func _ward_and_rail() -> bool:
	return await play_ward_glide() and await play_rail() and await stand_at(2.5)


func _twin_tiers() -> bool:
	return await play_tier_crusher() and await play_tier_spikes() and await play_glass_bridge() and await stand_at(3.5)


func _recall_pocket() -> bool:
	return await play_pocket_crusher() and await play_recall_pocket() and await play_stairwell()


func _pit_and_plate() -> bool:
	return await play_plate_hall() and await stand_at(11.5)


func _spring_wall() -> bool:
	return await play_spring_wall() and await stand_at(27.5)


func _mirror_and_veil() -> bool:
	return await play_veil_hall() and await stand_at(34.5)


func _inverted_nave() -> bool:
	return await play_inverted_nave() and await play_saw_overhead()
