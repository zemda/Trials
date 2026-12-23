class_name HudDim
extends Node

const HUD := &"hud"
const DIMMED := &"dimmed"
const LEFT := 0.33
const FADE := 3.0


func _exit_tree() -> void:
	light()


func dim() -> void:
	get_tree().set_group(HUD, DIMMED, true)


func light() -> void:
	get_tree().set_group(HUD, DIMMED, false)
