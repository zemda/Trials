extends "res://tests/routes/level12_moves.gd"
## The storm that turns: right or up, calm, left or down, calm. All of it runs on one clock.

const BEAT := 312
const RISE := 240.0

var _storm: WindZone
var _gust_from := -1


## seconds since the last gust to the right began, 0 to 5.2
func storm() -> float:
	var now := Engine.get_physics_frames()
	if not is_instance_valid(_storm):
		_storm = all_of("WindZone").filter(func(zone: WindZone) -> bool: return zone.pattern == WindZone.Pattern.ALTERNATE)[0]
	if _gust_from < 0 or _storm.signed_envelope(_gust_from) != 0.0 or _storm.signed_envelope(_gust_from + 1) <= 0.0:
		for frame in range(now, now - BEAT, -1):
			if _storm.signed_envelope(frame) == 0.0 and _storm.signed_envelope(frame + 1) > 0.0:
				_gust_from = frame
				break
	return ticks_of(now - _gust_from) / 60.0


func ticks_of(frames: int) -> int:
	return posmod(frames, BEAT)


## stands until the clock of the storm is past `at`, not longer ago than `late`
func storm_reaches(at: float, late := 0.4) -> bool:
	hold(0)
	for i in BEAT + 1:
		if fposmod(storm() - at, 5.2) <= late:
			return true
		await step()
		if interrupted():
			return false
	return false


## 1 and -1 while a gust blows, 0 in the calm
func gust() -> int:
	return 1 if storm() < 2.0 else (-1 if storm() > 2.6 and storm() < 4.6 else 0)


## holds the glide only while he is lower than `row` or sinks towards it too fast
func keep_to(row: float) -> void:
	var climb := clampf((row - cell().y) * T * 8.0, -RISE, 400.0)
	if player().velocity.y > climb:
		press("move_up")
	else:
		release("move_up")


## flies towards a side, along the rows of `way` if there are any, until `done`
func sail(direction: int, done: Callable, way: Array[Vector2] = [], max_frames := 300) -> bool:
	hold(direction)
	for i in max_frames:
		if done.call():
			return true
		if way.is_empty():
			press("move_up")
		else:
			keep_to(row_on(way, direction))
		await step()
		if interrupted():
			return deaths == 0 and is_instance_valid(level) and done.call()
	return done.call()


func row_on(way: Array[Vector2], direction: int) -> float:
	var x := cell().x
	for i in way.size() - 1:
		if (way[i + 1].x - x) * direction > 0.0:
			return lerpf(way[i].y, way[i + 1].y, clampf((x - way[i].x) / (way[i + 1].x - way[i].x), 0.0, 1.0))
	return way[-1].y


func grounded() -> bool:
	return player().is_on_floor()


func past(x: float, direction: int) -> Callable:
	return func() -> bool: return (cell().x - x) * direction >= 0.0


## a dash along the row he is on
func dart(direction: int) -> void:
	release("move_up")
	await dash(direction)


## where he will be in `ticks`, the wind counted in
func ahead(ticks := 3.0) -> float:
	return cell().x + player().get_real_velocity().x * ticks / 60.0 / T


func leave_the_ground(direction: int) -> void:
	hold(direction)
	await jump()
	await until(func() -> bool: return not grounded(), 4)


## the row he will be on once the cloak has caught his fall
func caught() -> float:
	return cell().y + maxf(player().velocity.y - 60.0, 0.0) / 200.0


## sails along `way` while the gust lasts and darts the rest of it if `x` is still far
func sail_and_dart(direction: int, x: float, way: Array[Vector2]) -> void:
	await sail(direction, func() -> bool: return (cell().x - x) * direction > -2.0 or storm() > 2.0 and storm() < 2.6, way)
	if (cell().x - x) * direction < -2.0 and player().abilities.is_dash_charged() and not interrupted():
		await dart(direction)
		await wait(9)


## glides over to a floor, drops the cloak over it and steers for its middle
func sail_to_the_floor(direction: int, row: float, min_x: float, max_x: float, way: Array[Vector2] = []) -> bool:
	var near := min_x if direction > 0 else max_x
	var done := func() -> bool: return grounded() or (cell().x - near) * direction > 0.6
	if way.is_empty():
		var low := func() -> bool: return cell().y > row - 0.4 and player().velocity.y > 0.0 and absf(cell().x - near) < 8.0
		await sail(direction, func() -> bool: return done.call() or low.call())
		if not done.call() and player().abilities.is_dash_charged():
			await dash(direction, -1)
			await wait(9)
	await sail(direction, done, way)
	release("move_up")
	for i in 120:
		if grounded() or interrupted():
			break
		steer((min_x + max_x) / 2.0)
		await step()
	await stop()
	return landed_on(row, min_x, max_x) or fail("missed the floor of row %.0f" % row)


## hangs against the gust with the cloak open until it ends, or `row` or `x` comes near
func hang_in_the_gust(row: float, x: float) -> void:
	press("move_up")
	for i in 200:
		var wind := player().wind.air_speed
		if absf(wind) < 60.0 or cell().y > row or (cell().x - x) * wind > 0.0 or interrupted():
			break
		hold(-1 if wind > 0.0 else 1)
		await step()


## up between two walls; the last jump that peaks above the floor turns to it
func climb_out(direction: int, row: float, min_x: float, max_x: float) -> bool:
	var out := func() -> bool:
		var higher := 0.4 if player().velocity.x * direction > 0.0 else 2.2
		return peak() < row - higher and player().velocity.y < -120.0 or grounded() and absf(cell().y - row) < 0.3
	if not await wall_climb(out):
		return false
	return await sail_to_the_floor(direction, row, min_x, max_x)


## the row his flight peaks at when nothing blows
func peak() -> float:
	var up := minf(player().velocity.y, 0.0)
	return cell().y - up * up / (2.0 * 980.0 * T)


## a floor plate that wants a slam
func slam_on(x: float) -> bool:
	if not await stand_at(x):
		return false
	await jump()
	await wait(8)
	await slam()
	return await until(grounded, 60)


## over and down without the cloak
func drop_over(x: float, row: float, min_x: float, max_x: float) -> bool:
	release("move_up")
	for i in 90:
		steer(x)
		await step()
		if i > 4 and grounded() or interrupted():
			break
	await stop()
	return landed_on(row, min_x, max_x)


## the springs that stand around `x`
func springs_by(x: float, row: float) -> Array[float]:
	var found: Array[float] = []
	for spring: Node2D in level.get_node("Springs").get_children():
		var at := spring.global_position / T
		if absf(at.x - x) < 3.5 and absf(at.y - row) < 1.5:
			found.append(at.x)
	return found


func nearest_to(x: float, spots: Array[float]) -> float:
	var best := spots[0]
	for spot in spots:
		if absf(spot - x) < absf(best - x):
			best = spot
	return best


## drops the slam on a spring and is on its way up
func slam_on_spring(x: float, row: float, from := 6.0, only := false) -> bool:
	var springs := [x] as Array[float] if only else springs_by(x, row)
	var slammed := false
	for i in 300:
		x = nearest_to(ahead(), springs)
		steer(x)
		if player().velocity.y > -60.0:
			release("move_up")
		if slammed and player().velocity.y < -500.0:
			return await until(func() -> bool: return not grounded(), 10)
		if absf(ahead(1.0) - x) < 0.6 and player().velocity.y > -60.0 and cell().y < row - 1.5 and cell().y > row - from:
			slammed = true
			await slam()
			await until(func() -> bool: return player().velocity.y < -500.0 or grounded(), 60)
		else:
			await step()
		if interrupted():
			return false
	return fail("no launch at %.0f" % x)
