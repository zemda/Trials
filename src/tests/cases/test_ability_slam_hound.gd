extends HoundTest

const ROOM := [
	"..........",
	"....P.....",
	"..........",
	"..........",
	"..........",
	"..........",
	"....S.....",
	"##########",
]


func test_a_slam_bounces_off_a_hound_and_staggers_it() -> void:
	await host_level()
	var made := arena(ROOM)
	var hound := spawn(made, made.cell("S"), {"lethal": false})
	hound.wake()
	player().abilities.set_all(AbilityCatalog.flag(PlayerAbilities.SLAM))
	await place_player(made, made.cell("P"), 1)
	await between_ticks()
	press(AbilityInputs.SLAM)
	await get_tree().physics_frame
	release(AbilityInputs.SLAM)
	var bounced := await wait_for(func() -> bool: return player().velocity.y < 0.0, 1.0)
	check(bounced >= 0.0, "the slam bounces off the hound")
	check_near(player().velocity.y, -player().movement_data.slam_bounce_speed, 30.0, "the bounce is slam_bounce_speed")
	check(hound.state_name() == &"RECOVER", "the hound staggers (state %s)" % hound.state_name())
	check(hound.catches == 0 and not player().is_dead, "the hound did not catch the player")
	player().abilities.set_all(0)
	await finish(made)
