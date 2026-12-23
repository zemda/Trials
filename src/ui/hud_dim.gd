class_name HudDim
extends Node
## Leaves the timer and the ability icons a part of their light while something behind them has to be seen.

const HUD := &"hud"
const DIMMED := &"dimmed"
## what is left of their light, and how much of it goes in a second
const LEFT := 0.33
const FADE := 3.0


# the hud outlives the level
func _exit_tree() -> void:
	light()


func dim() -> void:
	get_tree().set_group(HUD, DIMMED, true)


func light() -> void:
	get_tree().set_group(HUD, DIMMED, false)
