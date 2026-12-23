class_name HangingCoil
extends Node2D

const TILE := 16.0
const ROPE := preload("res://nodes/environment/world/rope/Rope.tscn")
## how often the pile is drawn, with fewer loops each time
const PILES := 4
const WHIRL := 0.035

## in tiles
@export var length := 26.0
## the pile as it pays out, side by side
@export var piles: Texture2D
@export var link: Texture2D
@export var grip: RopeSettings

## out at the last flag, so death and a save leave it so
@export_storage var kept_out := false

var run_out := 0.0
var rope: Rope

var _halls: TurningHalls
var _paid_out := PackedVector2Array()

@onready var _fsm: FSM = $FSM


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.KEEPS)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	set_physics_process(false)
	_halls = TurningHalls.of(self)
	# the twin in the turned hall only lies there
	if global_transform.determinant() < 0.0:
		return
	rope = ROPE.instantiate() as Rope
	rope.segment_count = roundi(length * TILE / rope.segment_spacing)
	rope.link = link
	rope.settings = grip
	add_child(rope)
	_halls.turned.connect(_on_turned)
	_fsm.host = self


func keep() -> void:
	kept_out = rope != null and _fsm.current_state.state_name == &"OUT"


func reset() -> void:
	if rope == null:
		return
	set_physics_process(false)
	_fsm.change_state($FSM/State_Out as FSMState if kept_out else _fsm.default_state)


func _physics_process(delta: float) -> void:
	_fsm.step(delta)
	queue_redraw()


func offer_rope(offered: bool) -> void:
	rope.visible = offered
	rope.process_mode = PROCESS_MODE_INHERIT if offered else PROCESS_MODE_DISABLED
	if offered:
		rope.add_to_group(Climbable.GROUP)
	else:
		rope.remove_from_group(Climbable.GROUP)


func _on_turned() -> void:
	var down_is_down := not _halls.mirror.over and _halls.mirror.shares_frame(global_position)
	if down_is_down and _fsm.current_state == _fsm.default_state:
		set_physics_process(true)
		_fsm.change_state($FSM/State_Running as FSMState)


func _draw() -> void:
	if rope != null and rope.visible:
		return
	if run_out > 0.0:
		_draw_paid_out()
	var gone := run_out / (length * TILE)
	var cell := Vector2(piles.get_width() / float(PILES), piles.get_height())
	var pile := mini(int(gone * PILES), PILES - 1)
	draw_set_transform(Vector2(0.0, run_out), sin(run_out * WHIRL) * gone)
	draw_texture_rect_region(piles, Rect2(Vector2(-cell.x / 2.0, 0.0), cell), Rect2(Vector2(cell.x * pile, 0.0), cell))


func _draw_paid_out() -> void:
	var count := ceili(run_out / rope.segment_spacing) + 1
	_paid_out.resize(count)
	for index in count:
		var down := minf(index * rope.segment_spacing, run_out)
		_paid_out[index] = to_global(Vector2(sin(down * WHIRL) * 3.0 * run_out / (length * TILE), down))
	RopePainter.paint(self, _paid_out, link)
