class_name ThemeFiles
extends RefCounted

const DIR := "res://levels/background/themes/"


static func named(theme_name: String) -> BackgroundTheme:
	return load(DIR + theme_name.to_lower() + ".tres")


static func names() -> PackedStringArray:
	var found := PackedStringArray()
	for file in DirAccess.get_files_at(DIR):
		if file.ends_with(".tres"):
			found.append(file.get_basename())
	return found
