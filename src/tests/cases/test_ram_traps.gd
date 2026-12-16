extends RamTest

const RAIL_SAW := "res://nodes/environment/traps/rail_saw/rail_saw.tscn"
const HOUND := "res://nodes/enemy/hound/Hound.tscn"

const CAVE := [
	"##################################",
	"#................................#",
	"#................................#",
	"#................................#",
	"#.........##.....................#",
	"#.........##.....................#",
	"#....R....##.....................#",
	"##################################",
]
const OPEN := [
	"#................................#",
	"#................................#",
	"#................................#",
	"#................................#",
	"#................................#",
	"#................................#",
	"#....R...........................#",
	"##################################",
]


func _trap(scene: String, at: Vector2, props := {}) -> Node2D:
	var node: Node2D = load(scene).instantiate()
	for key in props:
		node.set(key, props[key])
	node.position = at
	add_child(node)
	return node


func test_a_falling_stalactite_kills_it() -> void:
	await host_level()
	var made := arena(CAVE)
	var ram := spawn(made, made.cell("R"))
	var ceiling := floor_y(made, 1)
	var stalactite := _trap(STALACTITE, Vector2(ram.global_position.x, ceiling), {"trigger_width": 100.0}) as Stalactite
	await physics_frames(2)
	await stand(made.center(made.cell("R") + Vector2i(5, 0)).x + 8.0, floor_y(made, 4), 2)
	var cause := [-1]
	ram.died.connect(func() -> void: cause[0] = stalactite.state)
	var ref: WeakRef = weakref(ram)
	var died := await wait_for(func() -> bool: return cause[0] >= 0, 2.0)
	check(died >= 0 and cause[0] == Stalactite.State.FALLING, "the falling stalactite kills the ram")
	check(await wait_for(func() -> bool: return ref.get_ref() == null, 1.5) >= 0, "the dead ram is removed")
	stalactite.queue_free()
	await finish(made)


func test_a_crusher_slam_kills_it() -> void:
	await host_level()
	var made := arena(OPEN)
	var ram := spawn(made, made.cell("R"))
	var crusher := _trap(CRUSHER, ram.global_position + Vector2(0.0, -Ram.BACK_HEIGHT - 40.0 - 16.0),
			{"mode": Crusher.Mode.CYCLE, "period": 1.0}) as Crusher
	var cause := [-1]
	ram.died.connect(func() -> void: cause[0] = crusher.state)
	var died := await wait_for(func() -> bool: return cause[0] >= 0, 2.5)
	check(died >= 0 and cause[0] == Crusher.State.SLAM, "the slam kills the ram (crusher state %d)" % cause[0])
	crusher.queue_free()
	await finish(made)


func test_a_resting_crusher_in_its_lane_is_a_wall() -> void:
	await host_level()
	var made := arena(OPEN)
	var ram := spawn(made, made.cell("R"))
	var ground := floor_y(made, 7)
	var block_left := ram.global_position.x + 200.0
	var crusher := _trap(CRUSHER, Vector2(block_left + 16.0, ground - 24.0), {"size": Vector2i(2, 3)}) as Crusher
	await physics_frames(2)
	await stand(ram.global_position.x + 120.0, ground, 0)
	await wait_for(state_is(ram, &"WINDUP"), 1.0)
	await stand(ram.global_position.x - 60.0, ground - 40.0, 0)
	check(await wait_for(state_is(ram, &"STUN"), 3.0) >= 0, "it is dazed against the crusher")
	check_near(ram.global_position.x + Ram.HALF_WIDTH, block_left, 1.0, "its head is against the crusher block")
	crusher.queue_free()
	await finish(made)


func test_a_saw_kills_it() -> void:
	await host_level()
	var made := arena(OPEN)
	var ram := spawn(made, made.cell("R") + Vector2i(10, 0))
	var saw := _trap(RAIL_SAW, ram.global_position + Vector2(-120.0, -20.0),
			{"points": PackedVector2Array([Vector2.ZERO, Vector2(240.0, 0.0)]), "speed": 240.0}) as RailSaw
	var cause := [""]
	ram.died.connect(func() -> void: cause[0] = "saw %.1f px away" % saw.blade_position().distance_to(ram.global_position + Vector2(0.0, -20.0)))
	var died := await wait_for(func() -> bool: return cause[0] != "", 2.0)
	check(died >= 0, "the saw kills the ram")
	metric("saw_distance_at_death", cause[0])
	saw.queue_free()
	await finish(made)


func test_other_enemies_neither_stop_it_nor_get_hurt() -> void:
	await host_level()
	var made := arena(OPEN)
	var ram := spawn(made, made.cell("R"))
	var hound := made.spawn(HOUND, made.cell("R") + Vector2i(14, 0)) as Hound
	hound.lethal = false
	hound.wake_range = 0.0
	await physics_frames(2)
	var ground := floor_y(made, 7)
	var hound_x := hound.global_position.x
	await stand(ram.global_position.x + 120.0, ground, 0)
	await wait_for(state_is(ram, &"WINDUP"), 1.0)
	await stand(ram.global_position.x - 60.0, ground - 40.0, 0)
	var passed := await wait_for(func() -> bool: return ram.global_position.x > hound_x + Ram.HALF_WIDTH, 2.0)
	check(passed >= 0 and (ram.is_charging() or ram.is_stunned()), "the charge runs through the hound (state %s)" % ram.state_name())
	check(is_instance_valid(hound) and absf(hound.global_position.x - hound_x) < 0.5 and hound.state_name() == &"SLEEP", "the hound is neither shoved nor woken")
	await finish(made)
