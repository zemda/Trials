extends ShotTest

const OPEN := [
	"............................",
	"............................",
	"............................",
	"............................",
	"............................",
	"............................",
	"..S.......P.................",
	"############################",
]
const HIT_PX := 24.0


func test_a_standing_player_is_hit_at_every_distance() -> void:
	await stage(OPEN)
	var spitter: Enemy = await shooter(SPITTER, "S")
	var hits := 0
	var trials := 0
	for cells in [2, 4, 6, 8, 10, 12, 15, 18]:
		GameManager.place_player_in_level(spitter.global_position + Vector2(cells * 16, 0), true)
		await physics_frames(20)
		rearm(spitter)
		var before := shots.size()
		await run_until_shot(spitter, 100)
		if shots.size() > before:
			trials += 1
			if await closest_approach(80) <= HIT_PX:
				hits += 1
		await physics_frames(10)
	metric("standing_hits_of_shots", "%d/%d" % [hits, trials])
	check(trials >= 5 and hits == trials, "every shot at a standing player lands (%d of %d)" % [hits, trials])
	await finish()
