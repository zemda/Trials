class_name GameOptions
extends RefCounted

const CONFIG_PATH: String = "user://settings.cfg"
const SECTION: String = "gameplay"
const DEFAULTS: Dictionary = {
	"ghost_enabled": true,
	"rig_enabled": true,
	"screen_shake_enabled": true,
	"smooth_motion_enabled": true,
}


static func ghost_enabled() -> bool:
	return _get_flag("ghost_enabled")


static func rig_enabled() -> bool:
	return _get_flag("rig_enabled")


static func screen_shake_enabled() -> bool:
	return _get_flag("screen_shake_enabled")


static func smooth_motion_enabled() -> bool:
	return _get_flag("smooth_motion_enabled")


static func depth_quality() -> int:
	var config := ConfigFile.new()
	config.load(CONFIG_PATH)
	return clampi(int(config.get_value(SECTION, "depth_quality", default_depth_quality())), DepthQuality.OFF, DepthQuality.FULL)


static func default_depth_quality() -> int:
	return DepthQuality.SIMPLE if OS.has_feature("web") else DepthQuality.FULL


static func set_ghost_enabled(value: bool) -> void:
	_set_flag("ghost_enabled", value)


static func set_rig_enabled(value: bool) -> void:
	_set_flag("rig_enabled", value)


static func set_screen_shake_enabled(value: bool) -> void:
	_set_flag("screen_shake_enabled", value)


static func set_depth_quality(value: int) -> void:
	var config := ConfigFile.new()
	config.load(CONFIG_PATH)
	config.set_value(SECTION, "depth_quality", value)
	config.save(CONFIG_PATH)


static func set_smooth_motion_enabled(value: bool) -> void:
	_set_flag("smooth_motion_enabled", value)
	apply_smooth_motion(Engine.get_main_loop() as SceneTree, value)


# what the physics_interpolation project setting does at startup, which also turns the jitter fix off
static func apply_smooth_motion(tree: SceneTree, enabled: bool) -> void:
	tree.physics_interpolation = enabled
	Engine.physics_jitter_fix = 0.0 if enabled else ProjectSettings.get_setting("physics/common/physics_jitter_fix")


static func _get_flag(key: String) -> bool:
	var config := ConfigFile.new()
	if config.load(CONFIG_PATH) != OK:
		return DEFAULTS[key]
	return bool(config.get_value(SECTION, key, DEFAULTS[key]))


static func _set_flag(key: String, value: bool) -> void:
	var config := ConfigFile.new()
	config.load(CONFIG_PATH)
	config.set_value(SECTION, key, value)
	config.save(CONFIG_PATH)
