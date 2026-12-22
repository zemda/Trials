class_name OilLamp
extends HungLamp

const LINK_ROOM := 3.0
const LAMP_ROOM := 9.0

@onready var _arm: Sprite2D = $Arm


func _physics_process(delta: float) -> void:
	super(delta)
	if _now[0].y > global_position.y:
		return
	for i in range(1, _now.size()):
		var lowest := global_position.y - (LAMP_ROOM if i == _now.size() - 1 else LINK_ROOM)
		if _now[i].y > lowest:
			_now[i].y = lowest
			_before[i] = _now[i]
	_lay_out()


func _on_crossed(map: Transform2D) -> void:
	super(map)
	_arm.position.y = -_arm.position.y
	_arm.flip_v = not _arm.flip_v
