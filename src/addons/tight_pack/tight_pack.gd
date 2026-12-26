@tool
extends EditorPlugin

const HiddenDrawings := preload("res://addons/tight_pack/hidden_drawings.gd")
const TightResources := preload("res://addons/tight_pack/tight_resources.gd")
const WebPacks := preload("res://addons/tight_pack/web_packs.gd")

var _drawings := HiddenDrawings.new()
var _resources := TightResources.new()
var _web_packs := WebPacks.new()


func _enter_tree() -> void:
	add_export_plugin(_drawings)
	add_export_plugin(_resources)
	add_export_plugin(_web_packs)


func _exit_tree() -> void:
	remove_export_plugin(_drawings)
	remove_export_plugin(_resources)
	remove_export_plugin(_web_packs)
