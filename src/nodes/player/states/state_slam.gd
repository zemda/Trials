extends FSMState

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
	host.velocity = Vector2(0.0, host.movement_data.slam_speed)


func update(delta: float) -> void:
	var speed: float = host.movement_data.slam_speed
	var enemy := _enemy_below(speed * delta)
	if enemy != null:
		_bounce_off(enemy)
		return
	host.velocity = Vector2(0.0, speed)
	host.handle_downward_cast()


func _transition() -> int:
	if _bounced:
		return states.JUMP
	if host.get_node("GrapplingHook").hooked:
		return states.GRAPPLING
	if host.wants_to_grab_rope():
		return states.SWINGING
	if host.is_on_floor():
		return states.SLAM_LAND
	return states.NONE


# covers the next tick's fall too so the bounce wins over the enemy's own touch check
func _enemy_below(reach: float) -> Enemy:
	var feet: Vector2 = host.global_position + SlamShockwave.FEET
	_probe_box.size = Vector2(SlamShockwave.HALF_WIDTH * 2.0, reach + PROBE_ABOVE)
	_probe.transform = Transform2D(0.0, feet + Vector2(0.0, (reach - PROBE_ABOVE) / 2.0))
	for hit in host.get_world_2d().direct_space_state.intersect_shape(_probe, 4):
		if hit.collider is Enemy and hit.collider.has_method("stagger"):
			return hit.collider
	return null


func _bounce_off(enemy: Enemy) -> void:
	_bounced = true
	host.velocity = Vector2(0.0, -host.movement_data.slam_bounce_speed)
	enemy.stagger(Vector2.ZERO)
	host.ability_visuals.bounce(host.global_position + SlamShockwave.FEET)
