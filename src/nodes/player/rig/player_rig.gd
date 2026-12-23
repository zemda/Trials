class_name PlayerRig
extends Node2D
## Draws the player as a procedural figure over the unchanged physics body. Each tick it reads the body after it moved,
## lets the active mode and the gestures say what they want, steps the springs and limbs and hands the pose to the view.

signal stepped

## off for a death that keeps him standing
var goes_limp := true

## after the player, its states and its hook have all moved it this tick
const AFTER_PLAYER := 100
const DEFAULT_CORPSE_LIFE := 0.6
## further than anything moves in a tick (px)
const TELEPORT := 60.0

@export var spine: SpineSettings
@export var gait: GaitSettings
@export var habits: HabitSettings
@export var arm_swing: ArmSwing
@export var player_sprite: AnimatedSprite2D

var input := MotionInput.new()
var intent := RigIntent.new()
var body: RigBody
var sense: PlayerSense
var probe: TerrainProbe

var _player: Player
var _mode: RigMode

@onready var _modes: FSM = $Modes
@onready var _throw: ThrowGesture = $Gestures/throw
@onready var _hold_line: HoldLineGesture = $Gestures/hold_line
@onready var _ward: WardGesture = $Gestures/ward
@onready var _toss: TossGesture = $Gestures/toss
@onready var view: Node2D = $View


func _ready() -> void:
	_player = get_parent() as Player
	if _player != null and not GameOptions.rig_enabled():
		_switch_off()
		return
	probe = TerrainProbe.new(get_world_2d())
	body = RigBody.new(spine, gait, habits, probe)
	if _player != null:
		process_physics_priority = AFTER_PLAYER
		sense = PlayerSense.new(_player)
		(_player.get_node(^"GrapplingHook") as GrapplingHook).end_line_at(view.line_held_at)
		player_sprite.self_modulate.a = 0.0
		for foot in body.legs.stepper.feet:
			foot.set_down.connect(stepped.emit)
		_restart()
	else:
		set_physics_process(false)
		body.reset(global_position, body.facing)
	_modes.set_host(self)


func _switch_off() -> void:
	set_physics_process(false)
	view.visible = false


func _notification(what: int) -> void:
	if what != NOTIFICATION_RESET_PHYSICS_INTERPOLATION or _player == null or not is_physics_processing():
		return
	var by := _player.global_position - body.root
	if input.dead or by.length() > TELEPORT:
		_restart()
	else:
		view.carry(by)


func _physics_process(delta: float) -> void:
	sense.read(input, delta)
	step(delta)


func step(delta: float) -> void:
	if input.position.distance_to(body.root) > TELEPORT:
		body.reset(input.position, body.facing)
		view.restart()
	var carried := body.carry(input.position)
	intent.clear(body.facing, input.aim)
	_step_mode(delta)
	if input.hook != MotionInput.Hook.NONE or _throw.active:
		_throw.apply(intent, input, body)
		_hold_line.apply(intent, input, body)
	if input.warding:
		_ward.apply(intent, input, body)
	body.step(intent, input, carried, delta)
	_toss.apply(input, body, delta)
	body.pose = view.capture(body.pose)
	if view.debug:
		view.marks = _marks()


func reset_pose(at: Vector2, facing_now := 1.0) -> void:
	input.position = at
	input.velocity = Vector2.ZERO
	input.acceleration = Vector2.ZERO
	body.reset(at, facing_now)
	view.restart()


## while he stands, a speed in px a second
func toss(speed: float) -> void:
	if input.on_floor and not input.dead and body.legs.stepper.standing and not body.pose.holds():
		_toss.start(speed)


func attach_view_to(group: CanvasGroup) -> void:
	view.own_space = false
	view.top_level = false
	view.z_index = 0
	view.grip.z_index = 0
	view.z_as_relative = true
	if view.get_parent() != group:
		view.reparent(group, false)
	view.transform = Transform2D.IDENTITY


func _step_mode(delta: float) -> void:
	var wanted := wanted_mode()
	if _mode == null or _mode.state_name != wanted:
		_modes.change_state_to(_modes.states[wanted])
		_mode = _modes.current_state as RigMode
	intent.turn = 1.0 if absf(input.velocity.x) > RigMode.DRIFT else 0.5
	_mode.pose(intent, input, body, delta)


## The mode the body asks for, first match wins. A new ability adds its line and its mode.
func wanted_mode() -> StringName:
	if input.dead:
		return &"DEAD"
	if input.flying:
		return &"FLY"
	if input.ability != &"" and not input.tight:
		return input.ability
	if input.on_rope or input.tight:
		return &"ROPE"
	if input.hook == MotionInput.Hook.ATTACHED and not input.on_floor:
		return &"RING" if RingMode.is_near(input, _mode is RingMode) else &"HANG"
	if input.on_floor:
		return &"GROUND"
	if input.wall != 0.0:
		return &"WALL"
	return &"AIR"


func spawn_limp_body() -> void:
	if _player == null or not goes_limp:
		return
	var limp := LimpBody.new()
	var level := get_tree().current_scene as LevelManager
	limp.start(view.current_pose(), input.death_push, level.respawn_delay if level else DEFAULT_CORPSE_LIFE)
	get_tree().current_scene.add_child(limp)


func _restart() -> void:
	sense.restart()
	_toss.stop()
	body.reset(_player.global_position, body.facing)
	view.restart()


func _marks() -> Dictionary:
	var steps := PackedVector2Array()
	var contacts := PackedVector2Array()
	for foot in body.legs.stepper.feet:
		if foot.swings:
			steps.append(foot.goal.point)
		elif foot.stands:
			contacts.append(foot.position)
	return {"hands": intent.hands.duplicate(), "steps": steps, "contacts": contacts}
