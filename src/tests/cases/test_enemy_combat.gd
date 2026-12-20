extends TrialsTest

const LEVEL := "res://levels/level01/Level01.tscn"
const SPITTER := "res://nodes/enemy/spitter/Spitter.tscn"
const ASSASSIN := "res://nodes/enemy/assassin/Assassin.tscn"
const WINDUP_TICKS := 21

var _level: Node
var _fired := 0


func _stage(scene_path: String, offset: Vector2) -> Enemy:
	_level = await load_level(LEVEL)
	_fired = 0
	_level.child_entered_tree.connect(_on_level_child)
	for enemy in get_tree().get_nodes_in_group("Enemies"):
		enemy.queue_free()
	await physics_frames(2)
	await physics_frames(30)
	var enemy: Enemy = load(scene_path).instantiate()
	enemy._gravity_enabled = false
	_level.add_child(enemy)
	enemy.global_position = player().global_position + offset
	enemy.init_references(null, player(), null)
	enemy.fsm.process_mode = Node.PROCESS_MODE_DISABLED
	await physics_frames(20)
	return enemy


# Counted on entry because a projectile that hits a wall frees itself at once.
func _on_level_child(child: Node) -> void:
	if child is Projectile:
		_fired += 1


func _shooting_frames(enemy: Enemy, count: int) -> void:
	for i in count:
		enemy.velocity = Vector2.ZERO
		enemy.weapon.try_fire()
		await get_tree().physics_frame


func test_shot_is_telegraphed_then_fired() -> void:
	var spitter: Enemy = await _stage(SPITTER, Vector2(60, 0))
	var sprite: AnimatedSprite2D = spitter.get_node("Sprite2D")
	var base_scale: Vector2 = sprite.scale
	check(spitter.weapon.can_fire(), "staging: the spitter sees the player")
	await _shooting_frames(spitter, WINDUP_TICKS - 4)
	check(spitter.weapon.is_winding_up(), "the spitter is winding up")
	check(_fired == 0, "no projectile before the wind-up has passed")
	check(sprite.modulate != Color.WHITE, "the sprite is tinted during the wind-up")
	check(sprite.scale.x > base_scale.x, "the sprite swells during the wind-up")
	check(spitter.scale == Vector2.ONE, "the body is not scaled")
	await _shooting_frames(spitter, 10)
	check(_fired == 1, "exactly one projectile after the wind-up (got %d)" % _fired)
	check(not spitter.weapon.is_winding_up(), "the wind-up is over after the shot")
	check(sprite.modulate == Color.WHITE and sprite.scale.is_equal_approx(base_scale), "tint and scale are restored after the shot")
	await _shooting_frames(spitter, 30)
	check(_fired == 1, "the cooldown holds back a second shot")


func test_windup_is_cancelled_out_of_range_and_out_of_sight() -> void:
	var spitter: Enemy = await _stage(SPITTER, Vector2(60, 0))
	var sprite: AnimatedSprite2D = spitter.get_node("Sprite2D")
	var base_scale: Vector2 = sprite.scale
	await _shooting_frames(spitter, 8)
	check(spitter.weapon.is_winding_up(), "wind-up started")
	spitter.global_position -= Vector2(400, 0)
	await physics_frames(3)
	check(not spitter.weapon.is_winding_up(), "wind-up cancelled when the player is out of range")
	check(sprite.modulate == Color.WHITE and sprite.scale.is_equal_approx(base_scale), "sprite restored after the cancel")
	await physics_frames(WINDUP_TICKS)
	check(_fired == 0, "no shot after a cancelled wind-up")

	spitter.global_position += Vector2(400, 0)
	await physics_frames(3)
	await _shooting_frames(spitter, 8)
	check(spitter.weapon.is_winding_up(), "a new wind-up starts when the player is back in sight")
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(8, 400)
	wall.add_child(shape)
	_level.add_child(wall)
	wall.global_position = (spitter.global_position + player().global_position) / 2.0
	await physics_frames(3)
	check(not spitter.weapon.is_winding_up(), "wind-up cancelled when the player is out of sight")
	check(sprite.modulate == Color.WHITE and sprite.scale.is_equal_approx(base_scale), "sprite restored after losing sight")
	check(_fired == 0, "no shot at a player behind a wall")
	wall.queue_free()


func test_zero_windup_fires_at_once() -> void:
	var spitter: Enemy = await _stage(SPITTER, Vector2(60, 0))
	spitter.shoot_windup = 0.0
	spitter.weapon.try_fire()
	check(_fired == 1, "a shot without wind-up leaves immediately")
	check(not spitter.weapon.is_winding_up(), "no wind-up runs")


func test_shot_leads_a_gliding_player() -> void:
	var spitter: Enemy = await _stage(SPITTER, Vector2(60, 0))
	player().abilities.grant(AbilityCatalog.flag(PlayerAbilities.GLIDE))
	player().global_position.y -= 600.0
	await physics_frames(10)
	press("move_up")
	await physics_frames(40)
	var data := player().movement_data
	spitter.global_position = player().global_position + Vector2(60, 0)
	var chest: Vector2 = player().global_position + Vector2(0, -16)
	var target: Vector2 = spitter.weapon.lead_target(player(), 10.0)
	var tick := 1.0 / Engine.physics_ticks_per_second
	var time := Projectile.flight_ticks(spitter.global_position, target, 10.0, 2000.0, tick) * tick
	check(player().fsm.current_state.state_name == &"GLIDE", "the player glides")
	check_near(target.y - chest.y, data.glide_fall_speed * time, 2.5, "the lead sinks at the glide fall speed")
	await release_inputs()


func test_shot_leads_a_moving_player() -> void:
	var spitter: Enemy = await _stage(SPITTER, Vector2(60, 0))
	var chest: Vector2 = player().global_position + Vector2(0, -16)

	player().velocity.x = 40.0
	spitter.aim_lead = 0.0
	check_near(spitter.weapon.lead_target(player(), 10.0).x, chest.x, 0.01, "no lead when aim_lead is 0")

	spitter.aim_lead = 1.0
	var target: Vector2 = spitter.weapon.lead_target(player(), 10.0)
	var tick := 1.0 / Engine.physics_ticks_per_second
	var time := Projectile.flight_ticks(spitter.global_position, target, 10.0, 2000.0, tick) * tick
	check(time > 0.0, "the flight time is positive")
	check_near(target.x - chest.x, 40.0 * time, 0.5, "the lead is speed times the flight time to the led target")
	check_near(spitter.weapon.lead_target(player(), 10.0).y, chest.y, 0.1, "no vertical lead")

	player().velocity.x = 5000.0
	var right: float = spitter.weapon.lead_target(player(), 10.0).x - chest.x
	check(right > 48.0 and right <= LeadSolver.MAX_LEAD + 0.01, "the lead to the right is limited (%.1f px)" % right)
	player().velocity.x = -5000.0
	var left: float = spitter.weapon.lead_target(player(), 10.0).x - chest.x
	check(left <= -30.0 and left >= -LeadSolver.MAX_LEAD - 0.01, "the lead to the left is limited and stops at a wall (%.1f px)" % left)
	player().velocity.x = 0.0


func test_assassin_blast_waits_for_the_fuse() -> void:
	var assassin: Assasin = await _stage(ASSASSIN, Vector2(-20, 0))
	var sprite: AnimatedSprite2D = assassin.get_node("Sprite2D")
	var base_scale: Vector2 = sprite.scale
	player()._is_in_knockback = false
	assassin.fuse_time = 0.25
	assassin.fsm.process_mode = Node.PROCESS_MODE_INHERIT
	assassin.fsm.change_state_to(assassin.fsm.states.EXPLODE)
	await physics_frames(8)
	check(not player()._is_in_knockback, "no knockback before the fuse ends")
	check(is_instance_valid(assassin), "the Assassin is still there during the fuse")
	check(sprite.scale.x > base_scale.x, "the sprite swells during the fuse")
	await physics_frames(14)
	check(player()._is_in_knockback, "the blast throws a player who stayed close")
	await physics_frames(40)
	check(not is_instance_valid(assassin), "the Assassin is freed")


func test_assassin_blast_misses_a_player_who_left() -> void:
	var assassin: Assasin = await _stage(ASSASSIN, Vector2(-20, 0))
	player()._is_in_knockback = false
	assassin.fuse_time = 0.25
	assassin.fsm.process_mode = Node.PROCESS_MODE_INHERIT
	assassin.fsm.change_state_to(assassin.fsm.states.EXPLODE)
	await physics_frames(4)
	player().global_position += Vector2(200, 0)
	await physics_frames(30)
	check(not player()._is_in_knockback, "a player who left takes nothing")
	await physics_frames(20)
	check(not is_instance_valid(assassin), "the Assassin is freed even when it hit nothing")


func test_assassin_without_fuse_blasts_in_the_first_frame() -> void:
	var assassin: Assasin = await _stage(ASSASSIN, Vector2(-20, 0))
	player()._is_in_knockback = false
	assassin.fuse_time = 0.0
	assassin.fsm.process_mode = Node.PROCESS_MODE_INHERIT
	assassin.fsm.change_state_to(assassin.fsm.states.EXPLODE)
	await physics_frames(2)
	check(player()._is_in_knockback, "fuse_time 0 throws the player at once")
	await physics_frames(40)
	check(not is_instance_valid(assassin), "the Assassin is freed")


func test_assassin_blast_goes_off_without_a_player() -> void:
	var assassin: Assasin = await _stage(ASSASSIN, Vector2(-20, 0))
	assassin.fuse_time = 0.1
	assassin.fsm.process_mode = Node.PROCESS_MODE_INHERIT
	assassin.fsm.change_state_to(assassin.fsm.states.EXPLODE)
	assassin.init_references(null, null, null)
	await physics_frames(40)
	check(not is_instance_valid(assassin), "the Assassin goes off and is freed")


func test_combat_settings_survive_a_respawn() -> void:
	var assassin: Assasin = await _stage(ASSASSIN, Vector2(-300, 0))
	assassin.fuse_time = 0.6
	assassin.blast_radius = 90.0
	assassin.shoot_windup = 0.5
	var manager = get_tree().get_first_node_in_group("level_manager")
	if manager == null:
		check(false, "the level has no LevelManager node")
		return
	manager._store_initial_level_state()
	manager._recreate_nodes()
	await physics_frames(30)
	var found := false
	for enemy in get_tree().get_nodes_in_group("Enemies"):
		if enemy is Assasin and enemy.fuse_time == 0.6:
			found = true
			check_near(enemy.blast_radius, 90.0, 0.001, "blast_radius survives the re-creation")
			check_near(enemy.shoot_windup, 0.5, 0.001, "shoot_windup survives the re-creation")
	check(found, "the re-created Assassin keeps its fuse_time")


func test_running_state_machine_winds_up_before_firing() -> void:
	var spitter: Enemy = await _stage(SPITTER, Vector2(60, 0))
	spitter.fsm.process_mode = Node.PROCESS_MODE_INHERIT
	var frames := 0
	while _fired == 0 and frames < 120:
		await get_tree().physics_frame
		frames += 1
	check(_fired >= 1, "the running spitter fires within two seconds (frames %d)" % frames)
	check(frames >= WINDUP_TICKS - 2, "it winds up first, not at once (fired after %d frames)" % frames)
