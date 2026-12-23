class_name LevelInfo
extends Resource

@export_file_path("*.tscn") var path: String
## the scenes after the first one, none for a level of a single act
@export_file_path("*.tscn") var acts: PackedStringArray
## walked once the level is over, nothing in it is timed, counted or recorded
@export_file_path("*.tscn") var epilogue: PackedStringArray
@export var title: String
## what the list of levels calls it
@export var place: String
@export var view: LevelView
@export var board: String
## none keeps the usual track
@export var music: AudioStream
## the end screen says it when a whole run ends here, empty keeps its usual words
@export var farewell: String
## what killed him stays in the picture until it is black, only then all goes back
@export var hit_stays := false


func scenes() -> PackedStringArray:
	return PackedStringArray([path]) + acts + epilogue
