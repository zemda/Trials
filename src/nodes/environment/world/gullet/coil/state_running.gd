extends CoilState

const GRAVITY := 980.0

var _clock := 0.0


func _enter() -> void:
	_clock = 0.0
	coil.offer_rope(false)


func update(delta: float) -> void:
	_clock += delta
	coil.run_out = minf(GRAVITY * _clock * _clock / 2.0, coil.length * HangingCoil.TILE)


func _transition() -> int:
	return states.OUT if coil.run_out >= coil.length * HangingCoil.TILE else states.NONE
