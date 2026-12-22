class_name Quiller
extends Enemy

## it is freed in the same tick
signal died

const MUZZLE := Vector2(0.0, -14.0)
## how far ahead of the muzzle the tip of a bolt lies on the bow (px)
const TIP := 12.0

@export var bolt_scene: PackedScene
@export_range(0.1, 2.0) var aim_time: float = 0.6
## the last stretch of the aim in which the line is shown and the direction no longer follows the player
@export_range(0.05, 1.0) var lock_time: float = 0.2
@export_range(60.0, 1000.0) var bolt_speed: float = 340.0
@export_range(0.2, 5.0) var reload_time: float = 1.6
@export_range(32.0, 600.0) var sight_range: float = 260.0
## a shot a ward turns back is lost on it
@export var shielded: bool = false

var aim_direction := Vector2.RIGHT
## 1 or -1
var facing := 1.0
## so many shots its board has stopped
var stopped := 0

@onready var aim_line: QuillerAimLine = $AimLine


func _ready() -> void:
	super._ready()
	stay_in_place = true


func state_name() -> StringName:
	return fsm.current_state.state_name if fsm.current_state != null else &""


func is_aiming() -> bool:
	return state_name() == &"AIM"


func is_locked() -> bool:
	return is_aiming() and (fsm.current_state as QuillerAim).is_locked()


func shot_down() -> void:
	if shielded:
		stopped += 1
	elif not is_queued_for_deletion():
		died.emit()
		queue_free()


func muzzle() -> Vector2:
	return global_position + MUZZLE


func sees_target() -> bool:
	var player := get_player()
	return player != null and vision.sees_player and global_position.distance_to(player.global_position) <= sight_range


func face(point: Vector2) -> void:
	facing = -1.0 if point.x < global_position.x else 1.0


func ticks_of(seconds: float) -> int:
	return maxi(1, roundi(seconds * Engine.physics_ticks_per_second))


func fire_bolt() -> void:
	var bolt: Projectile = bolt_scene.instantiate()
	get_tree().current_scene.add_child(bolt)
	bolt.global_position = muzzle()
	bolt.reset_physics_interpolation()
	bolt.launch_straight(aim_direction, bolt_speed, muzzle())
