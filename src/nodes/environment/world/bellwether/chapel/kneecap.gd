class_name Kneecap
extends StaticBody2D

signal struck

const SLAMS := &"slam_receivers"
const EDGE_TIME := 0.22
const BLINK := 0.12
const REACH := 8.0
# px of depth between the picture and his row in which the edge comes
const ARRIVES := 60.0

@export var width := 64.0

var carries := false:
	set(value):
		carries = value
		_shape.set_deferred("disabled", not value)
var is_going := false
var is_broken := false
# she has knelt, it only holds who is still on it
var is_down := false

var _shown := 0.0
var _time := 0.0

@onready var _shape: CollisionShape2D = $Shape
@onready var _edge: ColorRect = $Edge


func _ready() -> void:
	add_to_group(SLAMS)
	carries = false


func slammed(feet: Vector2) -> void:
	var off := (feet - global_position).abs()
	if carries and not is_broken and off.x < width * 0.5 + SlamShockwave.HALF_WIDTH and off.y < REACH:
		struck.emit()


func show_edge(delta: float) -> void:
	_time += delta
	_shown = move_toward(_shown, float(carries and not is_down), delta / EDGE_TIME)
	_edge.visible = _shown > 0.0 and not (is_going and fmod(_time, BLINK * 2.0) < BLINK)
	_edge.scale.x = _shown
	_edge.modulate.a = clampf(1.0 - absf(HouseRows.eye() - HouseRows.row) / ARRIVES, 0.0, 1.0)
