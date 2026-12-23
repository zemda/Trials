class_name BoneHand
extends Node2D
## A hand as large as a house. Its shadow lies on a place, then it strikes there.

signal loomed(at: Vector2)
signal fell
signal struck(at: Vector2)
## he was under it
signal crushed
signal rose
signal lifted

const HANDS := &"bone_hands"
const TILE := 16.0
## px over that it waits before the blow
const WAITS_OVER := 214.0
## s it is still seen on the one it has struck dead
const STAYS := 0.5
const OPEN: PackedVector3Array = [Vector3(-116.0, 92.0, 34.0), Vector3(-92.0, 206.0, 26.0), Vector3(-26.0, 246.0, 14.0), Vector3(40.0, 240.0, 14.0), Vector3(102.0, 188.0, 26.0)]
const FLAT: PackedVector3Array = [Vector3(-60.0, 152.0, 40.0), Vector3(-44.0, 152.0, 62.0), Vector3(-14.0, 152.0, 74.0), Vector3(17.0, 152.0, 72.0), Vector3(49.0, 152.0, 58.0)]
const FIST: PackedVector3Array = [Vector3(-14.0, 122.0, 66.0), Vector3(-34.0, 128.0, 46.0), Vector3(-10.0, 138.0, 50.0), Vector3(14.0, 137.0, 48.0), Vector3(34.0, 122.0, 42.0)]

## s its shadow lies there before the blow
@export var warning := 0.8
@export var falls_in := 0.14
@export var lies_for := 0.55
## s it lies when it has got hold of somebody
@export var holds_for := 2.5
@export var lifts_in := 1.1
## tiles it strikes at once
@export var palm := 7.0
## of the wrist from the place while it lies there
@export var lies_off := Vector2(0.0, -152.0)
## degrees the arm leans to the side, 0 comes straight from above
@export var arm_leans := 0.0
@export var shake := 9.0
## off where what it holds is drawn before its fingers
@export var closes_over := true
## the chalk that wants him struck, on it he does not die
@export var mark: BodyMark

@onready var figure: BoneHandFigure = $Figure
@onready var shadow: HandShadow = $Shadow
@onready var _dust: CPUParticles2D = $Dust
@onready var _splinters: CPUParticles2D = $Splinters
@onready var _fsm: FSM = $FSM

## the ground it strikes, in its own px
var place := Vector2.ZERO
var has_hold := false:
	set(value):
		has_hold = value
		figure.close_over(value and closes_over)

var _goes_in := 0.0


func _enter_tree() -> void:
	add_to_group(HANDS)


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	figure.arm_angle = deg_to_rad(arm_leans)
	_fsm.set_host(self)


func _physics_process(delta: float) -> void:
	_fsm.step(delta)
	if _goes_in > 0.0:
		_goes_in -= delta
		if _goes_in <= 0.0:
			_fsm.change_state_to_default()


## the ground under the place in the level
func strike(at: Vector2) -> void:
	place = to_local(at)
	_fsm.change_state_to(_fsm.states["LOOMS"])


func is_resting() -> bool:
	return _fsm.current_state.state_name == &"RESTS"


## it has somebody and keeps him down for a while
func hold() -> void:
	has_hold = true


## the middle of its fist in the level
func grip() -> Vector2:
	return to_global(figure.wrist + Vector2(0.0, 118.0))


func is_lifting() -> bool:
	return _fsm.current_state.state_name == &"LIFTS"


func is_lying() -> bool:
	return _fsm.current_state.state_name == &"LIES"


func reset() -> void:
	if _goes_in <= 0.0:
		_fsm.change_state_to_default()


## of the wrist when it lies on the place
func lands_at() -> Vector2:
	return place + lies_off


## whoever is under it, all the way up the arm
func crush() -> void:
	var player := GameManager.get_player()
	if player == null or player.is_dead:
		return
	var body := player.body_rect()
	var here := to_global(place)
	var low := minf(to_global(Vector2(0.0, figure.lowest())).y, here.y)
	if body.position.y < low and body.end.y <= here.y + 2.0 and absf(body.get_center().x - here.x) < palm * TILE * 0.5 + body.size.x * 0.5:
		if mark != null and mark.holds(player):
			mark.strike()
			return
		_goes_in = STAYS
		crushed.emit()
		player.die()


func hit() -> void:
	for dirt: CPUParticles2D in [_dust, _splinters]:
		dirt.position = place
		dirt.reset_physics_interpolation()
		dirt.restart()
	var player := GameManager.get_player()
	if player != null:
		player.camera.shake(shake, 0.4)
	struck.emit(to_global(place))
