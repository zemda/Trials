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
## where the web build keeps what only this level needs, empty for what is there from the start
@export var pack: String
## none keeps the usual track
@export_file_path("*.ogg", "*.tres") var music: String
## what killed him stays in the picture until it is black, only then all goes back
@export var hit_stays := false
## the view begins on him, else it glides there from outside the map
@export var view_begins_on_him := false
## whole seconds of the recorded guide, written by the guide recorder and never by hand
@export var clean_run := 0
## hash of the way through it, written by the guide recorder and never by hand
@export var course := ""
## an older course -> seconds a time run on it is raised by, "" is what was saved without one
@export var older_courses: Dictionary[String, float] = {}


func timed_scenes() -> PackedStringArray:
	return PackedStringArray([path]) + acts


func scenes() -> PackedStringArray:
	return timed_scenes() + epilogue


func fits_ghost(ran_on: String) -> bool:
	return ran_on == course or (ran_on == "" and not older_courses.has(""))
