@tool
extends EditorExportPlugin
## The web build comes in several packs, every other build stays one.

const PackSplit := preload("res://addons/tight_pack/pack_split.gd")

var _page := ""


func _get_name() -> String:
	return "WebPacks"


func _export_begin(features: PackedStringArray, _is_debug: bool, path: String, _flags: int) -> void:
	_page = path if features.has("web") and path.get_extension() == "html" else ""


## everything is written by now
func _export_end() -> void:
	if _page.is_empty():
		return
	var place := _page if _page.is_absolute_path() else ProjectSettings.globalize_path("res://").path_join(_page).simplify_path()
	_page = ""
	var error := PackSplit.new().split(place)
	if error != OK:
		push_error("WebPacks: the web build stays one pack, " + error_string(error))
