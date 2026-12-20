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
const DEFAULT_CORPSE_LIFE := 0.6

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
	if _player != null and not GameOptions.rig_enabled():
		_switch_off()
		return
	probe = Probe.new(get_world_2d())
	body = Body.new(gait, probe)
	if _player != null:
		process_physics_priority = AFTER_PLAYER
		sense = Sense.new(_player)
		_player.get_node("AnimatedSprite2D").self_modulate.a = 0.0
		_restart()
	else:
		set_physics_process(false)
		body.reset(global_position, body.facing)
	_modes.set_host(self)


func _switch_off() -> void:
	set_physics_process(false)
	view.visible = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESET_PHYSICS_INTERPOLATION and _player != null and is_physics_processing():
		_restart()


func _physics_process(delta: float) -> void:
	sense.read(input, delta)
	step(delta)


func step(delta: float) -> void:
	intent.clear(body.facing, input.aim)
	_modes.tick(delta)
	_throw.apply(intent, input, body)
	_hold_line.apply(intent, input, body)
	body.step(intent, input, delta)
	view.capture(body.pose)
	if view.debug:
		view.marks = _marks()


func reset_pose(at: Vector2, facing_now := 1.0) -> void:
	input.position = at
	input.velocity = Vector2.ZERO
	input.acceleration = Vector2.ZERO
	body.reset(at, facing_now)
	view.restart()


func attach_view_to(group: CanvasGroup) -> void:
	view.own_space = false
	view.top_level = false
	view.z_index = 0
	view.z_as_relative = true
	if view.get_parent() != group:
		view.reparent(group, false)
	view.transform = Transform2D.IDENTITY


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
	if _player == null:
		return
	var limp := LimpBody.new()
	var level := get_tree().current_scene as LevelManager
	limp.start(body.pose, input.death_push, level.respawn_delay if level else DEFAULT_CORPSE_LIFE)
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
