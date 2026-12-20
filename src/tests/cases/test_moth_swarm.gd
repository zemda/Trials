extends TrialsTest

const ROOM := "res://levels/moth_room/MothRoom.tscn"

var _swarm: MothSwarm
var _lantern: Lantern
var _floor_y := 0.0


func _stage() -> void:
	await load_level(ROOM)
	var lanterns := get_tree().get_nodes_in_group("light_source").filter(func(n: Lantern) -> bool: return n.global_position.x < 200.0)
	_lantern = lanterns[0]
	_floor_y = _lantern.global_position.y
	_swarm = _find_swarm()
	await physics_frames(2)


func _find_swarm() -> MothSwarm:
	for node in get_tree().get_nodes_in_group("storable"):
		if node is MothSwarm and not node.is_queued_for_deletion():
			return node
	return null


func _state() -> StringName:
	return _swarm.fsm.current_state.state_name


func _stand_at(x: float) -> void:
	player().global_position = Vector2(x, _floor_y)
	player().velocity = Vector2.ZERO


func test_it_drifts_slowly_toward_the_player_and_only_its_core_kills() -> void:
	await _stage()
	_stand_at(_swarm.global_position.x - 150.0)
	var start := _swarm.global_position
	await physics_frames(30)
	check(_state() == &"DRIFT", "a player in sight is followed (%s)" % _state())
	check_near(start.distance_to(_swarm.global_position), _swarm.drift_speed * 0.5, 6.0, "it drifts at drift_speed")
	_swarm.global_position = player().global_position + MothSwarm.CHEST + Vector2(_swarm.core_radius + 8.0, 0.0)
	await physics_frames(2)
	check(not player().is_dead, "the thin edge does nothing")
	_swarm.global_position = player().global_position + MothSwarm.CHEST + Vector2(_swarm.core_radius - 4.0, 0.0)
	await physics_frames(2)
	check(player().is_dead, "the dense core kills")


func test_a_lit_lantern_draws_the_swarm_into_orbit_until_it_burns_out() -> void:
	await _stage()
	_stand_at(_lantern.global_position.x + 200.0)
	_swarm.global_position = _lantern.light_position() + Vector2(_swarm.draw_range - 20.0, 0.0)
	await physics_frames(5)
	check(_state() == &"DRIFT", "an unlit lantern does not draw it")
	_lantern.light()
	await physics_frames(120)
	check(_state() == &"ORBIT", "a lit lantern in range draws it into orbit (%s)" % _state())
	check_near(_swarm.global_position.distance_to(_lantern.light_position()), _swarm.orbit_radius, 1.0, "it circles at orbit_radius")
	_lantern.extinguish()
	await physics_frames(10)
	check(_state() == &"DRIFT", "when the flame goes out it comes back for the player (%s)" % _state())
	_stand_at(_swarm.global_position.x + _swarm.sight_range + 80.0)
	await physics_frames(5)
	check(_state() == &"RETURN", "a player out of sight sends it back to its spawn (%s)" % _state())


func test_a_death_puts_the_swarm_back_at_its_spawn() -> void:
	await _stage()
	var home := _swarm.home
	var first_id := _swarm.get_instance_id()
	_swarm.global_position = home + Vector2(-90.0, -30.0)
	player().die()
	await physics_frames(90)
	var again := _find_swarm()
	check(again != null and again.get_instance_id() != first_id, "the swarm is rebuilt")
	if again != null:
		check(again.global_position.distance_to(home) < 70.0 * 3.0, "and near its spawn again (%s, home %s)" % [again.global_position, home])
		check(again.home.distance_to(home) < 1.0, "with the same home")
