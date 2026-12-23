extends AudioStreamPlayer2D

@export var deepest := 0.56

@onready var _piece := get_parent() as WreckPiece


func _ready() -> void:
	WorldLaw.of(self).felt.connect(_on_felt)


func _on_felt(flow: int) -> void:
	if flow == 0 and _piece.carries(GameManager.get_player().body_rect()):
		pitch_scale = lerpf(1.0, deepest, float(_piece.clock.ticks) / _piece.last_tick())
		play()
