class_name HandFigure
extends Control

# of the art, from the elbow to the finger tips
const LONG := 256.0
const TILT := 0.1
const SPREAD := 0.24
const BENT_BACK := 0.22
# of the two joints of a closed finger
const CLAW := Vector2(0.12, 0.45)
const ROOM := 720.0

@onready var _arm: Node2D = $Arm
@onready var _upper: Node2D = $Arm/Upper
@onready var _fore: Node2D = $Arm/Fore
@onready var _fingers: Array[Node] = $Arm/Fore/Fingers.get_children()
@onready var _crow: AnimationPlayer = $Crow/Flies
@onready var _boil: CPUParticles2D = $Boil
@onready var _splash: CPUParticles2D = $Splash

var _length := LONG


# cut off at the water
func fit(length: float, water: float) -> void:
	_length = length
	position = Vector2(-ROOM, -ROOM)
	size = Vector2(ROOM * 2.0, ROOM + water)
	for spray: CPUParticles2D in [_boil, _splash]:
		spray.position.y = ROOM + water
		spray.emission_rect_extents.x = length * 0.5


func wake(side: float) -> void:
	_crow.play(&"flies")
	for spray: CPUParticles2D in [_boil, _splash]:
		spray.position.x = ROOM + side * _length * 0.5
		spray.reset_physics_interpolation()
	_boil.emitting = true


func sleep() -> void:
	_crow.play(&"sits")
	_boil.emitting = false


func splash() -> void:
	_boil.emitting = false
	_splash.restart()


func pose(elbow: Vector2, reach: float, turn: float, side: float, open: float) -> void:
	_arm.position = Vector2(ROOM, ROOM) + elbow
	_upper.rotation = side * TILT * minf(-elbow.y / LONG, 1.0)
	_fore.rotation = turn
	_fore.scale = Vector2(side, reach * _length / LONG)
	for i in _fingers.size():
		var finger := _fingers[i] as Node2D
		finger.rotation = lerpf(CLAW.x, (i - (_fingers.size() - 1) * 0.5) * SPREAD - BENT_BACK, open)
		(finger.get_node(^"Tip") as Node2D).rotation = lerpf(CLAW.y, BENT_BACK, open)
