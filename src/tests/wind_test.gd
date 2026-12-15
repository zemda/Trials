class_name WindTest
extends TrapTest

const ZONE := preload("res://nodes/environment/world/wind/wind_zone.tscn")


func floor_box() -> void:
	box(Rect2(-1200.0, 0.0, 2400.0, 40.0))


func add_zone(center: Vector2, tiles: Vector2i, dir: Vector2, strength: float, props: Dictionary = {}) -> WindZone:
	var zone: WindZone = ZONE.instantiate()
	zone.size = tiles
	zone.direction = dir
	zone.strength = strength
	for key: String in props:
		zone.set(key, props[key])
	zone.position = ORIGIN + center
	level.add_child(zone)
	_nodes.append(zone)
	return zone


func big_zone(dir: Vector2, strength: float, props: Dictionary = {}) -> WindZone:
	return add_zone(Vector2(0.0, -200.0), Vector2i(100, 60), dir, strength, props)


func jump_once(limit: int = 400) -> Dictionary:
	await place_player(Vector2.ZERO)
	await physics_frames(40)
	var start := player().global_position
	await between_ticks()
	press("move_up")
	var airborne := false
	var peak := 0.0
	var ticks := 0
	for i in limit:
		await get_tree().physics_frame
		ticks += 1
		if ticks == 30:
			release("move_up")
		peak = minf(peak, player().global_position.y - start.y)
		if not player().is_on_floor():
			airborne = true
		elif airborne and ticks > 5:
			break
	release("move_up")
	return {"dx": player().global_position.x - start.x, "rise": -peak, "ticks": ticks, "land_y": player().global_position.y - start.y}
