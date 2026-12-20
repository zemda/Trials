extends LevelRoute
## Level 3

const CP1 := Vector2(121.5, -62)
const CP2 := Vector2(169.5, -36)
const RAIL_RELEASE_X := 163.0
const CHAIN_START_X := 205.2


func _init() -> void:
	super("res://levels/level03/Level03.tscn")
	leg("ascent", _ascent)
	leg("rail", _rail_leg, CP1)
	leg("summit", _summit, CP2)


func _ascent() -> bool:
	return await play_ascent() and await walk_to_the_checkpoint()


func _rail_leg() -> bool:
	return await play_rail() and await until_taken(60)


func _summit() -> bool:
	return await play_summit()


func point_near(near: Vector2) -> HookPoint:
	var best: HookPoint = null
	for node in all_of("HookPoint"):
		if node is RailHook:
			continue
		var point := node as HookPoint
		if best == null or point.global_position.distance_to(near * T) < best.global_position.distance_to(near * T):
			best = point
	return best


func rail_near(near: Vector2) -> RailHook:
	return nearest("RailHook", near) as RailHook


func bite(point: HookPoint) -> Vector2:
	var shape: Node2D = point.get_node("CollisionShape2D")
	return shape.global_position + point.global_transform.y.normalized() * 2.5


func strap(rail: RailHook) -> Vector2:
	return bite(rail.hook_point())


func hook_onto(target: Vector2, frames := 45) -> bool:
	if not await until(func() -> bool: return screen_rect().has_point(target), 90):
		return fail("target never came on screen")
	return await shoot(target) and await hooked_within(frames)


func wait_for_camera(max_frames := 90) -> void:
	var prev := screen_rect().position
	var still := 0
	for i in max_frames:
		await step()
		var now := screen_rect().position
		if now.distance_to(prev) < 0.5:
			still += 1
			if still >= 3:
				return
		else:
			still = 0
		prev = now


func hop_platform(jump_x: float, row: float, min_x: float, max_x: float) -> bool:
	if not await run_and_jump_at(jump_x, 1, 180):
		return false
	var target_x := (min_x + max_x) * 0.5
	for i in 150:
		if player().velocity.y <= 0.0 and cell().x < target_x:
			hold(1)
		else:
			steer(target_x)
		await step()
		release_jump_after_the_peak()
		if interrupted():
			return false
		if i > 3 and player().is_on_floor():
			hold(0)
			return landed_on(row, min_x, max_x)
	hold(0)
	return landed_on(row, min_x, max_x)


func play_ascent() -> bool:
	if not await until(func() -> bool: return player().is_on_floor(), 120):
		return fail("ascent: land at spawn")
	var hp2 := point_near(Vector2(15, -22))
	var hp3 := point_near(Vector2(23, -36))
	var hp4 := point_near(Vector2(37, -53))
	var hp5 := point_near(Vector2(120, -60))
	if not await hook_onto(bite(hp2)):
		return false
	if not await until(func() -> bool: return screen_rect().has_point(bite(hp3)), 180):
		return fail("ascent: wait for hp3")
	if not await hook_onto(bite(hp3)):
		return false
	hold(1)
	if not await until(func() -> bool: return cell().y <= -40.0 and screen_rect().has_point(bite(hp4)), 180):
		return fail("ascent: rise to hp4")
	hold(-1)
	if not await hook_onto(bite(hp4)):
		return false
	if not await until(func() -> bool: return cell().x >= 32.0 and cell().y <= -56.0 and player().velocity.x > 80.0, 240):
		return fail("ascent: swing over roof")
	await let_go()
	if not await steer_to(39.0, -53.0, 36.8, 42.2, 180):
		return fail("ascent: land on roof")
	if not await stand_at(39.0):
		return fail("ascent: settle on roof")
	var hops := [
		[40.6, -46.125, 51.0, 57.0],
		[55.6, -49.25, 61.2, 64.6],
		[63.2, -43.625, 72.5, 75.3],
		[74.5, -47.19, 80.9, 83.7],
		[82.9, -49.88, 89.1, 91.9],
		[91.1, -52.56, 97.6, 106.4],
	]
	for hop in hops:
		if not await hop_platform(hop[0], hop[1], hop[2], hop[3]):
			return fail("ascent: hop from %.1f to %.1f" % [hop[0], hop[2]])
	if not await run_and_jump_at(105.5, 1, 180):
		return fail("ascent: jump off last platform")
	hold(1)
	if not await until(func() -> bool: return screen_rect().has_point(bite(hp5)) and cell().x >= 109.0, 60):
		return fail("ascent: approach hp5")
	if not await hook_onto(bite(hp5)):
		return false
	if not await until(func() -> bool: return cell().y <= -62.2 and cell().x <= 124.0 and player().velocity.x < -150.0, 300):
		return fail("ascent: swing over checkpoint 1")
	await let_go()
	release("move_up")
	if not await steer_to(121.5, -62.0, 119.5, 123.5, 180):
		return fail("ascent: land on checkpoint 1")
	return true


func play_rail(release_x := RAIL_RELEASE_X) -> bool:
	var rail := rail_near(Vector2(125, -63))
	if not await until(func() -> bool: return player().is_on_floor(), 60):
		return fail("rail: land on checkpoint")
	if not await stand_at(121.5):
		return fail("rail: stand on checkpoint")
	await wait_for_camera()
	if not await hook_onto(strap(rail)):
		return false
	if not await until(func() -> bool: return cell().x >= release_x or not grappling_hook().is_hooked(), 600):
		return fail("rail: ride to release")
	if not grappling_hook().is_hooked():
		return fail("rail: lost hook early")
	await let_go()
	if not await until_landed(-36, 167.5, 174.0, 240):
		return fail("rail: land on checkpoint 2")
	return true


func play_summit(start_x := CHAIN_START_X) -> bool:
	return await play_tower() and await play_chimney() and await play_chains(start_x)


func play_tower() -> bool:
	var hp7 := point_near(Vector2(190, -41))
	var hp9 := point_near(Vector2(187, -57))
	var hp10 := point_near(Vector2(184, -74))
	var hp11 := point_near(Vector2(203, -46))
	var hp12 := point_near(Vector2(204, -77))
	if not await until(func() -> bool: return player().is_on_floor(), 60):
		return fail("summit: land on checkpoint 2")
	if not await stand_at(169.5):
		return fail("summit: stand on checkpoint 2")
	await wait_for_camera()
	if not await run_to(174.3, 1, 120):
		return fail("summit: run off checkpoint 2")
	hold(1)
	if not await until(func() -> bool: return cell().y >= -34.5, 45):
		return fail("summit: drop below checkpoint 2")
	if not await hook_onto(bite(hp7)):
		return false
	hold(1)
	if not await until(func() -> bool: return cell().x >= 195.0 and cell().y <= -36.5 and player().velocity.y < -120.0, 150):
		return fail("summit: swing under wall")
	await let_go()
	hold(0)
	if not await until(func() -> bool: return screen_rect().has_point(bite(hp11)) and absf(player().velocity.y) < 60.0, 60):
		return fail("summit: coast to hp11")
	if not await hook_onto(bite(hp11)):
		return false
	hold(1)
	if not await until(func() -> bool: return cell().y <= -49.0 and cell().x <= 207.0 and player().velocity.x < 0.0, 150):
		return fail("summit: swing over ledge -46")
	await let_go()
	if not await steer_to(204.0, -46.0, 202.5, 205.5, 120):
		return fail("summit: land on ledge -46")
	if not await stand_at(203.9):
		return fail("summit: stand on ledge -46")
	await wait_for_camera()
	if not await hook_onto(bite(hp9)):
		return false
	hold(1)
	if not await until(func() -> bool: return cell().x <= 184.0 and cell().y <= -60.0 and screen_rect().has_point(bite(hp10)), 150):
		return fail("summit: swing under hp9")
	hold(0)
	if not await hook_onto(bite(hp10)):
		return false
	hold(-1)
	if not await until(func() -> bool: return cell().y <= -72.5 and cell().x >= 186.5 and absf(player().velocity.y) < 70.0 and screen_rect().has_point(bite(hp12)), 150):
		return fail("summit: swing up hp10")
	hold(0)
	if not await hook_onto(bite(hp12)):
		return false
	hold(-1)
	if not await until(func() -> bool: return cell().x >= 202.0 and cell().x <= 204.2 and cell().y <= -74.5 and (cell().y <= -76.0 or player().is_on_wall_only()), 150):
		return fail("summit: enter chimney")
	await let_go()
	return true


func play_chimney() -> bool:
	hold(1)
	if not await until(func() -> bool: return player().is_on_wall_only(), 30):
		return fail("chimney: reach right wall")
	var last_away := 0
	for i in 360:
		if landed_on(-86.0, 200.5, 202.5) or landed_on(-86.0, 203.5, 206.5):
			break
		if cell().y <= -86.3 and not player().is_on_wall_only():
			steer(204.8)
			last_away = 0
			await step()
			release_jump_after_the_peak()
		elif player().is_on_wall_only():
			var away := roundi(player().get_wall_normal().x)
			if away == 0:
				away = -1 if cell().x > 203.0 else 1
			if away == last_away:
				hold(0)
				await step()
			press("move_up")
			hold(away)
			last_away = away
			await step()
		else:
			await step()
		if interrupted():
			return false
	hold(0)
	release("move_up")
	if landed_on(-86.0, 200.5, 202.5):
		if not await hop_to(204.8):
			return fail("chimney: hop across top")
	if not landed_on(-86.0, 203.5, 206.5):
		return fail("chimney: land at top")
	return true


func steer_landing(target: Vector2) -> void:
	var g := player().get_gravity().y * player().movement_data.gravity_scale
	var dy := (target.y - cell().y) * T
	var vy := player().velocity.y
	var disc := vy * vy + 2.0 * g * dy
	if disc < 0.0:
		hold(1)
		return
	var t_land := (-vy + sqrt(disc)) / g
	var pred_x := cell().x + player().velocity.x * t_land / T
	hold(1 if pred_x < target.x - 0.1 else (-1 if pred_x > target.x + 0.1 else 0))


func hop_onto_chain(target_fn: Callable, min_x: float, max_frames := 75) -> bool:
	hold(1)
	await jump()
	for i in max_frames:
		var target: Vector2 = target_fn.call()
		if i > 4:
			steer_landing(target)
		else:
			hold(1)
		await step()
		release_jump_after_the_peak()
		if interrupted():
			return false
		if i > 6 and player().is_on_floor() and cell().x >= min_x:
			return true
	return false


func play_chains(start_x := CHAIN_START_X) -> bool:
	var c2: MasterChain = level.get_node("NotsolidChains/Chain2")
	var c1: MasterChain = level.get_node("SolidChains/Chain")
	if not await stand_at(start_x):
		return fail("chains: stand at chimney top")
	if not await hop_onto_chain(func() -> Vector2: return c2.segments.back().global_position / T, 210.0):
		return fail("chains: land on first chain")
	if not await hop_onto_chain(func() -> Vector2: return c1.segments[0].global_position / T, 219.0):
		return fail("chains: land on solid chain")
	hold(1)
	await jump()
	return await run_on_to_the_checkpoint(1, 90)
