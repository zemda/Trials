class_name LitWhileOpen
extends Node2D
## shines as long as a ring stands open, then its wet edges dry

const OPENS := 0.1
const WET := 0.45
const DRIES := 1.6

@export var ring: MuscleRing
## what falls through the ring, it is gone when it shuts
@export var beam: CanvasItem

var _fade: Tween


func _ready() -> void:
	ring.turned.connect(_turn)
	hide()


func _turn(solid: bool) -> void:
	if _fade != null:
		_fade.kill()
	modulate.a = WET if solid else 1.0
	show()
	if solid or beam != null:
		_fade = create_tween().set_parallel()
	if beam != null:
		beam.modulate.a = float(solid)
		_fade.tween_property(beam, ^"modulate:a", float(not solid), OPENS)
	if solid:
		_fade.tween_property(self, ^"modulate:a", 0.0, DRIES)
		_fade.chain().tween_callback(hide)
