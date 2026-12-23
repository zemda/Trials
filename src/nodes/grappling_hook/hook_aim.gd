class_name HookAim
extends Node

const SEARCH_DISTANCE := 1200.0
const SKIPPED_AREAS := 4

var _reach := GrappleAnchor.reach(Engine.physics_ticks_per_second)
var _target: HookPoint = null
var _other: Node2D = null

@onready var _hook: GrapplingHook = get_parent()


func _exit_tree() -> void:
	_aim_at(null, HookPoint.Aim.NONE)
	_light(null)


func get_target() -> HookPoint:
	return _target if is_instance_valid(_target) else null


func _physics_process(_delta: float) -> void:
	if can_aim():
		aim_from(_hook.global_position, _hook.aim_point())
	elif not is_flying():
		_aim_at(null, HookPoint.Aim.NONE)
		_light(null)


# a shot in the air keeps its point lit until it lands
func is_flying() -> bool:
	var anchor := _hook.get_anchor()
	return anchor != null and not _hook.hooked and not anchor.is_fading()


func can_aim() -> bool:
	return not _hook.hooked and _hook.get_anchor() == null and _hook.can_grapple() and _hook.is_visible_in_tree()


func aim_from(from: Vector2, target: Vector2) -> void:
	var hit := predict(from, target)
	if not hit.is_empty() and hit.collider.is_in_group(GrapplingHook.HOOKABLE):
		_aim_at(hit.collider as HookPoint, HookPoint.Aim.LOCKED, hit.position)
	else:
		_aim_at(_aimed_point(from, target), HookPoint.Aim.UNREACHABLE)
	_light(hit.collider if _shows_aim(hit) else null, hit.get("position", Vector2.ZERO))


# same ray the anchor's flight casts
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
	for _i in SKIPPED_AREAS:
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


# a crate it holds on to, a bell it only strikes
func _shows_aim(hit: Dictionary) -> bool:
	return not hit.is_empty() and not hit.collider is HookPoint and hit.collider.has_method("set_aim")


func _light(node: Node2D, spot := Vector2.ZERO) -> void:
	if is_instance_valid(_other) and _other != node:
		_other.set_aim(HookPoint.Aim.NONE)
	_other = node
	if node != null:
		node.set_aim(HookPoint.Aim.LOCKED, spot)
