extends AbilityTest

const ROOM := "res://tests/fixtures/ward_room.tscn"

var WARD := AbilityCatalog.flag(PlayerAbilities.WARD)


class Brute extends Enemy:
	func is_harmful() -> bool:
		return true


func _room() -> void:
	level = await load_level(ROOM)
	player().abilities.set_all(WARD)
	await physics_frames(5)


func _spitter() -> Enemy:
	return level.find_child("*Spitter*", true, false) as Enemy


func _shot() -> Projectile:
	for node in get_tree().get_nodes_in_group("debris"):
		if node is Projectile:
			return node
	return null


func _wait_for_shot() -> Projectile:
	for i in 600:
		await get_tree().physics_frame
		if _shot() != null:
			return _shot()
	return null


func _gone(id: int) -> bool:
	var node := instance_from_id(id) as Node
	return node == null or node.is_queued_for_deletion()


func test_a_ward_turns_a_shot_back_and_it_takes_the_shooter_down() -> void:
	await _room()
	var spitter := _spitter()
	var spitter_id := spitter.get_instance_id()
	player().global_position = spitter.global_position + Vector2(-110.0, 0.0)
	player().velocity = Vector2.ZERO
	var turned := [0]
	player().ward.turned.connect(func(_shot: Projectile) -> void: turned[0] += 1)
	var shot := await _wait_for_shot()
	check(shot != null, "the spitter shoots at the player")
	if shot == null:
		return
	for i in 120:
		if shot.global_position.distance_to(player().global_position + Vector2(0.0, -16.0)) < 34.0:
			break
		await get_tree().physics_frame
	await tap(AbilityInputs.WARD)
	await physics_frames(3)
	check(turned[0] == 1, "the ring turns the shot")
	check(not player().ward.is_cooling_down(), "a turned shot costs no cooldown")
	await ticks_until(func() -> bool: return _gone(spitter_id), 120)
	check(_gone(spitter_id), "the returned shot brings the shooter down")
	check(not player().is_dead, "the player is unharmed")
	player().die()
	for i in 300:
		await get_tree().physics_frame
		if not player().is_dead and not level.is_respawning():
			break
	await physics_frames(3)
	check(_spitter() != null and not _gone(_spitter().get_instance_id()), "the shooter is back after the respawn")


func test_a_ward_that_turns_nothing_has_to_cool_down() -> void:
	await arena(WARD)
	await tap(AbilityInputs.WARD)
	await ticks_until(func() -> bool: return player().ward.is_up(), 5)
	check(player().ward.is_up(), "the ring is up")
	await ticks_until(func() -> bool: return not player().ward.is_up(), 40)
	check(player().ward.is_cooling_down(), "a miss starts the cooldown")
	await tap(AbilityInputs.WARD)
	await physics_frames(3)
	check(not player().ward.is_up(), "no ward while cooling down")
	await ticks_until(func() -> bool: return not player().ward.is_cooling_down(), 60)
	await tap(AbilityInputs.WARD)
	await ticks_until(func() -> bool: return player().ward.is_up(), 5)
	check(player().ward.is_up(), "ready again after the cooldown")
	await clear()


func test_a_ward_without_the_ability_does_nothing() -> void:
	await arena(0)
	await tap(AbilityInputs.WARD)
	await physics_frames(3)
	check(not player().ward.is_up(), "no ward without the ability")
	await clear()


func test_a_reflected_shot_triggers_a_switch_target() -> void:
	await arena(WARD)
	var target: SwitchTarget = load("res://nodes/environment/world/switch/SwitchTarget.tscn").instantiate()
	add(target, ORIGIN + Vector2(120.0, -16.0))
	var lit := [false]
	target.changed.connect(func(on: bool) -> void: lit[0] = on)
	await tap(AbilityInputs.WARD)
	await physics_frames(2)
	var shot: Projectile = load("res://nodes/projectile/Projectile.tscn").instantiate()
	add(shot, ORIGIN + Vector2(-20.0, -16.0))
	shot.gravity = 1.0
	shot.shooter_position = target.global_position
	shot.velocity = Vector2(-100.0, 0.0)
	await ticks_until(func() -> bool: return lit[0], 120)
	check(lit[0], "the shot flew back and set the target off")
	await clear()


func test_warding_a_hostile_body_bounces_the_player_and_refills_the_dash() -> void:
	await arena(WARD | DASH)
	var brute := Brute.new()
	var fsm := FSM.new()
	fsm.name = "FSM"
	brute.add_child(fsm)
	var idle := FSMState.new()
	idle.name = "state_idle"
	fsm.add_child(idle)
	var shape := CollisionShape2D.new()
	shape.shape = CircleShape2D.new()
	brute.add_child(shape)
	brute.collision_layer = 8
	brute.collision_mask = 0
	add(brute, ORIGIN + Vector2(18.0, -16.0))
	brute.remove_from_group("Enemies")
	brute._gravity_enabled = false
	player().abilities.use_dash()
	check(not player().abilities.is_dash_charged(), "the dash is spent")
	await tap(AbilityInputs.WARD)
	await physics_frames(4)
	check(player().velocity.x < -200.0, "the player is thrown away from the body")
	check(player().abilities.is_dash_charged(), "the bounce refills the dash")
	await clear()


func test_warding_a_lunging_hound_bounces_the_player() -> void:
	await arena(WARD)
	var hound: Hound = load("res://nodes/enemy/hound/Hound.tscn").instantiate()
	add(hound, ORIGIN + Vector2(22.0, 0.0))
	await physics_frames(2)
	check(not hound.is_harmful(), "a hound that is not lunging is harmless to ward")
	hound.fsm.change_state(hound.fsm.get_node("state_lunge"))
	check(hound.is_harmful(), "a lunging hound is harmful")
	hound.velocity = Vector2.ZERO
	await tap(AbilityInputs.WARD)
	await physics_frames(3)
	check(player().velocity.x < -200.0, "the player is thrown away from the hound")
	await clear()


func test_warding_a_moth_core_bounces_the_player() -> void:
	await arena(WARD)
	var swarm: MothSwarm = load("res://nodes/enemy/moth_swarm/moth_swarm.tscn").instantiate()
	add(swarm, ORIGIN + Vector2(34.0, -14.0))
	await tap(AbilityInputs.WARD)
	await physics_frames(3)
	check(not player().is_dead, "the ward is up before the core reaches the player")
	check(player().velocity.x < -200.0, "the player is thrown away from the swarm")
	await clear()
