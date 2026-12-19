extends HoundTest

const COURSE := [
	"..........................................................",
	"..........................................................",
	"..........................................................",
	"...............................######.....................",
	"..........................................................",
	"S...................####.............................P....",
	"#######....#####....####.....#############....############",
	"#######....#####....####.....#############....############",
]
const SAMPLE_EVERY := 6
const MATCH_PX := 1.5


func test_the_drawn_route_is_the_path_it_runs() -> void:
	await host_level()
	for scene in [HOUND, RUNNER, LEAPER]:
		var label := (scene as String).get_file().get_basename()
		var made := arena(COURSE)
		await place_player(made, made.cell("P"))
		var hound := spawn(made, made.cell("S"), {"lunge_range": 0.0}, scene)
		hound.wake()
		var flown := PackedVector2Array()
		var shots := []
		var blank := 0
		var hunting := 0
		var frame := 0
		while frame < ticks_for(15.0):
			frame += 1
			await get_tree().physics_frame
			flown.append(hound.global_position)
			if hound.state_name() == &"HUNT" and hound.hunt.is_navigating():
				hunting += 1
				if hound.route_line.dots.is_empty():
					blank += 1
				if frame % SAMPLE_EVERY == 0 and hound.route_line.hold == 0 and hound.route_line.dots.size() > 1:
					shots.append([flown.size() - 1, hound.route_line.dots.duplicate()])
			if hound.hunt.is_holding() and not hound.hunt.is_navigating():
				break
		var worst := 0.0
		var total := 0.0
		var count := 0
		for shot in shots:
			var from: int = shot[0]
			for point in shot[1] as PackedVector2Array:
				var gap := _distance_to_path(point, flown, from)
				worst = maxf(worst, gap)
				total += gap
				count += 1
		check(hound.hunt.is_holding(), "%s reaches the player" % label)
		check(shots.size() > 10, "%s: route samples taken (%d)" % [label, shots.size()])
		check(worst <= MATCH_PX, "%s: every drawn dot lies on the path it then runs (worst %.2f px)" % [label, worst])
		check(blank == 0, "%s: the line never blinks out while it runs a route (%d of %d ticks)" % [label, blank, hunting])
		metric(label + "_worst_px", snappedf(worst, 0.001))
		metric(label + "_mean_px", snappedf(total / maxi(count, 1), 0.001))
		metric(label + "_points_checked", count)
		await finish(made)


func test_show_route_off_draws_nothing() -> void:
	await host_level()
	var made := arena(COURSE)
	await place_player(made, made.cell("P"))
	var hound := spawn(made, made.cell("S"), {"lunge_range": 0.0, "show_route": false})
	hound.wake()
	var drawn := 0
	for frame in ticks_for(3.0):
		await get_tree().physics_frame
		if hound.route_line.visible or not hound.route_line.dots.is_empty():
			drawn += 1
	check(hound.hunt.is_navigating() or hound.hunt.is_holding(), "it still hunts")
	check(drawn == 0, "no dots with show_route off (%d ticks)" % drawn)
	await finish(made)


func _distance_to_path(point: Vector2, path: PackedVector2Array, from: int) -> float:
	var best := INF
	for i in range(maxi(from, 1), path.size()):
		var a := path[i - 1]
		var b := path[i]
		var closest := Geometry2D.get_closest_point_to_segment(point, a, b)
		best = minf(best, point.distance_to(closest))
	return best
