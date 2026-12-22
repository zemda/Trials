class_name JumpLight
extends CanvasModulate
## the storm lights a plane only while he is in the air, on foot it lies in the dark

const RISE := 0.12
const FALL := 0.4

## what is left of the light while he stands
@export var on_foot := Color(0.35, 0.37, 0.38)

var _lit := 0.0
var _heard := 0


func _ready() -> void:
	set_process(false)
	var law := WorldLaw.of(self)
	if law != null:
		color = on_foot
		law.felt.connect(_on_felt)


func _process(delta: float) -> void:
	_lit = move_toward(_lit, float(_heard != 0), delta / (FALL if _heard == 0 else RISE))
	color = on_foot.lerp(Color.WHITE, smoothstep(0.0, 1.0, _lit))
	if _lit == float(_heard != 0):
		set_process(false)


func _on_felt(flow: int) -> void:
	_heard = flow
	set_process(true)
