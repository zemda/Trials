class_name HookAim
extends Node

const ANCHOR_SCRIPT := preload("res://nodes/grappling_hook/anchor/grapple_anchor.gd")
const SEARCH_DISTANCE := 1200.0
const SKIPPED_AREAS := 4

var _reach := 0.0
var _target: HookPoint = null
var _other: Node2D = null

@onready var _hook: Node2D = get_parent()


func _ready() -> void:
	var anchor: Node = _hook.anchor_scene.instantiate()
	_reach = ANCHOR_SCRIPT.reach(anchor.speed, Engine.physics_ticks_per_second)
	anchor.free()


func get_reach() -> float:
	return _reach


func get_target() -> HookPoint:
	return _target if is_instance_valid(_target) else null


func _physics_process(_delta: float) -> void:
	var player: Node2D = _hook.get_parent()
	if can_aim():
		aim_from(_hook.global_position, player.get_global_mouse_position())
	elif not is_flying():
		_aim_at(null, HookPoint.Aim.NONE)
		_light(null)


## A shot in the air keeps the point it was aimed at lit until it lands.
func is_flying() -> bool:
	var anchor: Node = _hook._current_anchor
	return is_instance_valid(anchor) and not _hook.is_hooked() and not anchor._is_fading


func can_aim() -> bool:
	var player: Node2D = _hook.get_parent()
	return not _hook.is_hooked() and not is_instance_valid(_hook._current_anchor) \
			and player.can_grapple() and player.is_visible_in_tree()


## Lights the hook point a shot from `from` toward `target` would catch, or marks the one it aims at but cannot reach.
func aim_from(from: Vector2, target: Vector2) -> void:
	var hit := predict(from, target)
	if not hit.is_empty() and hit.collider.is_in_group("Hookable"):
		_aim_at(hit.collider as HookPoint, HookPoint.Aim.LOCKED, hit.position)
		_light(hit.collider if not hit.collider is HookPoint and hit.collider.has_method("set_aim") else null)
	else:
		_aim_at(_aimed_point(from, target), HookPoint.Aim.UNREACHABLE)
		_light(null)


## The first thing a shot from `from` toward `target` meets, found the way the anchor's flight finds it.
func predict(from: Vector2, target: Vector2) -> Dictionary:
	var direction := (target - from).normalized()
	if direction == Vector2.ZERO:
		return {}
	var query := PhysicsRayQueryParameters2D.create(from, from + direction * _reach)
	query.collide_with_areas = true
	return _hook.get_world_2d().direct_space_state.intersect_ray(query)


func _aimed_point(from: Vector2, target: Vector2) -> HookPoint:
	var direction := (target - from).normalized()
	if direction == Vector2.ZERO:
		return null
	var skipped: Array[RID] = []
	for i in SKIPPED_AREAS:
		var query := PhysicsRayQueryParameters2D.create(from, from + direction * SEARCH_DISTANCE, 0xFFFFFFFF, skipped)
		query.collide_with_areas = true
		query.collide_with_bodies = false
		var hit := _hook.get_world_2d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			return null
		if hit.collider is HookPoint:
			return hit.collider
		skipped.append(hit.rid)
	return null


func _aim_at(point: HookPoint, state: HookPoint.Aim, spot := Vector2.ZERO) -> void:
	if not is_instance_valid(_target):
		_target = null
	if _target != null and _target != point:
		_target.set_aim(HookPoint.Aim.NONE)
	_target = point
	if point != null:
		point.set_aim(state, spot)


## Lights a hookable thing that is not a hook point, such as a crate.
func _light(node: Node2D) -> void:
	if is_instance_valid(_other) and _other != node:
		_other.set_aim(HookPoint.Aim.NONE)
	_other = node
	if node != null:
		node.set_aim(HookPoint.Aim.LOCKED)
