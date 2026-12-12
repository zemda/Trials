extends Node
## Entry scene of the headless test suite; run it through tools/test.sh.


func _ready() -> void:
	var session := TestSession.new()
	session.name = "TestSession"
	get_tree().root.add_child.call_deferred(session)
