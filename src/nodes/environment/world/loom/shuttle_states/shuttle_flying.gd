extends TrapState

@onready var shuttle: Shuttle = owner


func _enter() -> void:
	shuttle.travelled = 0.0
	var blade := shuttle.get_node("Blade") as Node2D
	blade.position = shuttle.middle(0.0)
	blade.scale.x = -1.0 if (shuttle.reach < 0.0) != shuttle.from_far else 1.0
	blade.reset_physics_interpolation()
	blade.show()
	shuttle.queue_redraw()


func update(delta: float) -> void:
	var from := shuttle.middle(shuttle.travelled)
	shuttle.travelled = minf(shuttle.travelled + shuttle.speed * Shuttle.TILE * delta, absf(shuttle.reach) * Shuttle.TILE)
	var swept := Rect2(from, Vector2.ZERO).expand(shuttle.middle(shuttle.travelled)).grow_individual(shuttle.length() / 2.0, 8.0, shuttle.length() / 2.0, 8.0)
	get_tree().call_group(ThreadLine.GROUP, &"cut", shuttle.get_global_transform() * swept)


func _transition() -> int:
	return states.IDLE if shuttle.travelled >= absf(shuttle.reach) * Shuttle.TILE else states.NONE
