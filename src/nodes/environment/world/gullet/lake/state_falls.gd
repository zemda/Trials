extends LakeState

const TIME := 0.9

var _clock := 0.0


func _enter() -> void:
	_clock = 0.0


func update(delta: float) -> void:
	_clock = minf(_clock + delta, TIME)
	var share := pow(_clock / TIME, 2.0)
	lake.under = lerpf(-1.0, 1.0, share)
	lake.hang(share)


func _transition() -> int:
	return states.LIES if _clock >= TIME - 0.001 else states.NONE
