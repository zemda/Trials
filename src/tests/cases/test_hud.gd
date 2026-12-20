extends TrialsTest


func _tag() -> Control:
	return get_tree().current_scene.get_node("Timer/TimerUi/LevelTag")


func test_level_tag_shows_the_title_and_counts_deaths_of_the_run() -> void:
	await load_level("res://levels/level01/Level01.tscn")
	var tag := _tag()
	var title: Label = tag.get_node("Panel/Row/Title")
	var count: Label = tag.get_node("Panel/Row/Deaths/Count")
	check(title.text == LevelCatalog.find("res://levels/level01/Level01.tscn").title, "the tag shows the catalog title (got '%s')" % title.text)
	check(count.text == "0", "no deaths at the start (got %s)" % count.text)

	player().die()
	await physics_frames(60)
	check(count.text == "1", "a death raises the counter (got %s)" % count.text)

	await load_level("res://levels/level01/Level01.tscn")
	count = _tag().get_node("Panel/Row/Deaths/Count")
	check(count.text == "0", "a new run starts again from zero (got %s)" % count.text)
