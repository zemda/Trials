@tool
extends EditorPlugin

const TightResources := preload("res://addons/tight_pack/tight_resources.gd")

var _resources := TightResources.new()


func _enter_tree() -> void:
	add_export_plugin(_resources)


func _exit_tree() -> void:
	remove_export_plugin(_resources)
