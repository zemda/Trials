extends SoundLoop
## as wide as the front it stands in

@onready var _wave: Wave = get_parent()


func _ready() -> void:
	spread = Vector2(0.0, _wave.size.y * Wave.TILE * 0.5).rotated(_wave.travel.angle()).abs()
	super()
