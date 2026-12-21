class_name VersionInfo
extends RefCounted

const VERSION := "1.1.0" # x-release-please-version


static func get_version() -> String:
	return "v" + VERSION


static func get_full_version_string() -> String:
	var version := get_version()

	if OS.has_feature("debug"):
		version += " (Debug)"

	return version
