extends "res://tests/routes/level20_sun.gd"
## Level 20 "Eclipse"

const CHECKPOINTS: Array[Vector2] = [Vector2(19.5, 360), Vector2(7.5, 262), Vector2(21.5, 164), Vector2(65.5, 57), Vector2(3.5, -87), Vector2(59.5, -150)]

## ticks from the bob's pass to the step into the first draft
const SWING_WAIT := 110

var tide_gaps: Dictionary = {}


func _init() -> void:
	super("res://levels/level20/Level20.tscn")
	leg("kindling stair to the hour hand", _stair_to_the_hour_hand)
	leg("ember chimney and shade nave", _chimney_and_nave, CHECKPOINTS[0])
	leg("ram cistern, flank and gantry", _cistern_and_flank, CHECKPOINTS[1])
	leg("belfry to the crown", _crown, CHECKPOINTS[2])
	new_leg("siphons to the moth loft", _siphons_to_the_loft, CHECKPOINTS[3])
	new_leg("crossings and the herd", _crossings_and_herd, CHECKPOINTS[4])
	new_leg("wheel of the sun", _wheel_of_the_sun, CHECKPOINTS[5])


func _stair_to_the_hour_hand() -> bool:
	return await _kindling_stair() and await _loft_and_chimney() and await _ferris_cogs() and await _pocket()


func _chimney_and_nave() -> bool:
	return await _ember_chimney() and await _shade_nave()


func _cistern_and_flank() -> bool:
	return await play_ram() and await stand_at(38.5) and await _await_the_swing() and await _updraft_flank()


## how high he hangs in the first draft when the bob is past depends on the swing he stepped in on
func _await_the_swing() -> bool:
	var bob := pendulum_near(Vector2(45, 245.5))
	var side := [bob.ball_position().x - bob.global_position.x]
	var came_across := func() -> bool:
		var before: float = side[0]
		side[0] = bob.ball_position().x - bob.global_position.x
		return before < 0.0 and side[0] >= 0.0
	if not await until(came_across, 600):
		return fail("the bob never came by")
	await wait(SWING_WAIT)
	return true


func _siphons_to_the_loft() -> bool:
	return await in_a_row([play_sun_lift, play_first_dive, play_lamp_shaft, play_cracked_dive, play_spring_shaft, play_ledge_dive,
			play_breath, play_beat_hall, play_three_hooks, play_falling_ceiling, play_last_chimney, walk_to_the_checkpoint])


func _crossings_and_herd() -> bool:
	return await in_a_row([play_first_trough, play_second_trough, play_loft_spring, play_two_in_one_flight, play_bank_chimney,
			play_herd, play_end_shaft, walk_to_the_checkpoint])


func _wheel_of_the_sun() -> bool:
	return await in_a_row([play_seal_pit, play_boarding, play_slot_seal, play_pier_seal, play_pier_moths, play_last_seal,
			play_into_the_sun])


func _kindling_stair() -> bool:
	if not await stand_at(4.6):
		return false
	return await play_flight(FLIGHT_ONE) and await stand_at(52.5)


func _loft_and_chimney() -> bool:
	return await play_turn() and await play_flight(FLIGHT_TWO) and await play_loft() and await play_chimney() \
			and await stand_at(60.5)


func _ferris_cogs() -> bool:
	return await play_ferris() and await stand_at(30.5)


func _pocket() -> bool:
	return await play_pocket_crusher() and await play_hour_hand()


func _ember_chimney() -> bool:
	return await play_vents() and await play_slingshot_over() and await stand_at(54.5)


func _shade_nave() -> bool:
	return await play_climb_to_the_nave() and await play_first_crusher() and await play_glass_jump() and await play_shade_saw() \
			and await play_crusher_pair() and await play_nave_exit()


func step() -> void:
	await super()
	var tide := get_tree().get_first_node_in_group("tide") as Tide
	if tide != null and is_instance_valid(level):
		var gap := tide.gap_to_player()
		if gap < tide_gaps.get(_leg, INF):
			tide_gaps[_leg] = gap


func _updraft_flank() -> bool:
	return await play_drafts() and await play_headwind() and await play_gantry() and await walk_to_the_checkpoint()


func _crown() -> bool:
	return await play_belfry() and await play_bolt_face() and await play_peg_shaft() and await play_ropes() \
			and await play_crystal() and await play_crown()


## sets the player down on a cell, for the checks that start past the rooms the route plays first
func set_down_at(cell_at: Vector2) -> void:
	for i in 30:
		player().teleport(cell_at * T)
		player().velocity = Vector2.ZERO
		await physics_frames(1)
