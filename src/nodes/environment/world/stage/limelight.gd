class_name Limelight
extends Node2D
## The pale light from the gallery that shows where to look. It wanders after its aim and goes out behind the curtain.

## from where on the gallery it comes, seen from the place it lights
@export var gallery := Vector2(210.0, -460.0)
@export var radius := 58.0
## how fast it goes after its aim (1/s)
@export var follows := 5.0
@export var beam := Color(0.75, 0.84, 0.86, 0.10)

var aim := Vector2.ZERO
var is_lit := true

var _glow := 0.0


## there at once
func jump_to(place: Vector2) -> void:
	aim = place
	global_position = place


func _process(delta: float) -> void:
	_glow = move_toward(_glow, float(is_lit), delta * 4.0)
	global_position = global_position.lerp(aim, 1.0 - exp(-follows * delta))
	modulate.a = _glow
	visible = _glow > 0.0


func _draw() -> void:
	var side := gallery.orthogonal().normalized()
	var faint := Color(beam, beam.a * 0.3)
	var none := Color(beam, 0.0)
	for edge: Vector2 in [side, -side]:
		draw_polygon(PackedVector2Array([gallery, gallery + edge * 14.0, edge * radius, Vector2.ZERO]), PackedColorArray([beam, none, none, faint]))
