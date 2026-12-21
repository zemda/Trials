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
