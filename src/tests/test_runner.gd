extends Node
## Entry scene of the headless test suite. Run it through tools/test.sh.
##
## The session node is parked on the root so it survives the scene changes the
## test cases trigger when they load levels.


func _ready() -> void:
	var session := TestSession.new()
	session.name = "TestSession"
	get_tree().root.add_child.call_deferred(session)
