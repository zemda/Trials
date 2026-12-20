extends Node
##   tools/godot.sh res://tests/tools/ui_shot.tscn -- <output folder> <loading|settings_audio|settings_video|settings_controls|stats|leaderboard|level_select>...

const STAGES := {
	"loading": "_loading",
	"settings_audio": "_settings",
	"settings_video": "_settings",
	"settings_controls": "_settings",
	"stats": "_stats",
	"leaderboard": "_leaderboard",
	"level_select": "_level_select",
}


func _ready() -> void:
	var shooter := Shooter.new()
	shooter.name = "Shooter"
	get_tree().root.add_child.call_deferred(shooter)


class Shooter extends Node:
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		get_window().always_on_top = false
		var args := OS.get_cmdline_user_args()
		if args.size() < 2:
			print("usage: res://tests/tools/ui_shot.tscn -- <output folder> <screen>...")
			get_tree().quit(1)
			return
		_run(args)

	func _run(args: PackedStringArray) -> void:
		DirAccess.make_dir_recursive_absolute(args[0])
		for name in args.slice(1):
			var holder := CanvasLayer.new()
			var backdrop := ColorRect.new()
			backdrop.color = Color(0.03, 0.03, 0.05)
			backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
			holder.add_child(backdrop)
			get_tree().root.add_child(holder)
			await call(STAGES[name], holder, name)
			await get_tree().create_timer(0.7).timeout
			var path := args[0].path_join(name + ".png")
			get_viewport().get_texture().get_image().save_png(path)
			print("SHOT ", path)
			holder.queue_free()
			if name == "loading":
				LoadingScreen.hide_loading_screen()
				await get_tree().create_timer(0.6).timeout
		get_tree().quit()

	func _loading(_holder: Node, _name: String) -> void:
		LoadingScreen.show_loading_screen(true, "Level 03")
		LoadingScreen.update_progress(0.6)

	func _settings(holder: Node, name: String) -> void:
		var screen: Control = load("res://ui/settings_screen/SettingsScreen.tscn").instantiate()
		holder.add_child(screen)
		screen.show_settings()
		screen.get_node("VBoxContainer/TabContainer").current_tab = ["settings_audio", "settings_video", "settings_controls"].find(name)

	func _stats(holder: Node, _name: String) -> void:
		var screen: Control = load("res://ui/containers/stats_container.tscn").instantiate()
		holder.add_child(screen)
		screen.visible = true
		screen.update_stats()

	func _leaderboard(holder: Node, _name: String) -> void:
		var screen: Control = load("res://ui/containers/talo_leaderboard_container.tscn").instantiate()
		holder.add_child(screen)
		screen.visible = true
		screen.initialize()

	func _level_select(holder: Node, _name: String) -> void:
		var screen: Control = load("res://ui/start_screen/level_select/LevelSelect.tscn").instantiate()
		holder.add_child(screen)
		screen.open()

	func _frames(count: int) -> void:
		for i in count:
			await get_tree().process_frame
