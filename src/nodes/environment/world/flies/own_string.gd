class_name OwnString
extends Climbable
## The string in his own back. It hangs straight over him wherever he is, and the hook key pulls him up on it.

## he has taken hold of it, there
signal pulled(at: Vector2)
signal let_loose
## something is over him, it is of no use
signal twanged

const OWN := &"own_strings"
const LINK := 6.0
const LENGTH := 4200.0
## px an edge has to be over his hands for them to follow the string to it
const NEAR := 4.0

@export var line: BackString
## falls from what is in its way when he pulls
@export var dust: CPUParticles2D
@export var climb_speed := 128.0
## s until he goes at full speed
@export var takes_hold := 0.1
## tiles over his head that have to be free
@export var free_for := 20
## world y over which nothing is in its way, for a place with rooms stacked over it
@export var sky := -INF

var _player: Player
var _is_given := true
var _offers := false
var _held := false
var _time := 0.0
var _speed := 0.0
var _hold := Vector2.ZERO


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(OWN)
	add_to_group(LevelManager.RESETS)
	# after he has moved
	process_physics_priority = 10
	_player = GameManager.get_player()
	_player.owns_string = true
	line.sky = sky
	line.looks_up = free_for * 16.0
	line.caught.connect(_drop_dust)


func _exit_tree() -> void:
	if is_instance_valid(_player):
		_player.owns_string = false


func reset() -> void:
	let_go()


## off where he is out of its place, another one may have him then
func give(has: bool) -> void:
	if not has:
		let_go()
		line.held_at = NAN
	_is_given = has
	_player.owns_string = get_tree().get_nodes_in_group(OWN).any(func(string: OwnString) -> bool: return string._is_given)


func _physics_process(delta: float) -> void:
	_time += delta
	if Input.is_action_just_pressed(&"grapple") and _is_free():
		_pull()
	line.held_at = _hold.x if _held else NAN


func _is_free() -> bool:
	return not _player.is_dead and not _player.is_carried and not _player.is_attached_to_rope


func _pull() -> void:
	line.pluck()
	if _is_under_something():
		twanged.emit()
		return
	_offers = true
	_player.fsm.change_state_to(_player.fsm.states["SWINGING"])
	_offers = false


func _is_under_something() -> bool:
	var head := _player.body_rect().position + Vector2(_player.body_rect().size.x * 0.5, 0.0)
	var ray := PhysicsRayQueryParameters2D.create(head, Vector2(head.x, maxf(head.y - free_for * 16.0, sky)), 1)
	return not get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


func _drop_dust(at: Vector2) -> void:
	dust.global_position = at
	dust.restart()


func is_in_reach(_who: Player) -> bool:
	return _offers


func distance_to(_hands: Vector2) -> float:
	return 0.0


func is_held() -> bool:
	return _held


func is_climbed() -> bool:
	return _held and _speed > 0.0


func is_tight() -> bool:
	return true


func grab(player: Player) -> void:
	_held = true
	_time = 0.0
	_speed = 0.0
	_hold = hands_of(player)
	pulled.emit(player.global_position)


func swing(_input_axis: float, _climb_axis: float, delta: float) -> Vector2:
	# until here he had the speed from before
	if _time == 0.0:
		_hold.y = hands_of(_player).y
	_speed = climb_speed * smoothstep(0.0, takes_hold, _time)
	if not Input.is_action_pressed(&"grapple") or _player.is_on_ceiling():
		let_go()
		return Vector2(0.0, -_speed)
	return Vector2((_hold.x - _player.global_position.x) * 0.3 / delta, -_speed)


## a leap like from the ground
func jump_impulse(swing_velocity: Vector2) -> Vector2:
	var data := _player.movement_data
	return Vector2(Input.get_axis(&"move_left", &"move_right") * data.speed - swing_velocity.x, data.jump_velocity - swing_velocity.y)


func let_go() -> void:
	if _held:
		_held = false
		let_loose.emit()


func held_length() -> float:
	var hands := hands_of(_player)
	var corner := corner_above()
	return hands.y - _top().y if corner == Vector2.INF else hands.distance_to(corner) + corner.distance_to(_top())


func held_link() -> int:
	return floori(held_length() / LINK)


## it ends at the edge it lies on, no hand gets past that
func point_at(link: int) -> Vector2:
	var corner := corner_above()
	if corner == Vector2.INF:
		return _top() + Vector2(0.0, link * LINK)
	return corner.move_toward(hands_of(_player), maxf(link * LINK - corner.distance_to(_top()), 0.0))


func corner_above() -> Vector2:
	var corner := line.bends_at()
	return corner if corner.y < hands_of(_player).y - NEAR else Vector2.INF


func bend_points() -> PackedVector2Array:
	var corner := corner_above()
	return PackedVector2Array([_top()]) if corner == Vector2.INF else PackedVector2Array([_top(), corner])


func _top() -> Vector2:
	return Vector2(_hold.x, _hold.y - LENGTH)
