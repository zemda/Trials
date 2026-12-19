extends PlayerState

const ENEMY_LAYER := 8
const PROBE_ABOVE := 10.0

var _probe := PhysicsShapeQueryParameters2D.new()
var _probe_box := RectangleShape2D.new()
var _bounced := false


func _init() -> void:
	_probe.shape = _probe_box
	_probe.collision_mask = ENEMY_LAYER


func _enter() -> void:
	_bounced = false
	player.velocity = Vector2(0.0, player.movement_data.slam_speed)


func update(delta: float) -> void:
	var speed: float = player.movement_data.slam_speed
	var enemy := _enemy_below(speed * delta)
	if enemy != null:
		_bounce_off(enemy)
		return
	player.velocity = Vector2(0.0, speed)
	player.props.push()


func _transition() -> int:
	if _bounced:
		return states.JUMP
	if player.is_hooked():
		return states.GRAPPLING
	if player.wants_to_grab_rope():
		return states.SWINGING
	if player.is_on_floor():
		return states.SLAM_LAND
	return states.NONE


# covers the next tick's fall too so the bounce wins over the enemy's own touch check
func _enemy_below(reach: float) -> Enemy:
	var feet: Vector2 = player.global_position + SlamShockwave.FEET
	_probe_box.size = Vector2(SlamShockwave.HALF_WIDTH * 2.0, reach + PROBE_ABOVE)
	_probe.transform = Transform2D(0.0, feet + Vector2(0.0, (reach - PROBE_ABOVE) / 2.0))
	for hit in player.get_world_2d().direct_space_state.intersect_shape(_probe, 4):
		if hit.collider is Enemy and hit.collider.has_method("stagger"):
			return hit.collider
	return null


func _bounce_off(enemy: Enemy) -> void:
	_bounced = true
	player.velocity = Vector2(0.0, -player.movement_data.slam_bounce_speed)
	enemy.stagger(Vector2.ZERO)
	player.ability_visuals.bounce(player.global_position + SlamShockwave.FEET)
