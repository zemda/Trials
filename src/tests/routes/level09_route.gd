extends "res://tests/routes/level09_summit.gd"
## Level 9 "Lode"

const GALLERY_START_TICK := 126
## the upper saws lap in 64 ticks, the lower ones in 51.2, together they repeat after this many
const GALLERY_ROUND := 256
const KENNEL_START_TICK := 0
const KENNEL_JUMP_X := 285.5
const KENNEL_PIT_X := 329.5
const LANE_START_TICK := 6
const LANE_JUMP_X := 364.0
const LANE_DASH_X := 370.0
const LANE_DODGE_DELAY := 2
const CRYSTAL_DELAY := 4
const RAIL_START_TICK := 0
const RAIL_RELEASE := 24.0
const KENNEL_WALLS: Array[float] = [292.0, 301.0, 310.0]
const GAP_SLACK := 10.0
const SLOT_TOP := -20.0
const STAGE_RISE := -50.0
## how far the recipe lifts the shaft's stages past the first and past the second gallery door
const LIFT := -71.0
const HIGH_LIFT := -146.0

var crystal_delay := CRYSTAL_DELAY
var gallery_start_tick := GALLERY_START_TICK
var kennel_start_tick := KENNEL_START_TICK
var lane_start_tick := LANE_START_TICK
var lane_dash := true
var lode_dash_delay := 0
var kennel_pit_x := KENNEL_PIT_X
var lane_dodge_delay := LANE_DODGE_DELAY


func _init() -> void:
	super("res://levels/level09/Level09.tscn")
	shot_tolerance_deg = 5.0
	leg("to the foot of the shaft", _to_the_foot_of_the_shaft)
	new_leg("old workings", _old_workings, Vector2(393.5, 29))
	new_leg("two lines", _two_lines, Vector2(62.5, -113))
	new_leg("ore seams", _ore_seams, Vector2(381.5, -129))
	new_leg("stamps", _stamps, Vector2(102.5, -261))
	new_leg("collapse", _collapse, Vector2(132.5, -300))
	new_leg("round the heart", _round_the_heart, Vector2(381.5, -304))
	new_leg("home", _home, Vector2(254.5, -441))


func _to_the_foot_of_the_shaft() -> bool:
	if not await play_shrine() or not await walk_on_to(72.5) or not await play_crystal_line():
		return false
	if not await play_saw_gallery() or not await walk_on_to(172.5) or not await play_thread():
		return false
	if not await walk_on_to(214.5) or not await play_rail_thread() or not await play_kennel():
		return false
	if not await walk_on_to(347.5) or not await play_crusher_lane():
		return false
	return await walk_to_the_checkpoint()


func _old_workings() -> bool:
	if not await _shaft_stage(0.0) or not await play_lode(STAGE_RISE):
		return false
	if not await play_gallery_door(-62.0):
		return false
	if not await in_room(Vector2(376, -62), true, -6, play_sump) or not await in_room(Vector2(267, -54), true, -6, play_rail):
		return false
	if not await in_room(Vector2(197, -60), true, -6, play_drawers):
		return false
	return await walk_to_the_checkpoint()


func _two_lines() -> bool:
	if not await in_room(Vector2(58, -112), true, -6, play_fork.bind(true)) or not await in_room(Vector2(83, -121), false, -6, play_pick):
		return false
	if not await in_room(Vector2(118, -123), false, -15, play_keeper) or not await in_room(Vector2(187, -129), false, -6, play_plug):
		return false
	if not await in_room(Vector2(267, -130), false, -6, play_beat) or not await in_room(Vector2(338, -128), false, -6, play_order):
		return false
	return await walk_to_the_checkpoint()


func _ore_seams() -> bool:
	if not await play_back_up(-128.0, -141.0):
		return false
	if not await _shaft_stage(2 * STAGE_RISE + LIFT) or not await play_lode(3 * STAGE_RISE + LIFT):
		return false
	if not await play_gallery_door(-233.0):
		return false
	if not await in_room(Vector2(376, -233), true, -6, play_first_seam) or not await in_room(Vector2(325, -229), true, -6, play_burst):
		return false
	if not await in_room(Vector2(244, -235), true, -6, play_den) or not await in_room(Vector2(184, -237), true, -6, play_posts):
		return false
	if not await in_room(Vector2(123, -230), true, -6, play_hub):
		return false
	return await walk_to_the_checkpoint()


func _stamps() -> bool:
	if not await in_room(Vector2(98, -260), true, -7, play_train) or not await in_room(Vector2(16, -260), false, 14, play_jaws):
		return false
	if not await in_room(Vector2(53, -316), false, -18, play_follow):
		return false
	return await walk_to_the_checkpoint()


func _collapse() -> bool:
	if not await in_room(Vector2(136, -299), false, -5, play_brake):
		return false
	if not await in_room(Vector2(212, -303), false, -6, play_props) or not await in_room(Vector2(257, -303), false, -6, play_run):
		return false
	return await walk_to_the_checkpoint()


func _round_the_heart() -> bool:
	if not await play_back_up(-303.0, -316.0):
		return false
	if not await _shaft_stage(4 * STAGE_RISE + HIGH_LIFT) or not await play_lode(5 * STAGE_RISE + HIGH_LIFT):
		return false
	if not await play_across():
		return false
	if not await in_room(Vector2(368, -363), true, -6, play_heart) or not await in_room(Vector2(311, -384), true, -6, play_ladder):
		return false
	if not await in_room(Vector2(289, -430), true, -6, play_ore_field):
		return false
	return await walk_to_the_checkpoint()


func _home() -> bool:
	return await in_room(Vector2(247, -440), true, -6, play_home) and await in_room(Vector2(172, -436), true, -6, play_inner)


func _shaft_stage(rise: float) -> bool:
	return await play_lode(rise) and await play_slot(rise)


func play_shrine() -> bool:
	if not await run_to(13.0):
		return false
	if not await run_and_jump_at(16.0):
		return false
	await apex()
	await dash(Vector2i(1, 0))
	if not await until_landed(50.0, 29.0, 40.0):
		return fail("gap 1")
	if not await run_and_jump_at(40.0):
		return false
	await apex()
	await dash(Vector2i(1, 0))
	if not await until_landed(50.0, 53.0, 66.0):
		return fail("gap 2")
	if not await stand_at(65.0):
		return fail("stand")
	await jump()
	await apex(-40.0)
	await dash(Vector2i(0, -1))
	hold(1)
	return await until_landed(42.0, 66.0, 80.0) or fail("ledge")


func play_crystal_line() -> bool:
	if not await run_and_jump_at(80.0):
		return false
	await apex()
	await wait(crystal_delay)
	await dash(Vector2i(1, 0))
	if not await until(is_dash_ready, 40):
		return fail("crystal 1 %s" % where())
	await dash(Vector2i(1, 0))
	if not await until(is_dash_ready, 40):
		return fail("crystal 2 %s" % where())
	await dash(Vector2i(1, -1))
	if not await until(is_dash_ready, 40):
		return fail("crystal 3 %s" % where())
	await dash(Vector2i(1, 0))
	hold(1)
	return await until_landed(33.0, 104.0, 120.0) or fail("platform %s" % where())


func gap_at_player(upper: RailSaw, lower: RailSaw) -> bool:
	return absf((upper.blade_position().y + lower.blade_position().y) / 2.0 - player().global_position.y) < GAP_SLACK


func play_saw_gallery() -> bool:
	var saw := saw_near(Vector2(132.5, 24.5))
	if not await stand_at(116.0):
		return fail("gallery: stand")
	if not await until(func() -> bool:
		return saw.tick_count() % GALLERY_ROUND == gallery_start_tick, 400):
		return fail("gallery: wait for the saws")
	if not await run_and_jump_at(124.0):
		return false
	await apex()
	await dash(Vector2i(1, 0))
	if not await until(is_dash_ready, 40):
		return fail("gallery: crystal %s" % where())
	var upper := saw_near(Vector2(150.5, 25.5))
	var lower := saw_near(Vector2(150.5, 31.5))
	if not await until(func() -> bool:
		return gap_at_player(upper, lower), 30):
		return fail("gallery: the second gap does not come %s" % where())
	await dash(Vector2i(1, 0))
	hold(1)
	return await until_landed(33.0, 154.0, 180.0) or fail("gallery: platform %s" % where())


func play_thread() -> bool:
	if not await run_and_jump_at(175.0):
		return false
	await apex()
	await dash(Vector2i(1, 0))
	await wait(4)
	if not await shoot(bite(point_near(Vector2(188.5, 22.5)))):
		return false
	if not await hooked_within(40):
		return fail("thread: hook 1 %s" % where())
	await until(func() -> bool: return player().global_position.x > 191.0 * T, 90)
	await let_go()
	await dash(Vector2i(1, 0))
	hold(1)
	return await until_landed(33.0, 200.0, 216.0) or fail("thread: landing %s" % where())


func play_rail_thread() -> bool:
	var first := rail_near(Vector2(222.5, 22.5))
	if not await stand_at(212.0):
		return fail("rail thread: stand")
	if not await until(func() -> bool:
		return first.tick() % roundi(first.cycle_seconds() * 60.0) == RAIL_START_TICK, 400):
		return fail("rail thread: wait for the carriage")
	if not await run_and_jump_at(216.0):
		return false
	await apex()
	for rail in [rail_near(Vector2(222.5, 22.5)), rail_near(Vector2(238.5, 22.5))]:
		await wait(4)
		if not await shoot(await led_strap(rail)):
			return false
		if not await hooked_within(40):
			return fail("rail thread: hook %s" % where())
		var release_x: float = rail.global_position.x + rail.points[-1].x - RAIL_RELEASE
		await until(func() -> bool: return rail.hook_point().global_position.x > release_x, 200)
		await let_go()
		await dash(Vector2i(1, 0))
	hold(1)
	return await until_landed(42.0, 250.0, 270.0) or fail("rail thread: landing %s" % where())


func phase_controller() -> PhaseController:
	return all_of("PhaseController").front() as PhaseController


func beat_tick() -> int:
	var phases := phase_controller()
	return phases.group * phases.beat_ticks + phases.beat_ticks - phases.ticks_to_swap()


func play_kennel() -> bool:
	if not await stand_at(254.5):
		return fail("kennel: stand")
	if not await until(func() -> bool:
		return beat_tick() == kennel_start_tick, 200):
		return fail("kennel: wait for the beat")
	if not await run_and_jump_at(KENNEL_JUMP_X):
		return false
	for wall_x in KENNEL_WALLS:
		if not await run_to(wall_x - 1.5):
			return false
		await dash(Vector2i(1, 0))
		hold(1)
	if not await run_and_jump_at(kennel_pit_x, 1):
		return false
	await apex()
	await dash(Vector2i(1, 0))
	hold(1)
	return await until_landed(42.0, 345.0, 360.0, 200) or fail("kennel: pit %s" % where())


func play_crusher_lane() -> bool:
	var crusher := nearest("Crusher", Vector2(353, 38)) as Crusher
	if not await stand_at(347.5):
		return fail("lane: stand")
	if not await until(func() -> bool:
		return crusher.tick_count() % crusher.period_ticks() == lane_start_tick, 400):
		return fail("lane: wait for the crushers")
	if not await run_and_jump_at(LANE_JUMP_X):
		return false
	hold(1)
	if not await until(func() -> bool:
		return cell().x > LANE_DASH_X, 300):
		return fail("lane: first crushers %s" % where())
	if lane_dash:
		await dash(Vector2i(1, 0))
	hold(1)
	if not await until(func() -> bool:
		return not all_of("Projectile").is_empty(), 300):
		return fail("lane: the spitter does not shoot %s" % where())
	await wait(lane_dodge_delay)
	await jump()
	hold(0)
	await apex()
	await dash(Vector2i(0, -1))
	if not await until(is_dash_ready, 40):
		return fail("lane: crystal %s" % where())
	await dash(Vector2i(0, -1))
	hold(1)
	if not await until_landed(30.0, 386.0, 399.0):
		return fail("lane: plateau %s" % where())
	return true


func play_lode(rise: float) -> bool:
	if not await stand_at(395.5):
		return fail("lode: stand")
	await jump()
	await apex()
	await wait(lode_dash_delay)
	await dash(Vector2i(0, -1))
	if not await until(is_dash_ready, 40):
		return fail("lode: crystal 1 %s" % where())
	await apex()
	await dash(Vector2i(-1, -1))
	if not await until(is_dash_ready, 40):
		return fail("lode: crystal 2 %s" % where())
	await dash(Vector2i(-1, 0))
	if not await until(is_dash_ready, 40):
		return fail("lode: crystal 3 %s" % where())
	await wait(4)
	if not await shoot(bite(point_near(Vector2(382.5, 8.5 + rise)))):
		return false
	if not await hooked_within(40):
		return fail("lode: hook 1 %s" % where())
	await wait(30)
	await let_go()
	await dash(Vector2i(0, -1))
	if not await until(is_dash_ready, 40):
		return fail("lode: crystal 4 %s" % where())
	await wait(4)
	if not await shoot(bite(point_near(Vector2(391.5, 3.5 + rise)))):
		return false
	if not await hooked_within(40):
		return fail("lode: hook 2 %s" % where())
	await wait(40)
	await let_go()
	await dash(Vector2i(1, -1))
	hold(1)
	if not await until_landed(9.0 + rise, 394.0, 399.9):
		return fail("lode: ledge %s" % where())
	return true


func play_slot(rise: float) -> bool:
	if not await stand_at(395.5):
		return fail("slot: stand")
	await jump()
	await apex()
	await dash(Vector2i(0, -1))
	if not await until(is_dash_ready, 40):
		return fail("slot: crystal 1 %s" % where())
	await dash(Vector2i(-1, 0))
	if not await until(is_dash_ready, 40):
		return fail("slot: crystal 2 %s" % where())
	await dash(Vector2i(0, -1))
	hold(-1)
	if not await wall_climb(func() -> bool:
		return cell().y < SLOT_TOP + rise - 1.0):
		return false
	hold(-1)
	if not await until_landed(SLOT_TOP + rise, 380.0, 387.9):
		return fail("slot: left rim %s" % where())
	if not await run_and_jump_at(387.0, 1):
		return false
	hold(1)
	if not await until_landed(SLOT_TOP + rise, 391.0, 399.9):
		return fail("slot: right rim %s" % where())
	return true
