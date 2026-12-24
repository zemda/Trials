extends "res://tests/routes/level04_moves.gd"
## Level 4, moves timed on the birds, the rotten floors and the logs

enum Leave { AT_ONCE, AFTER_THE_HIT, AFTER_THE_SHOT }

const SHORT_HOP_TICKS := 2


func wait_out_the_shot(at: Vector2, bird: Vector2) -> bool:
	var rope := rope_near(at)
	if not await take_rope(at):
		return false
	await climb(rope, rope.max_held_length(), 240)
	hold(0)
	var shooter := bird_near(bird)
	return await until(func() -> bool: return since_shot(shooter) < 0.2, 400) or fail("the bird never fires")


## fires at the hook as soon as the line to it is free, lets go at `row`
## stands on a rotten floor until it breaks, leans against every shot
func break_the_floor(x: float, row: float) -> bool:
	for i in 700:
		if hurt():
			hold(-signi(roundi(player().velocity.x)))
		else:
			steer(x, 2.0)
		await step()
		release_jump_after_the_peak()
		if interrupted():
			return false
		if cell().y > row + 0.8:
			return true
	return fail("it never breaks %s" % where())


func _come_down_on(x: float, off_by: float) -> bool:
	for i in 140:
		steer(x, 3.0)
		await step()
		release_jump_after_the_peak()
		if interrupted():
			return false
		if i > 5 and player().is_on_floor():
			return absf(cell().x - x) <= off_by or fail("missed %.1f %s" % [x, where()])
	return fail("never landed by %.1f %s" % [x, where()])


## lands on a single cell, leans against shots there and jumps on to `onward`
func post(x: float, bird: Vector2, lean: int, leave := Leave.AT_ONCE, onward := 1, offset := 0.0) -> bool:
	var shooter := bird_near(bird)
	for i in 140:
		steer(x + offset, 3.0)
		await step()
		release_jump_after_the_peak()
		if interrupted():
			return false
		if i > 5 and player().is_on_floor():
			break
	if not player().is_on_floor() or absf(cell().x - x) > 1.6:
		return fail("missed the post %.1f %s" % [x, where()])
	var row := cell().y
	var was_hurt := hurt()
	var hit := false
	for i in 330:
		if hurt():
			hold(lean)
		else:
			steer(x, 3.0)
			var near := 0.45 if leave == Leave.AT_ONCE else 1.2
			var due := leave == Leave.AT_ONCE or leave == Leave.AFTER_THE_HIT and hit \
					or leave == Leave.AFTER_THE_SHOT and since_shot(shooter) > 0.1 and since_shot(shooter) < 0.3
			if due and player().is_on_floor() and absf(cell().x - x) < near and player().velocity.x * -lean < 90.0:
				break
		await step()
		if interrupted() or cell().y > row + 2.5:
			return fail("pushed off the post %.1f %s" % [x, where()])
		hit = hit or (hurt() and not was_hurt)
		was_hurt = hurt()
	hold(onward)
	await jump()
	return true


## stands at `x` until the beak opens, starts `delay` ticks later and jumps at `edge`
func leave_on_the_beak(x: float, bird: Vector2, delay: int, direction: int, edge: float) -> bool:
	var shooter := bird_near(bird)
	if not await _come_down_on(x, 4.0):
		return false
	var row := cell().y
	var was_open := true
	for i in 500:
		if hurt():
			hold(direction)
		else:
			steer(x, 3.0)
		await step()
		if interrupted() or cell().y > row + 1.6:
			return fail("fell off %s" % where())
		var open: bool = shooter.weapon.is_winding_up()
		if open and not was_open and player().is_on_floor() and absf(cell().x - x) < 1.3:
			break
		was_open = open
	await wait(delay)
	hold(direction)
	for i in 60:
		if (cell().x - edge) * direction >= 0.0 or not player().is_on_floor():
			break
		await step()
	await jump()
	return true


## boards a log at `dock_x` and rides it to the dock at `far_x`: hops over the branches (from, to, row),
## swings by the hook over the burl behind it and hops short where thorns hang over the branch that ends at `low`
func ride_the_logs(row: float, dock_x: float, far_x: float, direction: int, branches: Array[Vector3],
		hook: Vector2, low: float) -> bool:
	var mine: Node2D = null
	hold(0)
	await stand_at(dock_x + 1.0)
	for i in 1500:
		for path: Node in level.find_children("*", "Path2D", true, false):
			var base: Node2D = path.get_node_or_null("base")
			if base != null and absf(base.global_position.y / T - row) < 0.1 and absf(base.global_position.x / T - (dock_x - 4.0)) < 0.35:
				mine = base
		if mine != null:
			break
		await step()
	if mine == null:
		return fail("no log")
	var mid := func() -> float: return mine.global_position.x / T + 2.0
	hold(direction)
	await until(func() -> bool: return (cell().x - mid.call()) * direction >= -0.3, 60)
	for i in 3600:
		var m: float = mid.call()
		var x := cell().x
		var on := player().is_on_floor()
		release_jump_after_the_peak()
		var next := Vector3.INF
		var under := Vector3.INF
		var above := Vector3.INF
		for branch in branches:
			if x > branch.y and (next == Vector3.INF or branch.y > next.y):
				next = branch
			if absf(cell().y - branch.z) < 0.2 and x > branch.x - 0.6 and x < branch.y + 1.6:
				under = branch
		for branch in branches:
			if under != Vector3.INF and branch.y == under.x - 1.0:
				above = branch
		if hurt():
			hold(-signi(roundi(player().velocity.x)))
		elif on and x > hook.x and x - hook.x < 5.0:
			if not await hook_when_in_line(hook, direction, row - 6.0):
				return false
		elif not on and absf(x - hook.x) < 3.0:
			hold(direction)
		elif on and above != Vector3.INF:
			hold(direction)
			if x < under.x + 1.6:
				await jump()
		elif on and under != Vector3.INF:
			steer(m if m < under.x - 0.8 else under.x + 0.8)
		elif on and next != Vector3.INF and x - (next.y + 1.0) < 1.5:
			hold(direction)
			await jump()
			if next.y == low:
				await wait(SHORT_HOP_TICKS)
				release("move_up")
		elif not on and (under != Vector3.INF or next != Vector3.INF and x - (next.y + 1.0) < 2.5):
			hold(direction)
		elif on and m - 2.0 < far_x + 1.2:
			return await jump_over(m - 2.0, direction, row, far_x - 6.0, far_x + 1.0)
		else:
			steer(m, 6.0)
		await step()
		if interrupted() or cell().y > row + 1.5:
			return fail("off the log %.1f from its middle %s" % [cell().x - m, where()])
	return fail("never at the far dock %s" % where())
