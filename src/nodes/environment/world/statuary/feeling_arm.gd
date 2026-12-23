class_name FeelingArm
extends Node2D
## one arm of stone that comes for him while he looks away, it only feels and never takes

## s until it is there
const COMES := 0.45

## where it waits, from where it feels
@export var away := Vector2(-78, 0)
@export var tucked := 0.0
## rad and px it feels about with
@export var sway := 0.0
@export var gropes := 0.0
## it feels through the doorway of this leaf until the leaf throws it out
@export var door: PushDoor
## s he has been in there
@export var patience := 0.5
@export var stones: Array[Sprite2D] = []

## 0 away, 1 there
var out := 0.0
var wanted := false

var _waited := 0.0
var _clock := 0.0
var _look := 0.0

@onready var _gaze := PlayerGaze.of(self)
@onready var _there := position
@onready var _sound := SoundCue.under(self, 900.0)


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	reset()


func _physics_process(delta: float) -> void:
	if door != null:
		_watch(delta)
	var seen := _gaze.sees(global_position)
	_look = move_toward(_look, float(seen), delta * 10.0)
	if seen or out == float(wanted) and out == 0.0:
		return
	if out == 0.0:
		_sound.say(&"scrape")
	out = move_toward(out, float(wanted), delta / COMES)
	_clock += delta
	_pose()


func _process(_delta: float) -> void:
	if not visible:
		return
	for stone in stones:
		stone.set_instance_shader_parameter(GiantHand.LOOK, _look)
		stone.set_instance_shader_parameter(GiantHand.EYES, _gaze.eyes())


func reset() -> void:
	out = 0.0
	wanted = false
	_waited = 0.0
	_pose()


func _watch(delta: float) -> void:
	var inside := _gaze.eyes().x > door.global_position.x + door.size.x * 0.5
	_waited = _waited + delta if inside else 0.0
	var shut := door.left_px() / door.size.x
	wanted = _waited > patience and shut == 0.0
	if shut > 0.0 and out > 0.0:
		out = minf(out, 1.0 - shut * 2.0)
		_pose()


func _pose() -> void:
	out = maxf(out, 0.0)
	visible = out > 0.0
	var part := smoothstep(0.0, 1.0, out)
	position = _there + away * (1.0 - part) + Vector2(sin(_clock * 2.3), 0.6 * sin(_clock * 3.7)) * gropes * part
	rotation = tucked * (1.0 - part) + sway * sin(_clock * 1.7) * part
