extends "res://tests/cases/grapple_test.gd"

const RAIL_HOOK_SCENE := preload("res://nodes/environment/world/rail_hook/RailHook.tscn")
const CRATE_SCENE := preload("res://nodes/environment/world/hook_crate/HookCrate.tscn")


func add_rail_hook(at: Vector2, points: PackedVector2Array, settings := {}) -> RailHook:
	var rail: RailHook = RAIL_HOOK_SCENE.instantiate()
	rail.points = points
	for key: String in settings:
		rail.set(key, settings[key])
	level.add_child(rail)
	rail.global_position = at
	return rail


## A crate whose bottom rests on `floor_y`.
func add_crate(x: float, floor_y: float, settings := {}) -> HookCrate:
	var crate: HookCrate = CRATE_SCENE.instantiate()
	for key: String in settings:
		crate.set(key, settings[key])
	crate.position = (level as Node2D).to_local(Vector2(x, floor_y - HookCrate.HALF))
	level.add_child(crate)
	return crate


## Centre of the strap's bottom face, where a shot from below bites.
func strap_bite(rail: RailHook) -> Vector2:
	return rail.hook_point().get_node("CollisionShape2D").global_position + Vector2(0, 2.5)


## Where to aim from `hand` so a shot fired on the next tick meets a CYCLE carriage.
func lead_aim(rail: RailHook, hand: Vector2) -> Vector2:
	var offset := strap_bite(rail) - rail.carriage_position()
	var anchor: Node = ANCHOR_SCENE.instantiate()
	var speed: float = anchor.speed
	anchor.free()
	var target := strap_bite(rail)
	for i in 6:
		var ticks := ceili(hand.distance_to(target) / (speed / Engine.physics_ticks_per_second)) + 1
		target = rail.global_position + rail.point_at(rail.distance_at(rail._tick + ticks)) + offset
	return target


func hooked_tick(limit: int) -> int:
	for tick in limit:
		await get_tree().physics_frame
		if hook.is_hooked():
			return tick
	return -1


func anchor_offset(rail: RailHook) -> Vector2:
	return hook._current_anchor.global_position - rail.carriage_position()


func hand_offset(rail: RailHook) -> Vector2:
	return hook.global_position - rail.carriage_position()


func grip() -> Node2D:
	return hook._current_anchor
