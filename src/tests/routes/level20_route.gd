extends "res://tests/routes/level20_lower.gd"
## Level 20 "Eclipse"

const CHECKPOINTS: Array[Vector2] = [Vector2(52.5, 436), Vector2(60.5, 378), Vector2(30.5, 370), Vector2(19.5, 360), Vector2(54.5, 302), Vector2(7.5, 262), Vector2(38.5, 262), Vector2(21.5, 164)]

var tide_gaps: Dictionary = {}


func _init() -> void:
	super("res://levels/level20/Level20.tscn")
	leg("kindling stair", _kindling_stair)
	leg("loft and chimney", _loft_and_chimney, CHECKPOINTS[0])
	leg("ferris cogs", _ferris_cogs, CHECKPOINTS[1])
	leg("pocket and hour hand", _pocket, CHECKPOINTS[2])
	leg("ember chimney", _ember_chimney, CHECKPOINTS[3])
	leg("shade nave", _shade_nave, CHECKPOINTS[4])
	leg("ram cistern", _ram_cistern, CHECKPOINTS[5])
	leg("updraft flank and gantry", _updraft_flank, CHECKPOINTS[6])
	leg("belfry to the crown", _crown, CHECKPOINTS[7])


func _kindling_stair() -> bool:
	if not await stand_at(4.6):
		return false
	return await play_flight(FLIGHT_ONE) and await walk_to_the_checkpoint()


func _loft_and_chimney() -> bool:
	return await play_turn() and await play_flight(FLIGHT_TWO) and await play_loft() and await play_chimney() \
			and await walk_to_the_checkpoint()


func _ferris_cogs() -> bool:
	return await play_ferris() and await walk_to_the_checkpoint()


func _pocket() -> bool:
	return await play_pocket_crusher() and await play_hour_hand()


func _ember_chimney() -> bool:
	return await play_vents() and await play_slingshot_over() and await walk_to_the_checkpoint()


func _shade_nave() -> bool:
	return await play_climb_to_the_nave() and await play_first_crusher() and await play_glass_jump() and await play_shade_saw() \
			and await play_crusher_pair() and await play_nave_exit()


func _ram_cistern() -> bool:
	return await play_ram()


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
