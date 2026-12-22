extends Node
## tools/godot.sh --fixed-fps 60 --write-movie <out.avi> res://tests/tools/rig/motion_movie.tscn -- take=ground rig=on
## Options: shots=100-107,150 out=<dir> debug=on grid=world zoom=game|1.2 smooth=off look=x,y stamp=on until=<tick> log=<n>
## full=<scale> saves the whole view at that many times the game's pixels instead of a crop round the player
## takes=a,b|movements plays several takes in one run, record=<dir> saves every tick of each as <dir>/<take>/frames
## trace=on prints each change of player state and rig mode, list=on prints the movement takes and quits

const Runner := preload("res://tests/tools/rig/take_runner.gd")
const Takes := preload("res://tests/tools/rig/takes.gd")


func _ready() -> void:
	var options := _parse(OS.get_cmdline_user_args())
	if options.has("list"):
		for take in Takes.movements():
			print("TAKE %s %d" % [take, Takes.find(take).ticks])
		get_tree().quit()
		return
	var runner := Runner.new()
	runner.name = "TakeRunner"
	runner.options = options
	get_tree().root.add_child.call_deferred(runner)


func _parse(args: PackedStringArray) -> Dictionary:
	var options := {}
	for arg in args:
		var parts := arg.split("=", true, 1)
		options[parts[0]] = parts[1] if parts.size() > 1 else "on"
	return options
