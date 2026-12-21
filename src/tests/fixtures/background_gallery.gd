extends LevelManager
## BACKGROUND_SCENERY=night TRIALS_WINDOW=1 tools/godot.sh res://tests/fixtures/background_gallery.tscn
## also BACKGROUND_ZONE_SCENERY, BACKGROUND_ZONE_BELOW and BACKGROUND_HEIGHT, and [ ] switch the scenery while it runs

@onready var _background := $Background as Background


func _ready() -> void:
	super._ready()
	var names := ThemeFiles.names()
	var scenery := OS.get_environment("BACKGROUND_SCENERY").to_lower()
	if names.has(scenery):
		_background.map_theme = ThemeFiles.named(scenery)
		var old := get_node_or_null(NodePath(DepthSpawner.DEPTH_NODE))
		if old != null:
			remove_child(old)
			old.free()
		DepthSpawner.spawn(self)
	var zone := OS.get_environment("BACKGROUND_ZONE_SCENERY").to_lower()
	if names.has(zone):
		_background.zone_theme = ThemeFiles.named(zone)
	var below := OS.get_environment("BACKGROUND_ZONE_BELOW")
	if below.is_valid_float():
		_background.zone_below = below.to_float()
	var height := OS.get_environment("BACKGROUND_HEIGHT")
	if height.is_valid_float():
		_background.backdrop_height = height.to_float()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var step := {KEY_BRACKETRIGHT: 1, KEY_BRACKETLEFT: -1}.get(key.keycode, 0) as int
	if step != 0:
		var names := ThemeFiles.names()
		var next := posmod(names.find(_background.map_theme.resource_path.get_file().get_basename()) + step, names.size())
		_background.map_theme = ThemeFiles.named(names[next])
		print("scenery ", names[next])
