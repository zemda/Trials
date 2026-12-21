extends "res://tests/routes/level18_hazards.gd"
## Level 18 "Rift"

const LEE_EDGE := 13.5
const RAIL_RELEASE := 224.0
const SHUTTLE_RELEASE := 299.0
const CRYSTAL_DELAY := 0
const PLUG_DELAY := 0
const RECALL_DELAY := 0
const GALLERY_EDGE := 589.5
const AROUND_EDGE := 855.5


func _init() -> void:
	super("res://levels/level18/Level18.tscn")
	shot_tolerance_deg = 4.0
	leg("drift", _drift)
	leg("rail", _rail, Vector2(196.5, 19))
	leg("shuttle", _shuttle, Vector2(240.5, 21))
	leg("crystals", _crystals, Vector2(333.5, 21))
	leg("sink", _sink, Vector2(444.5, 22))
	leg("recall", _recall, Vector2(500.5, 49))
	leg("ward", _ward, Vector2(586.5, 49))
	leg("orbit", _orbit, Vector2(778.5, 47))


func play_rail_ride(release_x: float) -> bool:
	return await play_rail(202.5, Vector2(211, 15), release_x, 230.0, 22.0, 234.0, 249.0)


func play_shuttle_ride(release_x: float) -> bool:
	return await play_shuttle(247.5, Vector2(254, 13), 256.0, release_x, 22.0, 327.0, 339.0)


func play_first_crossing(delay: int) -> bool:
	return await play_crystals(338.5, delay, 357.0, 22.0, 368.0, 393.0)


func play_gallery(edge: float) -> bool:
	return await play_head_on(edge, Vector2(650.5, 56), 56.0, 632.0, 661.0)


func play_to_the_orbit() -> bool:
	return await play_glide(783.75, 44.0, 802.0, 815.0) and await play_lift_and_dash(814.5, 832.0, 40.0, 843.0, 857.0)


func play_orbit(edge: float) -> bool:
	return await play_to_the_orbit() and await play_around(edge, 870.0, 35.5, 34.0, 844.0, 853.0)


func _drift() -> bool:
	if not await play_lee(LEE_EDGE) or not await play_slingshot(71.5) or not await walk_on_to(101.5):
		return false
	if not await play_over_the_well(102.3, 0):
		return false
	return await walk_on_to(131.5) and await play_glide(131.5, 16.0, 150.0, 163.0) and await play_glide(161.5, 20.0, 182.0, 203.0) \
			and await walk_to_the_checkpoint()


func _rail() -> bool:
	return await play_rail_ride(RAIL_RELEASE) and await walk_to_the_checkpoint()


func _shuttle() -> bool:
	return await play_shuttle_ride(SHUTTLE_RELEASE) and await walk_to_the_checkpoint()


func _crystals() -> bool:
	if not await play_first_crossing(CRYSTAL_DELAY):
		return false
	return await play_saw_crossing(391.5, Vector2(411, 20), 22.0, 417.0, 23.0, 430.0, 453.0) and await walk_to_the_checkpoint()


func _sink() -> bool:
	return await play_sink(PLUG_DELAY) and await play_lift(472.2, 35.0, 478.0) and await play_drop(486.6, 50.0, 486.0, 507.0) \
			and await walk_to_the_checkpoint()


func _recall() -> bool:
	if not await play_pocket(513.4, 515.2, RECALL_DELAY):
		return false
	return await walk_on_to(533.0) and await play_glide(559.5, 50.0, 576.0, 591.0) and await walk_to_the_checkpoint()


func _ward() -> bool:
	guarding = true
	var played := await play_gallery(GALLERY_EDGE) and await play_ferry(659.5, 693.0, Vector2(702.5, 56)) \
			and await play_head_on(711.5, Vector2(740.5, 52), 52.0, 730.0, 743.0) \
			and await play_glide(741.5, 48.0, 760.0, 785.0) and await walk_to_the_checkpoint()
	guarding = false
	return played


func _orbit() -> bool:
	return await play_orbit(AROUND_EDGE) and await play_glide_to_exit(844.5, -1)
