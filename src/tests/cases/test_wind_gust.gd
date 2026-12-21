extends WindTest

const PROBE := Vector2(0.0, -200.0)


func _sample(count: int) -> Array[float]:
	var out: Array[float] = []
	for i in count:
		out.append(WindZone.wind_at(ORIGIN + PROBE).x)
		await get_tree().physics_frame
	return out


func _gust_zone(props: Dictionary) -> WindZone:
	props["pattern"] = WindZone.Pattern.GUST
	return add_zone(PROBE, Vector2i(10, 10), Vector2.RIGHT, 1.0, props)


func test_cycle_timing() -> void:
	await arena_begin()
	_gust_zone({"on_time": 1.0, "off_time": 1.0, "ramp": 0.4})
	await physics_frames(1)
	var s := await _sample(240)
	var peak := 0.0
	for value in s:
		peak = maxf(peak, value)
	metric("peak_accel", peak)
	check_near(peak, WindZone.BASE_ACCEL, 0.5, "a gust reaches its full strength")
	check_near(s[30], WindZone.BASE_ACCEL, 0.5, "full strength mid-gust")
	check_near(s[90], 0.0, 0.001, "calm between gusts")
	check(s[0] < 0.05 * WindZone.BASE_ACCEL, "a gust never snaps on")
	for i in 120:
		check_near(s[i + 120], s[i], 0.001, "the cycle repeats every 2 s (tick %d)" % i)
	var rising := true
	var falling := true
	for i in range(1, 25):
		rising = rising and s[i] >= s[i - 1]
	for i in range(36, 60):
		falling = falling and s[i] <= s[i - 1]
	check(rising and falling, "the gust swells in and dies down smoothly")
	var biggest_step := 0.0
	for i in range(1, s.size()):
		biggest_step = maxf(biggest_step, absf(s[i] - s[i - 1]))
	metric("largest_step_per_tick", snappedf(biggest_step, 0.1))
	check(biggest_step < 0.1 * WindZone.BASE_ACCEL, "no tick changes the wind by more than 10 percent of full")
	await arena_end()
