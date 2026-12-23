extends FSMState
## its hem is gone, it looks after him

var weaver: TrimmingWeaver:
	get:
		return host as TrimmingWeaver


func update(_delta: float) -> void:
	weaver.face(weaver.player.global_position.x)
