extends HoundTest

const CATCH_SECONDS := 15.0

const GAPS := [
	"..........................................",
	"..........................................",
	"S......................................P..",
	"#####...#####....######...#####...########",
]
const STEPS := [
	"...............................",
	"...............................",
	"......................P........",
	"..................#############",
	"..............#####............",
	"..........#########............",
	"S.....#############............",
	"###############################",
]
const DROPS := [
	"S.......................",
	"######..................",
	"........................",
	"........######..........",
	"........................",
	"................P.......",
	"########################",
]
const CEILING := [
	"...............",
	"...........P...",
	"#######....#...",
	"...........#...",
	"S..........#...",
	"###############",
]


func test_catches_a_standing_player_across_arenas() -> void:
	await host_level()
	for entry in [["gaps", GAPS], ["steps", STEPS], ["drops", DROPS], ["ceiling", CEILING]]:
		var label: String = entry[0]
		var made := arena(entry[1])
		await place_player(made, made.cell("P"))
		var hound := spawn(made, made.cell("S"), {"lethal": false})
		hound.wake()
		var seconds := await wait_for(func() -> bool: return hound.catches > 0, CATCH_SECONDS)
		check(seconds >= 0.0, "%s: no catch in %.0f s (state %s, on %s, %s)" % [label, CATCH_SECONDS,
				hound.state_name(), cell_of(made, hound), hound.hunt.last_failure])
		metric("catch_seconds_" + label, snappedf(seconds, 0.01))
		await finish(made)
