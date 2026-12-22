extends SoundLoop

@onready var _lake: Lake = get_parent()


func _ready() -> void:
	spread = Vector2(_lake.size.x * Lake.TILE * 0.5, 0.0)
	super()


func strength(delta: float) -> float:
	amount = minf(absf(_lake.current) / _lake.flow, 1.0)
	return super(delta)
