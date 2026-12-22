class_name StringBeam
extends StaticBody2D
## The beam all strings of the house run over. A slam splits it, then they snap one after the other, his own last.

signal split(at: Vector2)
signal snapped(nth: int)
## the last one was his, he falls
signal fell

const TILE := 16.0
const WOOD := Color(0.3, 0.26, 0.22)
const EDGE := Color(0.72, 0.66, 0.56)
const THREAD := Color(0.86, 0.84, 0.78)
## px round its top his feet have to be
const FEET := 10.0
const ABOVE := 520.0
const BELOW := 700.0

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

## px from its left end
var broken_at := 0.0
## s since the blow
var time := 0.0

@onready var _shape: CollisionShape2D = $Shape
@onready var _tone: AudioStreamPlayer2D = $Tone
@onready var _chips: CPUParticles2D = $Chips
@onready var _fsm: FSM = $FSM


func _ready() -> void:
	add_to_group(&"slam_receivers")
	add_to_group(LevelManager.RESETS)
	var box := RectangleShape2D.new()
	box.size = Vector2(width, 1.0) * TILE
	_shape.shape = box
	_shape.position = box.size * 0.5
	_fsm.set_host(self)


func _physics_process(delta: float) -> void:
	_fsm.step(delta)


func reset() -> void:
	_fsm.change_state_to_default()


func slammed(feet: Vector2) -> void:
	var here := to_local(feet)
	if _fsm.current_state.state_name != &"HOLDS" or absf(here.y) > FEET or here.x < 0.0 or here.x > width * TILE:
		return
	broken_at = here.x
	_chips.position = Vector2(here.x, 0.0)
	_chips.restart()
	_fsm.change_state_to(_fsm.states["SNAPS"])
	split.emit(feet)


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
		queue_redraw()


func _draw() -> void:
	for nth in strings:
		_draw_string(nth)
	var full := width * TILE
	if time <= 0.0:
		_draw_half(Rect2(0.0, 0.0, full, TILE), 0.0, 0.0)
		return
	var bends := 0.05 * minf(time * 8.0, 1.0)
	var falls := maxf(time - ends_at(), 0.0)
	var turned := minf(bends + falls * falls * 5.0, PI * 0.5)
	_draw_half(Rect2(0.0, 0.0, broken_at, TILE), 0.0, turned)
	_draw_half(Rect2(broken_at - full, 0.0, full - broken_at, TILE), full, -turned)


func _draw_half(box: Rect2, hinge: float, turned: float) -> void:
	draw_set_transform(Vector2(hinge, 0.0), turned)
	draw_rect(box, WOOD)
	draw_rect(box, EDGE, false, 1.5)
	for i in floori(box.size.x / TILE / 4.0):
		draw_line(box.position + Vector2(64.0 * i + 20.0, 4.0), box.position + Vector2(64.0 * i + 58.0, 11.0), Color(EDGE, 0.25), 1.0)
	draw_set_transform(Vector2.ZERO)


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
