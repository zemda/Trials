class_name DashRoute
extends LevelRoute
## The verbs the dash levels share: dashing, waiting for the top of a jump, and aiming at hooks and rails.

const ANCHOR_SPEED := 800.0


func respawn_at(index: int) -> void:
	await super(index)
	player().abilities.grant(AbilityCatalog.flag(PlayerAbilities.DASH))


func dash(direction: Vector2i) -> void:
	hold(direction.x)
	if direction.y < 0:
		press("move_up")
	else:
		release("move_up")
	if direction.y > 0:
		press("move_down")
	else:
		release("move_down")
	press("dash")
	await step()
	release("dash")
	await until(is_dashing, 6)
	await until(func() -> bool: return not is_dashing(), 30)
	release("move_down")


func is_dashing() -> bool:
	return player().fsm.current_state.state_name == &"DASH"


func apex(threshold := -20.0) -> void:
	await until(func() -> bool: return player().velocity.y > threshold, 60)


func is_dash_ready() -> bool:
	return player().abilities.is_dash_charged()


func saw_near(near: Vector2) -> RailSaw:
	return nearest("RailSaw", near) as RailSaw


func point_near(near: Vector2) -> HookPoint:
	return nearest("HookPoint", near) as HookPoint


func bite(point: HookPoint) -> Vector2:
	return point.get_node("CollisionShape2D").global_position + Vector2(0, 2.5)


func rail_near(near: Vector2) -> RailHook:
	return nearest("RailHook", near) as RailHook


## the strap where the anchor will find it: the shot takes a while to arrive and the carriage keeps moving
func led_strap(rail: RailHook) -> Vector2:
	var before := rail.hook_point().global_position
	await step()
	var velocity := (rail.hook_point().global_position - before) * float(Engine.physics_ticks_per_second)
	var flight := player().global_position.distance_to(bite(rail.hook_point())) / ANCHOR_SPEED
	return bite(rail.hook_point()) + velocity * (flight + 1.0 / Engine.physics_ticks_per_second)


## wall jumps up between two walls, turning away from each wall it touches
func wall_climb(top_reached: Callable, max_frames := 900) -> bool:
	press("move_up")
	for i in max_frames:
		await step()
		if interrupted():
			return false
		if top_reached.call():
			release("move_up")
			return true
		if player().is_on_wall_only():
			var normal := signi(roundi(player().get_wall_normal().x))
			hold(0)
			await between_ticks()
			hold(normal)
			await wait(2)
	return fail("wall climb %s" % where())
