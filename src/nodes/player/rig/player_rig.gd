class_name PlayerRig
extends Node2D
## Draws the player as a procedural figure over the unchanged physics body. Each tick it reads the body after it moved,
## lets the active mode and the gestures say what they want, steps the springs and limbs and hands the pose to the view.

const MotionInput := preload("res://nodes/player/rig/motion_input.gd")
const Intent := preload("res://core/rig/rig_intent.gd")
const Body := preload("res://nodes/player/rig/rig_body.gd")
const Sense := preload("res://nodes/player/rig/player_sense.gd")
const Probe := preload("res://core/rig/terrain_probe.gd")
const Settings := preload("res://core/rig/gait_settings.gd")
const Throw := preload("res://nodes/player/rig/gestures/throw_gesture.gd")
const HoldLine := preload("res://nodes/player/rig/gestures/hold_line_gesture.gd")
const LimpBody := preload("res://nodes/player/rig/limp_body.gd")

## after the player, its states and its hook have all moved it this tick
const AFTER_PLAYER := 100

@export var gait: Settings

var input := MotionInput.new()
var intent := Intent.new()
var body: Body
var sense: Sense
var probe: Probe

var _player: Player
var _throw := Throw.new()
var _hold_line := HoldLine.new()

@onready var _modes: FSM = $Modes
@onready var view: Node2D = $View


func _ready() -> void:
	_player = get_parent() as Player
	if not GameOptions.rig_enabled():
		_switch_off()
		return
	process_physics_priority = AFTER_PLAYER
	probe = Probe.new(get_world_2d())
	sense = Sense.new(_player)
	body = Body.new(gait, probe)
	_player.get_node("AnimatedSprite2D").self_modulate.a = 0.0
	_restart()
	_modes.set_host(self)


func _switch_off() -> void:
	set_physics_process(false)
	view.visible = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESET_PHYSICS_INTERPOLATION and is_physics_processing():
		_restart()


func _physics_process(delta: float) -> void:
	sense.read(input, delta)
	intent.clear(body.facing, input.aim)
	_modes.tick(delta)
	_throw.apply(intent, input, body)
	_hold_line.apply(intent, input, body)
	body.step(intent, input, delta)
	view.capture(body.pose)
	if view.debug:
		view.marks = _marks()


## The mode the body asks for, first match wins. A new ability adds its line and its mode.
func wanted_mode() -> StringName:
	if input.dead:
		return &"DEAD"
	if input.ability != &"":
		return input.ability
	if input.on_rope:
		return &"ROPE"
	if input.hook == MotionInput.Hook.ATTACHED and not input.on_floor:
		return &"HANG"
	if input.on_floor:
		return &"GROUND"
	if input.wall != 0.0:
		return &"WALL"
	return &"AIR"


func spawn_limp_body() -> void:
	var limp := LimpBody.new()
	limp.start(body.pose, input.death_push)
	get_tree().current_scene.add_child(limp)


func _restart() -> void:
	sense.restart()
	body.reset(_player.global_position, body.facing)
	view.restart()


func _marks() -> Dictionary:
	var steps := PackedVector2Array()
	var contacts := PackedVector2Array()
	for foot in body.legs.stepper.feet:
		if foot.swinging:
			steps.append(foot.target.point)
		elif foot.planted:
			contacts.append(foot.position)
	return {"hands": intent.hands.duplicate(), "steps": steps, "contacts": contacts}
