extends HandState

const ELBOW_FIRST := 0.75


# the forearm comes up from behind, so it never crosses who stands on the other side
func update(delta: float) -> void:
	var gone := share(delta, hand.rises)
	hand.lift = ease(minf(gone / ELBOW_FIRST, 1.0), 0.45)
	hand.reach = lerpf(-1.0, hand.RAISED, smoothstep(0.1, 1.0, gone))
	hand.turn = -hand.LEAN * smoothstep(0.4, 1.0, gone)


func _transition() -> int:
	return states.LOOMS if clock >= hand.rises else states.NONE
