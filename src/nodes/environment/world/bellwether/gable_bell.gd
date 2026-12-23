class_name GableBell
extends Bell

## nobody has room to cross
signal muffled

const DULL := 1.4
const LAYER := 16
# s the hook is on its way, half of it, so what he aims at is what he hits
const TRAILS := 0.11

@export var house: WalkingHouse

@onready var _mouth: CollisionShape2D = $CollisionShape2D


func _enter_tree() -> void:
	RenderingServer.frame_pre_draw.connect(_show)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_show)


func _physics_process(delta: float) -> void:
	super(delta)
	collision_layer = LAYER if house.is_here() else 0
	_mouth.position.x = -house.velocity.x * TRAILS


func hit_by_hook() -> void:
	if WalkingHouse.mount() == house and house.cross():
		_push(PUSH)
		_wave.ring(0.0, false)
		rang.emit()
	else:
		_push(DULL)
		muffled.emit()


func _show() -> void:
	visible = house.is_seen()
	if visible:
		HouseRows.show_at(self, house.on_picture(position))
