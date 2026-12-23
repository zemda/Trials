extends FSMState

## px below its place from where it gives up falling
const LOST := 320.0

var _speed := 0.0
var _ray := PhysicsRayQueryParameters2D.new()

var weaver: FollowingWeaver:
	get:
		return host as FollowingWeaver


func _enter() -> void:
	_speed = 0.0
	_ray.collision_mask = 65


func update(delta: float) -> void:
	_speed += weaver.gravity * delta
	var at := weaver.global_position
	weaver.rotation = move_toward(weaver.rotation, PI, 7.0 * delta)
	_ray.from = at + Vector2(0.0, -4.0)
	_ray.to = at + Vector2(0.0, _speed * delta)
	var hit := weaver.get_world_2d().direct_space_state.intersect_ray(_ray)
	weaver.position.y += (hit.position.y - at.y) if hit else _speed * delta
	if hit:
		weaver.cue.say(&"thud", 0.6)
		transition_to.emit(states.LIE)
	elif weaver.position.y > weaver.home.y + LOST:
		transition_to.emit(states.HOME)
