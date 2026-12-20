extends TrialsTest

const CONFIG_PATH := "user://settings.cfg"


func test_options_are_read_once_and_written_on_change() -> void:
	GameOptions.reset()
	GameOptions.set_volume("Music", 0.25)
	var written := FileAccess.get_file_as_string(CONFIG_PATH)

	var other := ConfigFile.new()
	other.load(CONFIG_PATH)
	other.set_value("gameplay", "rig_enabled", false)
	other.save(CONFIG_PATH)
	check(GameOptions.rig_enabled(), "the file was read again behind the cache")
	GameOptions.reload()
	check(not GameOptions.rig_enabled() and is_equal_approx(GameOptions.volume("Music"), 0.25), "reload did not read the file")

	GameOptions.set_volume("Music", 0.25)
	GameOptions.reload()
	check(FileAccess.get_file_as_string(CONFIG_PATH) != written, "the file lost an edit")
	GameOptions.reset()
	check(not FileAccess.file_exists(CONFIG_PATH) and GameOptions.rig_enabled(), "reset did not clear the file and the cache")


func test_changes_are_announced_once_and_batched_into_one_save() -> void:
	GameOptions.reset()
	var seen: Array[String] = []
	var listener := func(section: String, key: String) -> void: seen.append(section + "/" + key)
	GameOptions.events.changed.connect(listener)
	GameOptions.set_vsync(false)
	GameOptions.set_vsync(false)
	check(seen == ["video/vsync"], "announced %s" % [seen])

	GameOptions.batch(func() -> void:
		GameOptions.set_fullscreen(true)
		GameOptions.set_resolution_index(2)
		check(not _saved_has("fullscreen"), "saved before the batch ended"))
	check(_saved_has("fullscreen") and _saved_has("resolution_index"), "the batch was not saved")
	GameOptions.events.changed.disconnect(listener)
	GameOptions.reset()


func test_a_single_saved_binding_is_still_understood() -> void:
	GameOptions.reset()
	var legacy := ConfigFile.new()
	legacy.set_value("controls", "dash", {"type": "key", "keycode": KEY_Z})
	legacy.set_value("controls", "slam", {})
	legacy.save(CONFIG_PATH)
	GameOptions.reload()
	check(GameOptions.bindings("dash") == [{"type": "key", "keycode": KEY_Z}], "a lone binding was lost")
	check(not GameOptions.has_bindings("slam") and not GameOptions.has_bindings("grapple"), "empty bindings count as saved")
	GameOptions.reset()


func _saved_has(key: String) -> bool:
	var file := ConfigFile.new()
	file.load(CONFIG_PATH)
	return file.has_section_key("video", key)
