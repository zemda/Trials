class_name RisingPalm
extends UnseenStone
## A palm that lies in the floor. Unseen it lifts him, seen at its fingers it stands. Empty it comes back.

@export var palm: GiantPalm
## of its fingers, from its place
@export var tips := Rect2(94.0, -4.0, 8.0, 8.0)

var _goes_home := false


func _physics_process(delta: float) -> void:
	super(delta)
	_goes_home = _goes_home and palm.height > 0.0 and not palm.holds(_player)
	if _goes_home and is_lit:
		palm.move(delta, _player)


func seen_at() -> Rect2:
	return Rect2(palm.global_position + tips.position, tips.size)


func stir(delta: float) -> float:
	palm.move(delta, _player)
	return absf(palm.pace)


func stand(_delta: float) -> void:
	palm.halt()


func go_back() -> void:
	_goes_home = true


func reset() -> void:
	_goes_home = false
	palm.reset()
	super()
