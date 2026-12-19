extends LevelManager
## BACKGROUND_SCENERY=night tools/godot.sh res://tests/fixtures/background_gallery.tscn
## also BACKGROUND_ZONE_SCENERY, BACKGROUND_ZONE_BELOW and BACKGROUND_HEIGHT, and [ ] switch the scenery while it runs

const Background := preload("res://levels/background/background.gd")

@onready var _background := $Background as Background


func _ready() -> void:
	super._ready()
	var names: Array = Background.Scenery.keys()
	var scenery := OS.get_environment("BACKGROUND_SCENERY").to_upper()
	if names.has(scenery):
		_background.scenery = names.find(scenery)
	var zone := OS.get_environment("BACKGROUND_ZONE_SCENERY").to_upper()
	if names.has(zone):
		_background.zone_scenery = names.find(zone)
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
		_background.scenery = posmod(_background.scenery + step, Background.Scenery.size()) as Background.Scenery
		print("scenery ", Background.Scenery.keys()[_background.scenery])
