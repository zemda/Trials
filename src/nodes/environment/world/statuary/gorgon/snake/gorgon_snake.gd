class_name GorgonSnake
extends Node2D
## One of her six snakes, it hangs out of the ceiling and grows from her crown. Blind it feels for him and bites where he
## stands, with the hiss it rises and holds still. Her own look turns it to stone, then its neck is a step.
## Its place is where it leaves the ceiling.

signal bitten

## of its neck, from back to belly
const SKIN := 23.0
const TURNED := &"turned"
const FROM := &"from"
## px of its body that turn to stone in a second
const RUNS := 2600.0
const GROUND := 900.0

## middle of the step its stone neck makes, from its place
@export var step := Vector2(0.0, 480.0)
@export var step_width := 56.0
@export var fsm: FSM
@export_group("Biting")
## s the shadow lies on the floor before it comes down
@export_range(0.1, 2.0, 0.05) var aims_for := 0.6
@export_range(0.05, 0.5, 0.01) var falls_for := 0.12
@export_range(0.1, 2.0, 0.05) var lies_for := 0.5
@export var deadly := Vector2(34.0, 40.0)
@export_group("Feeling")
## of its head over him, from the middle of his feet
@export var hovers := Vector2(0.0, -176.0)
## s for its slow swing to and fro
@export var swings := 2.6
@export var sway := 14.0

@export_storage var is_stone := false

## s left of what it does
var left := 0.0
## s its shadow lies there this time
var aims := 0.0
## where it bites
var prey := Vector2.ZERO
## its head seeks this
var goal := Vector2.ZERO
var looks := Vector2.DOWN
var wants_tension := 0.0
var gapes := 0.0
## s it takes to rise
var rises_in := 0.42
## her crown, everywhere
var crown := Vector2.ZERO

var _player: Player
var _curve: SnakeCurve
var _head := RigSpringVector.new(1.1, 0.8)
var _heading := RigSpringVector.new(1.6, 0.75)
var _joint := RigSpringVector.new(0.8, 0.45)
var _tension := 0.0
var _phase := 0.0
var _turned := 0.0
var _gape := 0.0
var _before := Pose.new()
var _now := Pose.new()
var _shown := Pose.new()
var _ray := PhysicsRayQueryParameters2D.new()

@onready var _line: Line2D = $Line
@onready var _skull: Node2D = $Head
@onready var _jaw: Node2D = $Head/Jaw
@onready var _shape: CollisionShape2D = $Step/Shape
@onready var _edge: Node2D = $Step/Edge
@onready var _mark: BiteMark = $Mark


class Pose:
	var head := Vector2.ZERO
	var heading := Vector2.DOWN
	var joint := Vector2.ZERO
	var crown := Vector2.ZERO
	var tension := 0.0
	var phase := 0.0
	var gape := 0.0

	func take(other: Pose) -> void:
		blend(other, other, 1.0)

	func blend(from: Pose, to: Pose, t: float) -> void:
		head = from.head.lerp(to.head, t)
		heading = from.heading.lerp(to.heading, t)
		joint = from.joint.lerp(to.joint, t)
		crown = from.crown.lerp(to.crown, t)
		tension = lerpf(from.tension, to.tension, t)
		phase = lerpf(from.phase, to.phase, t)
		gape = lerpf(from.gape, to.gape, t)


func _ready() -> void:
	_player = GameManager.get_player()
	_ray.collision_mask = 1
	_curve = new_curve()
	_line.points = _curve.points
	($Step as Node2D).position = step
	(_shape.shape as RectangleShape2D).size.x = step_width
	fsm.host = self


## she calls it, in her tick
func move(delta: float) -> void:
	left -= delta
	fsm.step(delta)
	_before.take(_now)
	_phase += TAU * delta / swings
	_tension = move_toward(_tension, wants_tension, delta / rises_in)
	_gape = move_toward(_gape, gapes, delta / 0.15)
	_head.step(goal, delta)
	_heading.step(looks, delta)
	_joint.step(SnakeCurve.joint_to(_head.value), delta)
	_note()


func _process(delta: float) -> void:
	if is_stone and _turned < SnakeCurve.LENGTH:
		_turned += RUNS * delta
		_paint_stone()
	_shown.blend(_before, _now, Engine.get_physics_interpolation_fraction() if get_tree().physics_interpolation else 1.0)
	_show()
	if is_stone and _turned >= SnakeCurve.LENGTH:
		set_process(false)


func feel() -> void:
	if not is_stone:
		fsm.change_state_to(fsm.states.FEELS)


## a shadow for so many s, then it is there
func bite(at: Vector2, takes: float) -> void:
	prey = _ground_under(at)
	aims = takes
	fsm.change_state_to(fsm.states.AIMS)


func rise() -> void:
	if not is_stone:
		fsm.change_state_to(fsm.states.RISES)


## hangs there instead of rising
func veil(at: Vector2) -> void:
	if not is_stone:
		goal = to_local(at)
		fsm.change_state_to(fsm.states.VEILS)


func turn_to_stone() -> void:
	is_stone = true
	fsm.change_state_to(fsm.states.STONE)


func is_feeling() -> bool:
	return fsm.current_state.state_index == fsm.states.FEELS


## his place seen from its hole
func him() -> Vector2:
	var body := _player.body_rect()
	return to_local(Vector2(body.get_center().x, body.end.y))


func swing() -> float:
	return sin(_phase)


func seek(hz: float, damping: float) -> void:
	_head.frequency = hz
	_head.damping = damping


func put_head(at: Vector2) -> void:
	_head.snap(at)


func head() -> Vector2:
	return _head.value


func tension() -> float:
	return _tension


func new_curve() -> SnakeCurve:
	var curve := SnakeCurve.new()
	curve.hold(step, step_width, SKIN)
	return curve


func stone_head() -> Vector2:
	return SnakeCurve.held_head(step, step_width)


func mark(on: bool) -> void:
	_mark.show_at(to_global(prey), aims if on else 0.0)


func strike() -> void:
	_mark.hit()
	bitten.emit()


func catches_him(from: Vector2, to: Vector2) -> void:
	var box := Rect2(to_global(from), Vector2.ZERO).expand(to_global(to)).grow_individual(deadly.x * 0.5, deadly.y * 0.5, deadly.x * 0.5, 0.0)
	if not _player.is_dead and box.intersects(_player.body_rect()):
		_mark.bang()
		_player.die()


func shake(kick: Vector2) -> void:
	if not is_stone:
		_joint.velocity += kick


func set_solid(on: bool) -> void:
	_shape.disabled = not on
	_edge.visible = on


func stiffen() -> void:
	_tension = 1.0
	wants_tension = 1.0
	_note()
	set_process(true)


func go_back() -> void:
	_mark.show_at(Vector2.ZERO, 0.0)
	_turned = SnakeCurve.LENGTH if is_stone else 0.0
	_phase = position.x * 0.013
	_gape = 0.0
	goal = Vector2(0.0, 380.0)
	looks = Vector2.DOWN
	_head.snap(goal)
	_heading.snap(looks)
	_joint.snap(SnakeCurve.joint_to(goal))
	_tension = 1.0 if is_stone else 0.0
	fsm.change_state_to(fsm.states.STONE if is_stone else fsm.states.FEELS)
	_note()
	_before.take(_now)
	_paint_stone()
	set_process(true)


func _ground_under(at: Vector2) -> Vector2:
	_ray.from = at - Vector2(0.0, 4.0)
	_ray.to = at + Vector2(0.0, GROUND)
	var hit := get_world_2d().direct_space_state.intersect_ray(_ray)
	return to_local(hit.position if not hit.is_empty() else at)


func _note() -> void:
	_now.head = _head.value.lerp(SnakeCurve.held_head(step, step_width), smoothstep(0.0, 1.0, _tension))
	_now.heading = _heading.value.lerp(Vector2(-1.0, -0.4), _tension)
	_now.joint = _joint.value
	_now.crown = to_local(crown)
	_now.tension = smoothstep(0.0, 1.0, _tension)
	_now.phase = _phase
	_now.gape = _gape


func _show() -> void:
	_curve.bend(_shown.crown, _shown.joint, _shown.head, _shown.heading.normalized(), _shown.tension, _shown.phase, sway)
	_line.points = _curve.points
	_skull.position = _shown.head
	_skull.rotation = _shown.heading.angle()
	_skull.scale.y = -1.0 if _shown.heading.x < 0.0 else 1.0
	_jaw.rotation = _shown.gape * 0.7


func _paint_stone() -> void:
	for part: CanvasItem in [_line, _skull, _jaw]:
		part.set_instance_shader_parameter(FROM, to_global(SnakeCurve.held_head(step, step_width)))
		part.set_instance_shader_parameter(TURNED, _turned)
