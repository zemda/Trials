extends RamTest
## Both rooms of the navigation demo played with key presses and hook shots, reacting to what is on screen.

const DEMO := "res://tests/fixtures/nav_world_demo.tscn"
const T := 16.0
const WALL_LEFT := 27 * T
const WALL_RIGHT := 30 * T
const THROUGH_TICKS := 60


## Shoots right after the hook's states have run, where a click would shoot.
class Shooter extends Node:
	var target: Vector2

	func _physics_process(_delta: float) -> void:
		get_parent().create_hook(get_parent().global_position, target)
		queue_free()


func _demo() -> void:
	await load_level(DEMO)
	deaths = 0
	if not player().player_death.is_connected(_count_death):
		player().player_death.connect(_count_death)
	var manager: PathfinderManager = get_tree().current_scene.get_node("Pathfinder")
	for i in 3600:
		var all_ready := true
		for enemy in get_tree().get_nodes_in_group("Enemies"):
			if enemy is Enemy and not manager.is_ready_for(enemy):
				all_ready = false
		if all_ready:
			break
		await get_tree().physics_frame
	await physics_frames(10)


func _end() -> void:
	await release_inputs()
	if player().player_death.is_connected(_count_death):
		player().player_death.disconnect(_count_death)


func _x() -> float:
	return player().global_position.x


func _feet() -> float:
	return player().global_position.y + Ram.PLAYER_FEET


func _grounded_at(feet_y: float) -> bool:
	return player().is_on_floor() and absf(_feet() - feet_y) < 1.0


func _jump(ticks: int) -> void:
	await between_ticks()
	press(&"move_up")
	await physics_frames(ticks)
	release(&"move_up")


func _hounds(pack: StringName) -> Array[Hound]:
	var found: Array[Hound] = []
	for node in get_tree().get_nodes_in_group(Hound.GROUP):
		var hound := node as Hound
		if hound != null and hound.pack == pack and not hound.is_queued_for_deletion():
			found.append(hound)
	return found


func _awake(hounds: Array[Hound]) -> bool:
	for hound in hounds:
		if not hound.is_asleep():
			return true
	return false


func _blocks() -> Array[CrackedBlock]:
	var found: Array[CrackedBlock] = []
	for node in get_tree().get_nodes_in_group("cracked_blocks"):
		if not node.is_queued_for_deletion():
			found.append(node)
	return found


static func _pushing(body: CharacterBody2D) -> bool:
	for i in body.get_slide_collision_count():
		if body.get_slide_collision(i).get_collider() is CrackedBlock:
			return true
	return false


## Walks right along the start ledge until the pack wakes, then watches it for the given ticks.
func _wake_the_pack_and_watch(ticks: int) -> Dictionary:
	var pack := _hounds(&"breach")
	await between_ticks()
	press(&"move_right")
	var woke := await wait_for(func() -> bool: return _awake(pack) or _x() >= 17 * T, 3.0)
	release(&"move_right")
	var seen := {"woke": woke >= 0 and _awake(pack), "push_ticks": 0, "crossed": false, "closest_px": INF}
	for tick in ticks:
		await get_tree().physics_frame
		for hound in pack:
			if _pushing(hound):
				seen.push_ticks += 1
			if hound.global_position.x < WALL_RIGHT:
				seen.crossed = true
			seen.closest_px = minf(seen.closest_px, hound.global_position.x - WALL_RIGHT)
	return seen


func test_room_a_the_pack_waits_at_the_cracked_wall_comes_through_the_breach_and_waits_again_after_a_respawn() -> void:
	await _demo()
	var ram: Ram = get_tree().get_first_node_in_group(Ram.GROUP)
	var before := await _wake_the_pack_and_watch(ticks_for(2.0))
	metric("intact_push_ticks", before.push_ticks)
	metric("intact_closest_px", snappedf(before.closest_px, 0.1))
	check(before.woke, "the pack wakes while the player walks along the ledge")
	check(not before.crossed and before.push_ticks == 0, "the pack waits behind the intact wall without pushing it %s" % before)
	check(before.closest_px < 3 * T, "the pack comes up to the wall it cannot pass (%.1f px away)" % before.closest_px)

	var breaks: Array[int] = []
	ram.smashed_block.connect(func(_block: CrackedBlock) -> void: breaks.append(Engine.get_physics_frames()))
	press(&"move_right")
	check(await wait_for(func() -> bool: return _grounded_at(12 * T), 3.0) >= 0, "dropped off the ledge")
	await wait_for(func() -> bool: return _x() >= 26 * T + 2.0, 2.0)
	release(&"move_right")
	check(await wait_for(func() -> bool: return ram.is_charging(), 2.0) >= 0, "the ram charges at the player by the wall")
	await wait_for(func() -> bool: return _x() - (ram.global_position.x + Ram.HALF_WIDTH) < 110.0, 2.0)
	var pushed_early := 0
	for hound in _hounds(&"breach"):
		if _pushing(hound) or hound.global_position.x < WALL_RIGHT:
			pushed_early += 1
	await _jump(30)
	check(await wait_for(func() -> bool: return breaks.size() == 9, 3.0) >= 0, "the ram smashes all nine blocks (%d)" % breaks.size())
	check(pushed_early == 0, "no hound got past or pushed the wall before the ram came")
	var pack := _hounds(&"breach")
	var through := await wait_for(func() -> bool:
		for hound in pack:
			if is_instance_valid(hound) and hound.global_position.x < WALL_RIGHT - 8.0:
				return true
		return false, 3.0)
	metric("ticks_to_come_through", through)
	check(through > 0 and through <= THROUGH_TICKS, "the pack comes into the breach within %d ticks of the last block (%d)" % [THROUGH_TICKS, through])
	var caught := await wait_for(func() -> bool: return deaths > 0, 6.0)
	metric("ticks_to_catch_the_player", through + caught)
	check(caught >= 0, "the pack catches the player")

	check(await wait_for(func() -> bool: return _blocks().size() == 9 and not player().is_dead and _grounded_at(7 * T), 6.0) >= 0,
			"the respawn brings back the wall (%d blocks) and the player" % _blocks().size())
	await physics_frames(20)
	var after := await _wake_the_pack_and_watch(ticks_for(3.0))
	metric("respawned_push_ticks", after.push_ticks)
	check(after.woke, "the respawned pack wakes again")
	check(not after.crossed and after.push_ticks == 0, "after the respawn the pack waits behind the wall again %s" % after)
	await _end()


func _hook(target: SwitchTarget, want_on: bool) -> int:
	var hook: Node = player().get_node("GrapplingHook")
	await between_ticks()
	hook.fsm.current_state._is_button_held = true
	press(&"grapple")
	var shooter := Shooter.new()
	shooter.target = target.global_position
	hook.add_child(shooter)
	var flipped := await wait_for(func() -> bool: return target.is_on() == want_on, 1.0)
	release(&"grapple")
	return flipped


func _route_dips(hound: Hound, below_row: int) -> bool:
	var hunt := hound.fsm.current_state as EnemyMove
	if hunt == null or hunt.route == null:
		return false
	for step in hunt.route.steps:
		if step.to_cell.y > below_row:
			return true
	return false


func test_room_b_the_hound_takes_the_bridge_falls_when_it_goes_and_climbs_out() -> void:
	await _demo()
	var target: SwitchTarget = get_tree().get_first_node_in_group("switch_triggers")
	var bridge: SwitchBarrier = null
	for node in get_tree().get_nodes_in_group("switch_driven"):
		if node is SwitchBarrier:
			bridge = node
	var hound: Hound = _hounds(&"")[0]
	await stand(104 * T + 8.0, 12 * T, 20)
	check(await _hook(target, true) >= 0, "the hook shot turns the target on")
	check(await wait_for(func() -> bool: return bridge.is_open(), 2.0) >= 0, "the bridge runs out")
	await physics_frames(20)
	await between_ticks()
	press(&"move_left")
	await wait_for(func() -> bool: return not hound.is_asleep() or _x() <= 84 * T, 3.0)
	release(&"move_left")
	check(not hound.is_asleep(), "stepping onto the bridge wakes the hound")
	await between_ticks()
	press(&"move_right")
	await wait_for(func() -> bool: return _x() >= 104 * T, 3.0)
	release(&"move_right")
	var deck_feet := 12 * T
	var left_deck := false
	var dips := 0
	var on_bridge := -1
	for tick in ticks_for(5.0):
		await get_tree().physics_frame
		var foot_y := hound.global_position.y + hound.get_movement_profile().origin_to_bottom()
		if hound.is_on_floor() and foot_y > deck_feet + 4.0:
			left_deck = true
		if _route_dips(hound, 11):
			dips += 1
		if hound.is_on_floor() and absf(foot_y - deck_feet) < 2.0 and hound.global_position.x > 84 * T:
			on_bridge = tick
			break
	metric("ticks_to_reach_the_bridge", on_bridge)
	metric("ticks_routed_through_the_pit", dips)
	check(on_bridge >= 0 and not left_deck, "the hound runs onto the bridge instead of through the pit (%d ticks, went down %s)" % [on_bridge, left_deck])
	check(dips == 0, "its route stays on the bridge while it runs there (%d ticks routed through the pit)" % dips)
	check(await _hook(target, false) >= 0, "the second hook shot turns the target off")
	var fell := await wait_for(func() -> bool:
		return hound.is_on_floor() and hound.global_position.y > 13 * T, 3.0)
	metric("ticks_to_fall", fell)
	check(fell >= 0, "the hound drops into the pit as the bridge goes")
	var still := 0
	var longest_still := 0
	var out := -1
	for tick in ticks_for(6.0):
		await get_tree().physics_frame
		if hound.is_on_floor() and absf(hound.velocity.x) < 1.0:
			still += 1
			longest_still = maxi(longest_still, still)
		else:
			still = 0
		var foot_y := hound.global_position.y + hound.get_movement_profile().origin_to_bottom()
		if hound.is_on_floor() and absf(foot_y - deck_feet) < 2.0 and hound.global_position.x >= 95 * T:
			out = tick
			break
	metric("ticks_to_climb_out", out)
	metric("longest_standstill_ticks", longest_still)
	check(out >= 0, "the hound climbs out of the pit on the player's side")
	check(longest_still < ticks_for(0.5), "it never stands frozen in the pit (%d ticks)" % longest_still)
	await _end()
