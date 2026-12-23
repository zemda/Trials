class_name LoomYarn
extends ThreadLine


func tie(a: Vector2, b: Vector2, plucked := true) -> void:
	super(a, b, plucked)
	collision_layer = 0
	ladder.take_down()


func carries(_player: Player) -> bool:
	return false


func slammed(_feet: Vector2) -> void:
	pass
