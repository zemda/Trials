class_name WindupCue
extends Node2D
## The glow that gathers at an enemy's muzzle while it winds up a shot: sparks
## drawn in from the sides toward a growing dot. Visual only.

const COLOR: Color = Color(1.0, 0.6, 0.2)
const SPARKS: int = 6
const START_RADIUS: float = 14.0

## 0 when the wind-up begins, 1 when the shot leaves.
var progress: float = 0.0:
	set(value):
		progress = value
		queue_redraw()


func _init() -> void:
	z_index = 2
	visible = false


func _draw() -> void:
	var core := 1.5 + 3.5 * progress
	draw_circle(Vector2.ZERO, core + 2.0, Color(COLOR, 0.35))
	draw_circle(Vector2.ZERO, core, Color(1.0, 0.95, 0.7))
	for i in SPARKS:
		var angle := TAU * i / SPARKS + progress * 2.0
		var radius := lerpf(START_RADIUS, 2.0, progress)
		draw_circle(Vector2.from_angle(angle) * radius, 1.2, Color(COLOR, 0.4 + 0.6 * progress))
