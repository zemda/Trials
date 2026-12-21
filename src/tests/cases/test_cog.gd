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


func test_ferris_platforms_circle_the_axle_and_stay_upright() -> void:
	await _stage()
	var first := _platform(0)
	var start := first.global_position - _ferris.global_position
	check_near(start.length(), _ferris.radius, 0.5, "platforms ride on the radius")
	await physics_frames(60)
	var moved := first.global_position - _ferris.global_position
	check_near(rad_to_deg(start.angle_to(moved)), _ferris.deg_per_s, 3.0, "one second turns it by deg_per_s")
	check_near(first.global_rotation, 0.0, 0.001, "a ferris platform never tilts")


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



func test_the_rigid_wheel_carries_a_rider_on_its_teeth() -> void:
	await _stage()
	player().global_position = _rigid.global_position + Vector2(0.0, -_rigid.radius - 30.0)
	player().velocity = Vector2.ZERO
	await physics_frames(40)
	check(player().is_on_floor(), "the rider lands on the rim")
	var angle := (player().global_position - _rigid.global_position).angle()
	await physics_frames(40)
	var turned := (player().global_position - _rigid.global_position).angle() - angle
	check(signf(turned) == signf(_rigid.deg_per_s) and absf(turned) > deg_to_rad(10.0), "it turns with the wheel (%.1f deg)" % rad_to_deg(turned))


func test_the_clock_stands_still_while_the_player_is_dead() -> void:
	await _stage()
	var pendulum: Pendulum = load("res://nodes/environment/traps/pendulum/pendulum.tscn").instantiate()
	add_child(pendulum)
	pendulum.global_position = player().global_position + Vector2(0.0, -300.0)
	await physics_frames(50)
	player().die()
	await physics_frames(2)
	for i in 240:
		if not player().is_dead:
			break
		await physics_frames(1)
	check(not player().is_dead, "the player respawned")
	await physics_frames(1)
	check_near(float(_rigid._ticks), float(pendulum._tick), 1.0, "cog and pendulum are on one clock after a respawn")
