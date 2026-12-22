extends Node2D
## the key that takes the last second back, lit while it would do something, only there for who has found it

const DARK := 0.3

var _clock: RoomClock

@onready var _art: Sprite2D = $Art


func _ready() -> void:
	_clock = RoomClock.around(self)
	_clock.moved.connect(_light.unbind(1))
	WorldLaw.of(self).flow_changed.connect(_light.unbind(1))
	GameManager.get_player().abilities.changed.connect(_light)
	_light()


func _light() -> void:
	visible = GameManager.get_player().abilities.has(SecondBack.ACTION)
	_art.modulate.a = 1.0 if _clock.owed() > 0 else DARK
