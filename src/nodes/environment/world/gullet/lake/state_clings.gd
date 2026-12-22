extends LakeState

const TIME := 1.0

var _clock := 0.0


func _enter() -> void:
	_clock = 0.0


func update(delta: float) -> void:
	_clock += delta
	lake.hang(0.0)


func _transition() -> int:
	return states.FALLS if _clock >= TIME - 0.001 else states.NONE
