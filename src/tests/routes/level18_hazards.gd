extends "res://tests/routes/level18_moves.gd"
## What the rift's hazards ask: slams past the wells, recalls out of their pull, wards against the quillers.

var guarding := false


## slams from the air and waits until the landing lag is over
func slam_down() -> bool:
	await slam()
	if not await until(func() -> bool: return state() == &"SLAM_LAND", 120):
		return fail("the slam never landed")
	await until(func() -> bool: return state() != &"SLAM_LAND", 30)
	return true


## hops on a cracked plug, slams it out and slams on down through the well under it
func play_plug(plug_x: float, row: float, min_x: float, max_x: float, delay := 0) -> bool:
	if not await stand_at(plug_x):
		return fail("never reached the plug")
	await jump()
	if not await slam_down():
		return false
	await until(func() -> bool: return not player().is_on_floor(), 10)
	await wait(delay)
	if not await slam_down():
		return false
	return landed_on(row, min_x, max_x) or fail("sink: came down off the floor")


func into_the_sink() -> bool:
	await run_to(453.0, 1)
	hold(0)
	return await until(func() -> bool: return player().is_on_floor(), 120) or fail("sink: never reached the first floor")


func play_sink(first_delay := 0) -> bool:
	if not await into_the_sink():
		return false
	var delay := first_delay
	for plug in [[461.5, 38.0, 459.0, 465.0], [455.5, 46.0, 453.0, 459.0], [461.5, 54.0, 453.0, 465.0]]:
		if not await play_plug(plug[0], plug[1], plug[2], plug[3], delay):
			return false
		delay = 0
	return true


## waits for the lift at the bottom, rides it up between the wells and steps off at the top
func play_lift(board_x: float, top_row: float, off_x: float) -> bool:
	if not await stand_at(board_x):
		return false
	var lift := nearest("MovingPlatform", Vector2(board_x + 2.0, top_row)) as MovingPlatform
	if not await until(func() -> bool: return lift.get_progress() < 2.0, 1200):
		return fail("lift: never came")
	var follow := lift.get_node("PathFollow2D") as Node2D
	var middle := func() -> float: return follow.global_position.x / T + 1.5
	for i in 60:
		steer(middle.call(), 0.5)
		await step()
		if player().is_on_floor() and absf(cell().x - middle.call()) < 0.3:
			break
	hold(0)
	if not await until(func() -> bool: return follow.global_position.y / T < top_row + 0.3, 900):
		return fail("lift: fell off")
	return await run_to(off_x, 1, 60)


## steps off the edge and slams straight down past the well beside the drop
func play_drop(edge: float, row: float, min_x: float, max_x: float) -> bool:
	await run_to(edge, 1)
	await until(func() -> bool: return not player().is_on_floor(), 20)
	hold(0)
	if not await slam_down():
		return false
	return landed_on(row, min_x, max_x) or fail("drop: missed the ledge")


func recall_now() -> bool:
	press("recall")
	await step()
	release("recall")
	if not await until(func() -> bool: return state() == &"RECALL", 10):
		return fail("no recall")
	return await until(func() -> bool: return state() != &"RECALL", 30)


## slams past the well into the pocket, whose plate seals it over and opens the gate, and recalls back out
func into_the_pocket(stand_x: float, slam_x: float) -> bool:
	if not await stand_at(stand_x):
		return false
	await jump()
	hold(1)
	await until(func() -> bool: return cell().x > slam_x, 30)
	hold(0)
	if not await slam_down():
		return false
	return player().is_on_floor() or fail("pocket: missed the plate")


func play_pocket(stand_x: float, slam_x: float, delay := 0) -> bool:
	if not await into_the_pocket(stand_x, slam_x):
		return false
	await wait(delay)
	return await recall_now()



func step() -> void:
	if guarding:
		_guard()
	await super()


func _guard() -> void:
	var chest := player().global_position + Vector2(0.0, -16.0)
	for node in get_tree().get_nodes_in_group("debris"):
		var bolt := node as Bolt
		if bolt != null and not bolt.reflected and bolt.global_position.distance_to(chest) < 34.0:
			press("ward")
			return
	release("ward")


func quiller_gone(near: Vector2) -> bool:
	var quiller := nearest("Quiller", near)
	return quiller == null or quiller.global_position.distance_to(near * T) > 24.0


## glides in, turning the bolts of the quiller that waits on the landing, and lands once it is down
func play_head_on(edge: float, quiller_at: Vector2, row: float, min_x: float, max_x: float) -> bool:
	await jump_off(edge)
	if not await glide_to_floor(quiller_at.x - 3.0):
		return false
	if not landed_on(row, min_x, max_x):
		return fail("head on: missed the ledge")
	return await until(func() -> bool: return quiller_gone(quiller_at), 400) or fail("head on: the quiller still stands")


## waits for the ferry at the near end, rides it between the wells and steps off at the far end
func play_ferry(board_x: float, off_x: float, quiller_at: Vector2) -> bool:
	if not await stand_at(board_x):
		return false
	var ferry := nearest("MovingPlatform", Vector2(board_x + 2.0, 56.0)) as MovingPlatform
	if not await until(func() -> bool: return ferry.get_progress() < 12.0, 900):
		return fail("ferry: never came")
	var follow := ferry.get_node("PathFollow2D") as Node2D
	hold(1)
	await until(func() -> bool: return cell().x > follow.global_position.x / T + 1.5, 30)
	hold(0)
	if not await until(func() -> bool: return follow.global_position.x / T > off_x - 3.2, 600):
		return fail("ferry: fell off")
	hold(1)
	await until(func() -> bool: return cell().x > off_x + 2.0 and player().is_on_floor(), 60)
	hold(0)
	return await until(func() -> bool: return quiller_gone(quiller_at), 400) or fail("ferry: the quiller still stands")
