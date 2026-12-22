class_name WindSound
extends SoundLoop

const STRONG := 2.0

@onready var _zone: WindZone = get_parent()


func _ready() -> void:
	spread = Vector2(_zone.size) * WindZone.TILE * 0.5
	super()


func strength(delta: float) -> float:
	amount = minf(absf(_zone.signed_envelope(Engine.get_physics_frames())) * _zone.strength / STRONG, 1.0)
	return super(delta)
