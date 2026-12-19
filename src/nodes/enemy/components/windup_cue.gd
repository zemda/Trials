class_name WindupCue
extends Node2D

const COLOR: Color = Color(1.0, 0.6, 0.2)
const TINT: Color = Color(1.0, 0.35, 0.12)
const SWELL: float = 0.25
const SPARKS: int = 6
const START_RADIUS: float = 14.0
const REACH: float = 7.0

var progress: float = 0.0:
	set(value):
		progress = value
		queue_redraw()

var _sprite: Node2D
var _sprite_scale := Vector2.ONE


func _init() -> void:
	z_index = 2
	visible = false


# only the sprite is tinted and swollen, the collision must not change
func begin(sprite: Node2D) -> void:
	_sprite = sprite
	_sprite_scale = sprite.scale
	visible = true


func show_progress(value: float, toward: Vector2) -> void:
	progress = value
	position = toward * REACH
	var pulse := 0.5 + 0.5 * sin(value * TAU * 3.0)
	_sprite.modulate = Color.WHITE.lerp(TINT, clampf(value * 1.5, 0.0, 1.0) * (0.7 + 0.3 * pulse))
	_sprite.scale = _sprite_scale * (1.0 + SWELL * value)


func end() -> void:
	visible = false
	_sprite.modulate = Color.WHITE
	_sprite.scale = _sprite_scale


func _draw() -> void:
	var core := 1.5 + 3.5 * progress
	draw_circle(Vector2.ZERO, core + 2.0, Color(COLOR, 0.35))
	draw_circle(Vector2.ZERO, core, Color(1.0, 0.95, 0.7))
	for i in SPARKS:
		var angle := TAU * i / SPARKS + progress * 2.0
		var radius := lerpf(START_RADIUS, 2.0, progress)
		draw_circle(Vector2.from_angle(angle) * radius, 1.2, Color(COLOR, 0.4 + 0.6 * progress))
