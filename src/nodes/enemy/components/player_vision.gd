class_name PlayerVision
extends Node2D

const RAY_LENGTH := 400.0
const HEARING_RANGE := 160.0
const NOTICE_RANGE := 320.0

var sees_player := false
var player_behind_wall := false
var player_position := Vector2.ZERO
var last_known := Vector2.ZERO
var has_last_known := false

var _switch_version := -1

@onready var _body: Node2D = get_parent()
@onready var _player_ray: RayCast2D = $PlayerDetection
@onready var _wall_ray: RayCast2D = $WallDetection


func update(player: Player) -> void:
	if player != null:
		var aim := (player.global_position - _body.global_position).normalized() * RAY_LENGTH
		_player_ray.target_position = aim
		_wall_ray.target_position = aim
	if _switch_version != SwitchLink.version:
		_switch_version = SwitchLink.version
		_wall_ray.clear_exceptions()
		for body in SwitchTarget.see_through_bodies(get_tree()):
			_wall_ray.add_exception_rid(body)
	_player_ray.force_raycast_update()
	_wall_ray.force_raycast_update()
	sees_player = _sees(player)
	player_behind_wall = _behind_wall(player)
	if notices_player():
		player_position = player.global_position
		last_known = player_position
		has_last_known = true


func notices_player() -> bool:
	return sees_player or player_behind_wall


func player_distance() -> float:
	return _body.global_position.distance_to(player_position)


func notices_within(reach: float) -> bool:
	return notices_player() and player_distance() <= reach


func forget_last_known() -> void:
	has_last_known = false


func _sees(player: Player) -> bool:
	if player == null or not _player_ray.is_colliding() or _player_ray.get_collider() != player:
		return false
	if not _wall_ray.is_colliding():
		return true
	var wall_distance := _wall_ray.get_collision_point().distance_to(_body.global_position)
	return wall_distance > player.global_position.distance_to(_body.global_position)


func _behind_wall(player: Player) -> bool:
	if player == null or sees_player:
		return false
	return _wall_ray.is_colliding() and _player_ray.is_colliding() \
			and _body.global_position.distance_to(player.global_position) < HEARING_RANGE
