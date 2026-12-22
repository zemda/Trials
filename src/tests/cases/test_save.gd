extends TrialsTest

const LEVEL := "res://levels/level12/Level12.tscn"
const HEAVY_PLATE := ^"Switches/SwitchPlate2"
const ITS_GATE := ^"Switches/SwitchGate2"


func test_a_continued_run_is_the_same_as_after_the_restart_key() -> void:
	var saves := GameManager.saves
	var place := SavedRun.short_name(LEVEL)
	saves.enabled = true
	GameManager.start_single_level(LEVEL)
	await SceneChanger.scene_loaded
	var level := get_tree().current_scene as LevelManager
	var plate: SwitchPlate = level.get_node(HEAVY_PLATE)
	await _stand_at(plate.global_position)
	plate.heavy_press()
	await _stand_at(plate.global_position)
	for flag: Checkpoint in get_tree().get_nodes_in_group("checkpoints").slice(0, 2):
		await _stand_at(flag.global_position)
	await physics_frames(60)
	check(saves.find(place).session.clock.time >= GameManager.get_current_run_time() + level.setback(), "a killed game wins time back")
	saves.keep()
	var run := saves.find(place)
	player().die()
	await level.progressed
	var restarted := _state_of(level)
	check(restarted.gate, "the checkpoint does not keep the gate open")
	var left_at := GameManager.get_level_time()
	GameManager.go_to_main_menu()
	await SceneChanger.scene_loaded

	if check(run != null and run.still_fits() and saves.find(place) != null, "the run is not saved"):
		run.recording = saves.find(place).recording
		GameManager.continue_run(run)
		await SceneChanger.scene_loaded
		level = get_tree().current_scene as LevelManager
		await level.progressed
		var continued := _state_of(level)
		for what: String in restarted:
			check(continued[what] == restarted[what], "%s is %s instead of %s" % [what, continued[what], restarted[what]])
		check(GameManager.session.record.total_deaths() == 0, "leaving counts as a death")
		await physics_frames(60)
		var now := GameManager.get_level_time()
		saves.keep_ghost(LEVEL, now)
		var tape := SavedGhost.tape_for(LEVEL, LEVEL)
		check(tape != null and tape.part_at(left_at - 0.5) != null and tape.part_at(now - 0.5) != null, "the recording does not go on")
		run.scene_hash = ""
		check(not run.still_fits(), "a run is offered in a level that changed")
	saves.finish()
	DirAccess.remove_absolute(SavedGhost.path_for(LEVEL))
	check(saves.find(place) == null, "a finished run is still offered")
	saves.enabled = false


func test_a_save_that_fails_leaves_the_one_before() -> void:
	var path := "user://save_file_test"
	check(SaveFile.write(path, "before"), "the file cannot be written")
	DirAccess.make_dir_absolute(path + SaveFile.TEMP)
	check(not SaveFile.write(path, "after"), "a failed write is not reported")
	check(SaveFile.read(path) == "before", "a failed write loses the save")
	DirAccess.remove_absolute(path + SaveFile.TEMP)
	DirAccess.remove_absolute(path)


func _state_of(level: LevelManager) -> Dictionary:
	return {
		"checkpoint": level.get_path_to(level.current_checkpoint()),
		"player": player().global_position.round(),
		"clock": snappedf(GameManager.get_current_run_time(), 0.05),
		"gate": level.get_node(ITS_GATE).is_open(),
		"kept": KeptState.capture(level),
		"next dice roll": randi(),
	}


func _stand_at(spot: Vector2) -> void:
	for tick in 20:
		player().teleport(spot)
		player().velocity = Vector2.ZERO
		await physics_frames(1)
