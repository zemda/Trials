extends FSMState

var weaver: TrimmingWeaver:
	get:
		return host as TrimmingWeaver


func update(_delta: float) -> void:
	weaver.face(weaver.player.global_position.x)
