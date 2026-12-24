extends "res://tests/routes/level04_bird_moves.gd"
## Level 4, the rooms in the oak behind the old last ledge


func lee() -> bool:
	return await hop_at(240, 1) and await rope_throw(Vector2(246.5, -143), 3, 40) and await rope_throw(Vector2(262.5, -148), 3, 40) \
			and await rope_throw(Vector2(285.5, -149), 3, 40) and await rope_throw(Vector2(309.5, -149), 3, 30) \
			and await land(1, -134, 316, 336)


func well() -> bool:
	var upper := Vector2(351.5, -139)
	var lower := Vector2(338.5, -122)
	return await run_off(339, 1) and await land(1, -124, 339, 349) and await hop_at(348.5, 1) \
			and await catch_rope(upper) and await hang_still(upper) and await slide_down(upper) and await fling(upper, 2, 30, -1) \
			and await catch_rope(lower) and await hang_still(lower) and await slide_down(lower) and await fling(lower, 3, 35, 1) \
			and await land(1, -94, 354, 373)


func alley() -> bool:
	return await jump_over(385, 1, -94, 398, 410) and await jump_over(410, 1, -91, 430, 442)


func posts() -> bool:
	var bird := Vector2(455.5, -101)
	return await hop_at(442, 1) and await post(447.5, bird, 1) and await post(452.5, bird, 1) and await post(457.5, bird, -1) \
			and await post(462.5, bird, -1, Leave.AFTER_THE_HIT) and await post(467.5, bird, -1) and await land(1, -94, 472, 483)


func hidden_hook() -> bool:
	return await hop_at(483, 1) and await hook_when_in_line(Vector2(508.5, -103.5), 1, -98.5) and await land(1, -90, 507, 531)


func drop_to_the_dock() -> bool:
	return await drop_off(531, 1, 535, -69, 531, 541)


func logs() -> bool:
	var branches: Array[Vector3] = [Vector3(500, 502, -71), Vector3(452, 454, -71), Vector3(444, 451, -74),
			Vector3(413, 424, -71), Vector3(397, 399, -71)]
	return await ride_the_logs(-69, 531, 383, -1, branches, Vector2(483.5, -76.5), 424.0)


func rotten_plugs() -> bool:
	if not (await hop_at(365, -1) and await break_the_floor(354.2, -69) and await break_the_floor(353.8, -61) \
			and await break_the_floor(354, -53) and await land(1, -47, 344, 373)):
		return false
	return await stand_at(378)


func hedge() -> bool:
	return await hop_at(384, 1) and await rope_throw(Vector2(391.5, -59), 3, 0) and await land(1, -47, 407, 421)


func window() -> bool:
	var rope := Vector2(428.5, -59)
	return await hop_at(421, 1) and await wait_out_the_shot(rope, Vector2(425.5, -45)) and await swing_off(rope, 3, 0, 1) \
			and await land(1, -47, 444, 457)


func thorn_bed() -> bool:
	var rope := Vector2(464.5, -59)
	return await hop_at(456, 1) and await take_rope(rope) and await climb_to(rope, 100) and await swing_off(rope, 3, 35, 1) \
			and await land(1, -47, 474, 497)


func two_windows() -> bool:
	return await hop_at(497, 1) and await rope_throw(Vector2(504.5, -59), 3, 0) and await rope_throw(Vector2(521.5, -59), 3, 0) \
			and await land(1, -47, 540, 555)


func lap() -> bool:
	return await hop_at(567, 1) and await fling(Vector2(573.5, -59), 3, 55, 1) and await land(1, -64, 590, 599)


func hatch() -> bool:
	return await hop_at(590, -1) and await fling(Vector2(583.5, -76), 3, 55, -1) and await land(-1, -78, 558, 568)


func throw_and_hook() -> bool:
	if not (await hop_at(568, 1) and await land(1, -78, 578, 587) and await hop_at(585.5, 1) and await land(1, -81, 586, 590) \
			and await hop_at(588.8, 1) and await land(1, -84, 590, 599) and await stand_at(594)):
		return false
	return await hop_at(590, -1) and await fling(Vector2(582.5, -100), 3, 55, -1) \
			and await hook_when_in_line(Vector2(558.5, -120.5), -1, -119.5) and await land(-1, -118, 556, 558.5) \
			and await up_the_steps(-1, -124, 551, 555)


func great_ropes() -> bool:
	var second := Vector2(514.5, -153)
	return await hop_at(551, -1) and await rope_throw(Vector2(544.5, -148), 4, 36, -1) and await take_rope(second) \
			and await slide_down(second) and await swing_off(second, 3, 36, -1) and await land(-1, -143, 459, 479)


func beat() -> bool:
	return await hop_at(459, -1) and await leave_on_the_beak(452.6, Vector2(448.5, -141.5), 12, -1, 451.3) \
			and await land(-1, -145, 432, 437) and await jump_over(432, -1, -145, 407, 422)


func leap() -> bool:
	return await jump_over(407, -1, -136, 373, 381) and await up_the_steps(-1, -143, 354, 372)


func in_the_pause() -> bool:
	return await hop_at(361, -1) and await fling(Vector2(354.5, -159), 3, 55, -1, Vector2(340.5, -147.5), 2.4) \
			and await land(-1, -163, 334, 340)


func blind_planks() -> bool:
	var bird := Vector2(365.5, -171.5)
	return await hop_at(340, 1) and await post(350.8, bird, 1, Leave.AT_ONCE, 1, 1.5) \
			and await post(356.5, bird, 1, Leave.AFTER_THE_SHOT) and await land(1, -166, 360.6, 369)


func up_through_the_thorns() -> bool:
	var rope := Vector2(355.5, -191)
	return await hop_at(361, -1) and await catch_rope(rope) and await hang_still(rope) and await climb_to(rope, 128) \
			and await swing_off(rope, 3, 35, 1) and await land(1, -186, 362, 369)


func all_of_it() -> bool:
	return await hop_at(362, -1) and await fling(Vector2(347.5, -198), 3, 55, 1) and await land(1, -200, 361, 373) \
			and await hop_at(373, 1) and await land(1, -198, 388, 401)
