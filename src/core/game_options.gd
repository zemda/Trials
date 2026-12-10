class_name GameOptions
extends RefCounted
## Gameplay toggles stored next to the other settings in user://settings.cfg.
## Static and independent of the settings screen, because that screen is only
## instantiated while the menu is open.

const CONFIG_PATH: String = "user://settings.cfg"
const SECTION: String = "gameplay"
const DEFAULTS: Dictionary = {
	"ghost_enabled": true,
	"screen_shake_enabled": true,
}


static func ghost_enabled() -> bool:
	return _get_flag("ghost_enabled")


static func screen_shake_enabled() -> bool:
	return _get_flag("screen_shake_enabled")


static func set_ghost_enabled(value: bool) -> void:
	_set_flag("ghost_enabled", value)


static func set_screen_shake_enabled(value: bool) -> void:
	_set_flag("screen_shake_enabled", value)


static func _get_flag(key: String) -> bool:
	var config := ConfigFile.new()
	# A missing or unreadable file simply means "defaults".
	if config.load(CONFIG_PATH) != OK:
		return DEFAULTS[key]
	return bool(config.get_value(SECTION, key, DEFAULTS[key]))


static func _set_flag(key: String, value: bool) -> void:
	var config := ConfigFile.new()
	# Load first so audio/video/controls sections are preserved.
	config.load(CONFIG_PATH)
	config.set_value(SECTION, key, value)
	config.save(CONFIG_PATH)
