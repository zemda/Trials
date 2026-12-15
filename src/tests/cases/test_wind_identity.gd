extends WindTest


func test_no_zone_changes_nothing() -> void:
	await arena_begin()
	floor_box()
	await physics_frames(2)
	check(not WindZone.any(), "no zones registered")
	check(WindZone.wind_at(Vector2(123.0, -45.0)) == Vector2.ZERO, "wind_at is zero without zones")
	check(WindZone.wind_at(Vector2.ZERO, 500) == Vector2.ZERO, "wind_at is zero for any frame")
	var jump := await jump_once()
	metric("calm_rise", snappedf(jump.rise, 0.1))
	metric("calm_ticks", jump.ticks)
	check_near(jump.dx, 0.0, 0.001, "a calm standing jump stays straight")
	check_near(jump.rise, 73.0, 1.5, "a calm jump keeps its height")
	check(jump.ticks == 50, "a calm jump keeps its length")
	await arena_end()


func test_shot_maths_unchanged_without_zones() -> void:
	var gravity := 980.0
	var tick := 1.0 / 60.0
	var from := Vector2(0.0, 0.0)
	var target := Vector2(300.0, 40.0)
	var ticks := Projectile.flight_ticks(from, target, 60.0, gravity, tick)
	var seconds := ticks * tick
	var drop := gravity * tick * tick * ticks * (ticks + 1) * 0.5
	var expected := Vector2((target.x - from.x) / seconds, (target.y - from.y - drop) / seconds)
	var got := Projectile.launch_velocity(from, target, 60.0, gravity, tick)
	check(got == expected, "launch velocity is the analytic solve")
	var vel := Projectile.step_velocity(Vector2(10.0, -20.0), Vector2(5.0, 5.0), gravity, tick, 7)
	check(vel == Vector2(10.0, -20.0 + gravity * tick), "step velocity is gravity only")
