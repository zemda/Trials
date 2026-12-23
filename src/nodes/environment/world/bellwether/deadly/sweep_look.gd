@tool
@abstract
class_name SweepLook
extends Node2D
## How a Sweep is seen. Its points end where the box ends, swaying takes them a pixel or two off.

# px the wind moves the free end, and a ring that comes through
const LEANS := 1.3
const SHAKEN := 2.6
const SHAKES := 57.0
const CALMS := 3.2

## set by the sweep it belongs to
@export var box := Vector2.ZERO
@export var chain := 0.0

## the row it stands in, none is the play plane
var in_row: InRow

var _clock := 0.0
var _shaken := 0.0


func fit(to: Vector2, hangs_on: float) -> void:
	box = to
	chain = hangs_on
	for child in get_children():
		if child is Drip:
			(child as Drip).wide = box.x
	queue_redraw()


func ring_passes(from: Vector2, was: float, now: float, _what: BellWave.Call) -> bool:
	if not BellWave.passes(from, was, now, Vector2(global_position.x + box.x * 0.5, 0.0)):
		return false
	if can_process():
		_shaken = 1.0
	return true


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fit(box, chain)
	set_process(not Engine.is_editor_hint())
	if Engine.is_editor_hint():
		return
	add_to_group(BellWave.HEARERS)
	var sight := VisibleOnScreenEnabler2D.new()
	sight.rect = _covers()
	add_child(sight)


func _process(delta: float) -> void:
	_clock += delta
	_shaken *= exp(-CALMS * delta)
	_sway()


@abstract func _sway() -> void


func _covers() -> Rect2:
	return Rect2(0.0, -box.y - chain, box.x, box.y + chain).grow(24.0)


func _off(x: float) -> float:
	return Breeze.at(x) * LEANS + _shaken * sin(_clock * SHAKES) * SHAKEN
