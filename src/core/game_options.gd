class_name GameOptions
extends RefCounted

class Events extends RefCounted:
	signal changed(section: String, key: String)

const CONFIG_PATH: String = "user://settings.cfg"
const AUDIO := "audio"
const VIDEO := "video"
const GAMEPLAY := "gameplay"
const CONTROLS := "controls"
const DEFAULT_VOLUME := 0.5
const DEFAULTS: Dictionary = {
	"ghost_enabled": true,
	"rig_enabled": true,
	"screen_shake_enabled": true,
	"smooth_motion_enabled": true,
}

static var events := Events.new()
static var _config: ConfigFile
static var _batch_depth := 0
static var _dirty := false


static func ghost_enabled() -> bool:
	return _flag("ghost_enabled")


static func rig_enabled() -> bool:
	return _flag("rig_enabled")


static func screen_shake_enabled() -> bool:
	return _flag("screen_shake_enabled")


static func smooth_motion_enabled() -> bool:
	return _flag("smooth_motion_enabled")


static func depth_quality() -> int:
	return clampi(int(_read(GAMEPLAY, "depth_quality", default_depth_quality())), DepthQuality.OFF, DepthQuality.FULL)


static func default_depth_quality() -> int:
	return DepthQuality.SIMPLE if OS.has_feature("web") else DepthQuality.FULL


static func volume(bus: String) -> float:
	return float(_read(AUDIO, bus.to_lower() + "_volume", DEFAULT_VOLUME))


static func fullscreen() -> bool:
	return bool(_read(VIDEO, "fullscreen", false))


static func vsync() -> bool:
	return bool(_read(VIDEO, "vsync", true))


# 0 is the default size, -1 comes from files saved before the dropdown had it
static func resolution_index() -> int:
	return maxi(int(_read(VIDEO, "resolution_index", 0)), 0)


static func has_bindings(action: String) -> bool:
	return not bindings(action).is_empty()


# a single binding used to be saved as a dictionary instead of an array
static func bindings(action: String) -> Array:
	var saved: Variant = _read(CONTROLS, action, [])
	var list: Array = [saved] if saved is Dictionary else (saved if saved is Array else [])
	return list.filter(func(binding: Variant) -> bool: return binding is Dictionary and not binding.is_empty())


static func set_ghost_enabled(value: bool) -> void:
	_write(GAMEPLAY, "ghost_enabled", value)


static func set_rig_enabled(value: bool) -> void:
	_write(GAMEPLAY, "rig_enabled", value)


static func set_screen_shake_enabled(value: bool) -> void:
	_write(GAMEPLAY, "screen_shake_enabled", value)


static func set_depth_quality(value: int) -> void:
	_write(GAMEPLAY, "depth_quality", value)


static func set_smooth_motion_enabled(value: bool) -> void:
	_write(GAMEPLAY, "smooth_motion_enabled", value)
	apply_smooth_motion(Engine.get_main_loop() as SceneTree, value)


static func set_volume(bus: String, value: float) -> void:
	_write(AUDIO, bus.to_lower() + "_volume", value)


static func set_fullscreen(value: bool) -> void:
	_write(VIDEO, "fullscreen", value)


static func set_vsync(value: bool) -> void:
	_write(VIDEO, "vsync", value)


static func set_resolution_index(value: int) -> void:
	_write(VIDEO, "resolution_index", value)


static func set_bindings(action: String, value: Array) -> void:
	_write(CONTROLS, action, value)


# changes made inside are written to disk once at the end
static func batch(changes: Callable) -> void:
	_batch_depth += 1
	changes.call()
	_batch_depth -= 1
	if _batch_depth == 0 and _dirty:
		_save()


static func reload() -> void:
	_config = null


static func reset() -> void:
	_config = ConfigFile.new()
	if FileAccess.file_exists(CONFIG_PATH):
		DirAccess.remove_absolute(CONFIG_PATH)
	events.changed.emit("", "")


# what the physics_interpolation project setting does at startup, which also turns the jitter fix off
static func apply_smooth_motion(tree: SceneTree, enabled: bool) -> void:
	tree.physics_interpolation = enabled
	Engine.physics_jitter_fix = 0.0 if enabled else ProjectSettings.get_setting("physics/common/physics_jitter_fix")


static func _flag(key: String) -> bool:
	return bool(_read(GAMEPLAY, key, DEFAULTS[key]))


static func _read(section: String, key: String, default: Variant) -> Variant:
	return _file().get_value(section, key, default)


static func _write(section: String, key: String, value: Variant) -> void:
	var config := _file()
	if config.has_section_key(section, key) and config.get_value(section, key) == value:
		return
	config.set_value(section, key, value)
	events.changed.emit(section, key)
	if _batch_depth > 0:
		_dirty = true
	else:
		_save()


static func _file() -> ConfigFile:
	if _config == null:
		_config = ConfigFile.new()
		_config.load(CONFIG_PATH)
	return _config


static func _save() -> void:
	_dirty = false
	_config.save(CONFIG_PATH)
