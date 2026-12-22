class_name LoomSpool
extends Node2D
## A spool loose in the loom: it rolls over floor and flat threads, falls past ladders and knocks him over or kills.

## px, how far under its path it stays on the ground
const STICK := 8.0

@export var radius := 24.0
## px/s it rolls at
@export var speed := 144.0
@export var pickup := 300.0
@export var gravity := 900.0
@export var top_fall := 420.0
@export var deadly := false
## px/s it knocks him with
@export var blow := 260.0
## a drop onto level ground stops it
@export var thuds := true
## gone when a wall stops it, else it stays lying
@export var breaks := false
## px below where it set off before it is gone
@export var lost := 640.0
@export_flags_2d_physics var ground := 1089
@export_flags_2d_physics var walls := 1

var velocity := Vector2.ZERO

var _way := 0.0
var _grounded := false
var _from := 0.0
var _left_ground := 0.0
var _touching := false
var _ray := PhysicsRayQueryParameters2D.new()
var _hit: Dictionary


func _init() -> void:
	add_to_group(SwitchPlate.STONES)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	velocity.y = minf(velocity.y + gravity * delta, top_fall)
	if _grounded:
		velocity.x = move_toward(velocity.x, _way * speed, pickup * delta)
	var next := global_position + velocity * delta
	if velocity.x != 0.0 and _cast(global_position, next + Vector2(signf(velocity.x) * radius, -velocity.y * delta), walls):
		if breaks:
			put_away()
			return
		next.x = global_position.x
		velocity.x = 0.0
		_way = 0.0
	if velocity.y >= 0.0 and _cast(Vector2(next.x, global_position.y), next + Vector2(0.0, radius + (STICK if _grounded else 0.0)), ground):
		next.y = (_hit.position as Vector2).y - radius
		_land(next.y, _hit.normal)
	else:
		if _grounded:
			_left_ground = global_position.y
		_grounded = false
	global_position = next
	rotation = wrapf(rotation + velocity.x * delta / radius, -PI, PI)
	_strike()
	if next.y > _from + lost:
		put_away()


func lie(at: Vector2) -> void:
	global_position = at
	rotation = 0.0
	velocity = Vector2.ZERO
	show()
	set_physics_process(false)
	reset_physics_interpolation()


func launch(at: Vector2, push: Vector2, way: float) -> void:
	lie(at)
	velocity = push
	_way = way
	_grounded = false
	_touching = false
	_from = at.y
	_left_ground = at.y
	set_physics_process(true)


func put_away() -> void:
	hide()
	set_physics_process(false)


## what a plate feels of it
func press_rect() -> Rect2:
	if not visible:
		return Rect2()
	return Rect2(global_position + Vector2(-radius, radius - 4.0), Vector2(radius * 2.0, 6.0))


func _land(height: float, normal: Vector2) -> void:
	if absf(normal.x) > 0.05:
		_way = signf(normal.x)
	elif thuds and not _grounded and height - _left_ground > 32.0:
		velocity.x = 0.0
		_way = 0.0
	velocity.y = 0.0
	_grounded = true


func _strike() -> void:
	var player := GameManager.get_player()
	var body := player.body_rect()
	var near := global_position.clamp(body.position, body.end)
	var touching := near.distance_to(global_position) < radius - 2.0
	if touching and deadly:
		player.die()
	elif touching and not _touching and velocity.length() > 30.0:
		var side := signf(velocity.x) if velocity.x != 0.0 else signf(player.global_position.x - global_position.x)
		player.knockback(Vector2(side, 0.0), blow, true)
	_touching = touching


func _cast(from: Vector2, to: Vector2, mask: int) -> bool:
	_ray.from = from
	_ray.to = to
	_ray.collision_mask = mask
	_hit = get_world_2d().direct_space_state.intersect_ray(_ray)
	return not _hit.is_empty()
