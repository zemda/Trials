class_name HandFigure
extends Control
## the picture of the hand: the arm, its crow and all the water that comes off it

const ROOM := 720.0

@onready var _arm: HandBones = $Arm
@onready var _crow: HandCrow = $Crow
@onready var _boil: CPUParticles2D = $Boil
@onready var _splash: CPUParticles2D = $Splash
@onready var _runs: CPUParticles2D = $Runs
@onready var _drips: CPUParticles2D = $Drips
@onready var _dreams: Timer = $Dreams

var _length := HandBones.LONG


# cut off at the water
func fit(length: float, water: float) -> void:
	_length = length
	position = Vector2(-ROOM, -ROOM)
	size = Vector2(ROOM * 2.0, ROOM + water)
	_arm.fit(length, global_position.y + size.y)
	for spray: CPUParticles2D in [_boil, _splash]:
		spray.position.y = ROOM + water
		spray.emission_rect_extents.x = length * 0.5


func wake(side: float) -> void:
	_crow.startle(side)
	_arm.wake()
	for spray: CPUParticles2D in [_boil, _splash]:
		spray.position.x = ROOM + side * _length * 0.5
		spray.reset_physics_interpolation()
	_boil.emitting = true
	_runs.emitting = true


func sleep() -> void:
	_crow.come_back()
	_arm.rest()
	_boil.emitting = false
	_runs.emitting = false


func stir() -> void:
	_crow.flinch()
	_arm.shiver()


func call_out() -> void:
	_crow.call_out()


func cling() -> void:
	_arm.cling()


func splash() -> void:
	_boil.emitting = false
	_splash.restart()
	_arm.slam()


func pose(elbow: Vector2, reach: float, turn: float, side: float, open: float) -> void:
	_arm.pose(elbow, reach, turn, side, open)
	_runs.position = Vector2(ROOM, ROOM) + elbow + Vector2.UP.rotated(turn) * _length * reach * 0.4
	_runs.rotation = turn


func _on_near_screen_entered() -> void:
	_crow.seen(true)
	_drips.emitting = true
	_dreams.start()


func _on_near_screen_exited() -> void:
	_crow.seen(false)
	_drips.emitting = false
	_dreams.stop()


func _on_dreams_timeout() -> void:
	_arm.dream(randi())
