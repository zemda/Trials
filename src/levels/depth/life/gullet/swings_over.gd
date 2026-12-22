class_name SwingsOver
extends HangsDown
## Held along its upper edge, a net that falls over to the other side.

const EDGE_ON := 0.02


func _hang(angle: float) -> void:
	var across := cos(angle)
	scale.y = across if absf(across) > EDGE_ON else EDGE_ON
