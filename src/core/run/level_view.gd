class_name LevelView
extends Resource
## paths, so the list of levels does not load every map

@export_file_path("*.tres") var theme: String
## for a level that has a depth scene of its own
@export_file_path("*.tscn") var depth: String
## its origin comes to the spot
@export_file_path("*.tscn") var ground := "res://ui/world_window/grounds/strip.tscn"
@export var spot := Vector2.ZERO
## on the ground next to the spot, where there is room for a thing
@export var beside := Vector2(-34.0, 0.0)
## the name of the game, where it stands
@export_file_path("*.tscn") var word: String
## on the screen
@export var anchor := Vector2(140.0, 236.0)
@export var backdrop_height := 0.0
