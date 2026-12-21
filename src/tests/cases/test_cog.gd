extends TrialsTest

const ROOM := "res://levels/cog_room/CogRoom.tscn"

var _ferris: Cog
var _rigid: Cog


func _stage() -> void:
	await load_level(ROOM)
	for node in get_tree().get_nodes_in_group("cogs"):
		if node.ferris:
			_ferris = node
		else:
			_rigid = node
	await physics_frames(2)


func _platform(index: int) -> CogPlatform:
	return _ferris.get_child(index)


func test_a_ferris_platform_carries_the_player() -> void:
	await _stage()
	var platform := _platform(0)
	player().global_position = platform.global_position + Vector2(0.0, -20.0)
	player().velocity = Vector2.ZERO
	await physics_frames(20)
	var offset := player().global_position - platform.global_position
	await physics_frames(40)
	var after := player().global_position - platform.global_position
	check(player().is_on_floor(), "standing on the platform")
	check(offset.distance_to(after) < 4.0, "it keeps the player on board while it moves (%s -> %s)" % [offset, after])


func test_the_rigid_wheel_turns_and_everything_resets_on_death() -> void:
	await _stage()
	var wheel := _rigid.get_child(0) as CogWheel
	var before := wheel.rotation
	await physics_frames(60)
	check_near(rad_to_deg(wheel.rotation - before), _rigid.deg_per_s, 2.0, "the wheel turns by deg_per_s per second")
	player().die()
	await physics_frames(3)
	check(absf(wheel.rotation) < deg_to_rad(absf(_rigid.deg_per_s)) * 0.1, "the wheel starts again after a death")
	check_near(_platform(0).position.x, _ferris.radius, 3.0, "so do the platforms")
