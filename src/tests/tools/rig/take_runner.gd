extends Node
## plays takes one after another, each with a fresh player
## lives on the root because the takes change the current scene

const Director := preload("res://tests/tools/rig/movie_director.gd")
const Takes := preload("res://tests/tools/rig/takes.gd")

var options := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var names := PackedStringArray([options.get("take", "ground")])
	if options.has("takes"):
		names = Takes.movements() if options.takes == "movements" else (options.takes as String).split(",", false)
	# shader time only moves on frames drawn, so only the recorder draws them
	if options.has("record"):
		RenderingServer.render_loop_enabled = false
	for take in names:
		await _play(take)
	get_tree().quit()


func _play(take: String) -> void:
	var director := Director.new()
	director.name = "MovieDirector"
	director.options = options.merged({"take": take}, true)
	get_tree().root.add_child.call_deferred(director)
	await director.finished
	print("TAKE_DONE %s" % take)
	for action in InputMap.get_actions():
		Input.action_release(action)
	director.queue_free()
	GameManager.delete_player()
	await get_tree().process_frame
