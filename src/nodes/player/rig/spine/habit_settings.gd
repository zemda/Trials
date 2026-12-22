class_name HabitSettings
extends Resource
## what he does while he stands around

@export_group("Breath", "breath_")
@export var breath_time := 2.3
## cells
@export var breath_lift := 2.15
## the head comes this share of a breath after the chest
@export var breath_head_late := 0.06
@export_group("Out of breath", "tired_")
## how much faster and deeper he breathes after a run
@export var tired_faster := 0.75
@export var tired_deeper := 0.25
## seconds of running until he is, and of rest until he is not
@export var tired_after := 2.0
@export var tired_until := 5.0
@export_group("Weight", "weight_")
## from one leg onto the other (cells)
@export var weight_shift := 2.0
@export var weight_time := 5.2
@export_group("Eyes")
@export var blink_time := 2.9
@export var blink := 0.1
@export var glance_time := 3.1
@export var glance := 0.9
@export_group("")
## how long it takes to settle into all this
@export var calm_down := 0.6
