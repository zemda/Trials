class_name GableBell
extends Bell

const DULL := 1.4
const LAYER := 16

@export var house: WalkingHouse


func _enter_tree() -> void:
	RenderingServer.frame_pre_draw.connect(_show)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_show)


func _physics_process(delta: float) -> void:
	super(delta)
	collision_layer = LAYER if house.is_here() else 0


func hit_by_hook() -> void:
	if WalkingHouse.mount() == house and house.cross():
		_push(PUSH)
		_wave.ring(0.0, false)
	else:
		_push(DULL)


func _show() -> void:
	visible = house.is_seen()
	if visible:
		HouseRows.show_at(self, house.on_picture(position))
