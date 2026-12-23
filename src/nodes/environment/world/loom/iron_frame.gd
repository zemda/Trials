class_name IronFrame
extends AnimatableBody2D
## an iron frame that the clack moves between two places, one way floor, it takes no knots

const TILE := 16.0
const THICK := 8.0
const ROD := preload("res://assets/sprites/loom/frame_rod.svg")
const ROD_TOP := preload("res://assets/sprites/loom/frame_rod_top.svg")
const STOP := preload("res://assets/sprites/loom/frame_stop.svg")

## tiles to its other place, negative is up
@export var travel := -12.0
## tiles
@export var width := 3
## none: it hangs still, its rails hold it from there
@export var clock: WarpClock
@export_range(1, 16) var every := 1
## which of them
@export_range(0, 15) var on_clack := 0
## seconds on the way
@export var move_time := 1.0

var share := 0.0

var _goal := 0.0
var _home := Vector2.ZERO
var _armed := false

@onready var _pointer: Sprite2D = $Pointer


func _ready() -> void:
	_home = position
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	var size := Vector2(width * TILE, THICK)
	var rect := RectangleShape2D.new()
	rect.size = size
	var shape: CollisionShape2D = $Shape
	shape.shape = rect
	($Iron as NinePatchRect).position = -size / 2.0
	($Iron as NinePatchRect).size = size
	_pointer.visible = clock != null
	$Rail.position = global_position
	$Rail.draw.connect(_draw_rail)
	$Rail.queue_redraw()
	set_physics_process(false)
	if clock == null:
		return
	clock.swapped.connect(_on_clack)
	_arm(1)


func reset() -> void:
	share = 0.0
	_goal = 0.0
	_arm(1)
	position = _home
	reset_physics_interpolation()
	set_physics_process(false)


func _moves_on(clack: int) -> bool:
	return clack % every == on_clack % every


func _on_clack(_group: int) -> void:
	if _moves_on(clock.beats):
		($Cue as SoundCue).say(&"frame")
		_goal = 1.0 - _goal
		set_physics_process(true)
	_arm(clock.beats + 1)


func _physics_process(delta: float) -> void:
	share = move_toward(share, _goal, delta / move_time)
	position = _home + Vector2(0.0, travel * TILE * (1.0 - cos(PI * share)) / 2.0)
	if share == _goal:
		set_physics_process(false)


## the tongue in its middle points the way it goes on the next clack
func _arm(clack: int) -> void:
	_armed = clock != null and _moves_on(clack)
	_pointer.frame = int(_armed)
	_pointer.flip_v = (travel < 0.0) == (_goal == 0.0)


func _draw_rail() -> void:
	var rail: Node2D = $Rail
	var top := minf(travel * TILE, 0.0)
	var bottom := maxf(travel * TILE, 0.0)
	for side: float in [-1.0, 1.0]:
		var x := side * (width * TILE / 2.0 - 4.0) - 1.0
		rail.draw_texture_rect(ROD, Rect2(x, top, 3.0, bottom - top), true)
		rail.draw_texture(STOP, Vector2(x - 3.0, top - (3.0 if clock != null else 0.0)))
		if clock != null:
			rail.draw_texture(STOP, Vector2(x - 3.0, bottom + 3.0))
			rail.draw_texture(ROD_TOP, Vector2(x, top - ROD_TOP.get_height()))
