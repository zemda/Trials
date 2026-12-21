extends Node
## tools/godot.sh --fixed-fps 60 --write-movie <out.avi> res://tests/tools/rig/motion_movie.tscn -- take=ground rig=on
## Options: shots=100-107,150 out=<dir> debug=on grid=world zoom=game|1.2 smooth=off look=x,y stamp=on until=<tick> log=<n>
## full=<scale> saves the whole view at that many times the game's pixels instead of a crop round the player

const Director := preload("res://tests/tools/rig/movie_director.gd")


func _ready() -> void:
	var director := Director.new()
	director.name = "MovieDirector"
	director.options = _parse(OS.get_cmdline_user_args())
	get_tree().root.add_child.call_deferred(director)


func _parse(args: PackedStringArray) -> Dictionary:
	var options := {}
	for arg in args:
		var parts := arg.split("=", true, 1)
		options[parts[0]] = parts[1] if parts.size() > 1 else "on"
	return options
