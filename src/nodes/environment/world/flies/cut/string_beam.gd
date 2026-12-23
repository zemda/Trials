class_name StringBeam
extends StaticBody2D
## The beam all strings of the house run over. A slam splits it, then they snap one after the other, his own last.

signal split(at: Vector2)
signal snapped(nth: int)
## the last one was his, he falls
signal fell

const TILE := 16.0
const THREAD := Color(0.86, 0.84, 0.78)
## px round its top his feet have to be
const FEET := 10.0
const ABOVE := 520.0
const BELOW := 700.0
## px of its splinters on each side of the break
const TORN := 6.0
## px after 1 s, what lies on it when it gives way
const DROPS := 480.0

## tiles, from its place to the right
@export var width := 40.0
@export var strings := 9
## s from the blow to the first one, and between two
@export var waits := 0.5
@export var every := 0.3
## s from his own one until the halves give way
@export var gives := 0.35
@export var own: OwnString
@export var gloves: Array[EmptyGlove]
## it breaks there wherever he hits it, null: where he hits it
@export var weak_at: Node2D

## px from its left end
var broken_at := 0.0
## s since the blow
var time := 0.0

@onready var _shape: CollisionShape2D = $Shape
@onready var _tone: AudioStreamPlayer2D = $Tone
@onready var _chips: CPUParticles2D = $Chips
@onready var _left: Sprite2D = $Left
@onready var _left_end: Sprite2D = $Left/End
@onready var _right: Sprite2D = $Right
@onready var _right_end: Sprite2D = $Right/End
@onready var _fsm: FSM = $FSM


func _ready() -> void:
	add_to_group(SlamShockwave.RECEIVERS)
	add_to_group(LevelManager.RESETS)
	var box := RectangleShape2D.new()
	box.size = Vector2(width, 1.0) * TILE
	_shape.shape = box
	_shape.position = box.size * 0.5
	_right.position.x = width * TILE
	_fsm.set_host(self)


func _physics_process(delta: float) -> void:
	_fsm.step(delta)


func reset() -> void:
	_fsm.change_state_to_default()


func slammed(feet: Vector2) -> void:
	if _fsm.current_state.state_name != &"HOLDS" or not holds(feet):
		return
	broken_at = to_local(feet).x if weak_at == null else weak_at.position.x
	_chips.position = Vector2(broken_at, 0.0)
	_chips.restart()
	_fsm.change_state_to(_fsm.states["SNAPS"])
	split.emit(feet)


func holds(feet: Vector2) -> bool:
	var here := to_local(feet)
	return absf(here.y) <= FEET and here.x >= 0.0 and here.x <= width * TILE


func carries(does: bool) -> void:
	_shape.set_deferred(&"disabled", not does)


## the nearest to the ends go first
func snaps_at(nth: int) -> float:
	return waits + every * nth


func ends_at() -> float:
	return snaps_at(strings) + gives


## px from its left end, in the order they snap
func place_of(nth: int) -> float:
	var pair := nth / 2 + 1
	var step := width * 0.5 / (strings / 2 + 1.5) * TILE
	return pair * step if nth % 2 == 0 else width * TILE - pair * step


func play_tone(nth: int) -> void:
	_tone.pitch_scale = 1.5 * pow(0.5, float(nth) / strings)
	_tone.play()
	snapped.emit(nth)


func _process(_delta: float) -> void:
	if time > 0.0 and time < ends_at() + 2.0:
		pose()


func pose() -> void:
	queue_redraw()
	var full := width * TILE
	var is_whole := time <= 0.0
	_left_end.visible = not is_whole
	_right.visible = not is_whole
	if is_whole:
		_left.region_rect.size.x = full
		_left.rotation = 0.0
		return
	var falls := maxf(time - ends_at(), 0.0)
	var bends := 0.05 * minf(time * 8.0, 1.0)
	var turned := minf(bends + falls * falls * 5.0, PI * 0.5)
	var left := maxf(broken_at - TORN, 0.0)
	var right := minf(broken_at + TORN, full)
	_left.region_rect.size.x = left
	_left_end.position.x = left
	_left.rotation = turned
	_right.region_rect = Rect2(right, 0.0, full - right, TILE)
	_right.offset.x = right - full
	_right_end.position.x = right - full
	_right.rotation = -turned
	for glove in gloves:
		var at := to_local(glove.global_position).x
		glove.sink(sin(bends) * minf(at, full - at) + DROPS * falls * falls, falls)


func _draw() -> void:
	for nth in strings:
		_draw_string(nth)


# after it snaps its upper end whips up and the lower one falls
func _draw_string(nth: int) -> void:
	var x := place_of(nth)
	var since := time - snaps_at(nth) if time > 0.0 else -1.0
	if since < 0.0:
		var hums := 1.5 * sin(time * 70.0) * smoothstep(-every, 0.0, since) if time > 0.0 else 0.0
		draw_line(Vector2(x + hums, -ABOVE), Vector2(x, -1.0), THREAD, 1.5)
		draw_line(Vector2(x, TILE), Vector2(x - hums, BELOW), Color(THREAD, 0.6), 1.5)
		return
	var up := since * 1100.0
	if up < ABOVE:
		draw_line(Vector2(x, -ABOVE), Vector2(x + 14.0 * sin(since * 40.0), -up), THREAD, 1.5)
	var down := since * since * 700.0
	if down < BELOW:
		draw_line(Vector2(x + 9.0 * sin(since * 25.0), down), Vector2(x, BELOW), Color(THREAD, 0.6), 1.5)
