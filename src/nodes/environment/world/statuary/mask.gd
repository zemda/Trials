class_name Mask
extends Node2D
## A golden face on the wall. What stands in its look stays stone, whoever looks back turns to stone himself.
## The shield shuts its eyes for a while.

signal opened
signal closed
## it will open in a moment
signal stirred
## for whatever sees with its eyes
signal lids_moved(open: bool, glow: float)

const FAINT := 0.22
const SOURCE := &"source"
const IS_LINE := &"is_line"

@export var look: MaskLook
@export var lids: FSM
@export_group("Blinking")
## s they stay open, 0 for good
@export_range(0.0, 20.0, 0.1) var open_for := 0.0
@export_range(0.0, 20.0, 0.1) var shut_for := 2.0
## s before they open that one sees it coming, part of the time they are shut
@export_range(0.0, 2.0, 0.05) var stirs_for := 0.5
## s of its round that are over when he arrives, a round begins as they open
@export_range(0.0, 40.0, 0.1) var begins_at := 0.0
## s the shield shuts them
@export_range(0.1, 10.0, 0.1) var blinded_for := 1.5

## s until the lids do the next thing
var left := 0.0

@onready var _face: Node2D = $Face
@onready var _eyes: Node2D = $Face/Eyes
@onready var _shut: Node2D = $Face/Shut


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	process_physics_priority = -26


func _ready() -> void:
	look.set_instance_shader_parameter(SOURCE, look.to_local(_eyes.global_position))
	look.set_instance_shader_parameter(IS_LINE, (look.light.b + look.edge.b) / 2.0)
	look.turned_back.connect(_on_turned_back)
	lids.host = self
	reset()


func _physics_process(delta: float) -> void:
	left -= delta
	lids.step(delta)


func reset() -> void:
	left = 0.0
	lids.change_state_to_default()
	if open_for > 0.0:
		left -= fposmod(begins_at, open_for + shut_for)
		if left <= 0.0:
			lids.change_state_to(lids.states.SHUT)


## where it looks, 1 right, -1 left
func side() -> int:
	return 1 if look.global_transform.x.x > 0.0 else -1


## its eyes stay shut until he is back at the flag
func go_blind() -> void:
	lids.change_state_to(lids.states.BLIND)


## its eyes are open or about to
func is_awake() -> bool:
	return look.modulate.a > 0.0


func turn_round() -> void:
	look.turn_round()
	_face.scale.x = -_face.scale.x


func show_lids(open: bool, glow: float) -> void:
	look.is_open = open
	look.modulate.a = glow
	_eyes.modulate.a = glow
	_shut.visible = not open
	lids_moved.emit(open, glow)


func _on_turned_back() -> void:
	if lids.current_state == lids.state_list[lids.states.BLIND]:
		return
	lids.change_state_to(lids.states.SHUT)
	left = blinded_for
