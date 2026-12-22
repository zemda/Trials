class_name LevelInfo
extends Resource

@export_file_path("*.tscn") var path: String
## the scenes after the first one, none for a level of a single act
@export_file_path("*.tscn") var acts: PackedStringArray
@export var title: String
## what the list of levels calls it
@export var place: String
@export var view: LevelView
@export var board: String
## none keeps the usual track
@export var music: AudioStream


func scenes() -> PackedStringArray:
	return PackedStringArray([path]) + acts
