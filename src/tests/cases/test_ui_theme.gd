extends TrialsTest

const SCENES := [
	"res://ui/timer/TimerUI.tscn",
	"res://ui/pause_screen/PauseScreen.tscn",
	"res://ui/start_screen/StartScreen.tscn",
]


func _variations(node: Node, found: Array[Control]) -> void:
	var control := node as Control
	if control != null and control.theme_type_variation != &"":
		found.append(control)
	for child in node.get_children():
		_variations(child, found)


func _check_styles(scene: Node, label: String) -> void:
	var styled: Array[Control] = []
	_variations(scene, styled)
	check(not styled.is_empty(), "%s uses theme variations" % label)
	for control in styled:
		check(control.has_theme_font_size("font_size", control.theme_type_variation),
				"%s: %s variation %s exists in the theme" % [label, control.name, control.theme_type_variation])


func test_hud_label_styles_resolve_in_the_level() -> void:
	await load_level("res://levels/level01/Level01.tscn")
	_check_styles(get_tree().current_scene, "level hud")


func test_menu_label_styles_resolve_in_their_scene_theme() -> void:
	for path in SCENES:
		var scene: Node = load(path).instantiate()
		get_tree().root.add_child(scene)
		_check_styles(scene, path)
		scene.queue_free()
