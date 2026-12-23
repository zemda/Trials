class_name LoomSeamVoice
extends SoundCue
## His flight as it is heard: every stitch ticks, higher with each one of a leap, and what is hard over him knocks.

## px from one tick to the next
@export var stitch := 16.0
## how much higher the next one is
@export var climbs := 0.07

var _count := 0
var _last := INF
var _knocked := false
var _player: Player

@onready var _cloth: LoomCloth = owner


func _ready() -> void:
	_player = GameManager.get_player()


func _physics_process(_delta: float) -> void:
	var at := _player.global_position
	if _player.is_on_ceiling() != _knocked:
		_knocked = not _knocked
		if _knocked:
			note = 0.0
			say_at(at, &"thud", 0.3)
	if not _cloth.sews:
		_count = 0
		_last = INF
		return
	if absf(at.x - _last) < stitch:
		return
	_last = at.x
	_count += 1
	note = 1.0 + climbs * _count
	if _cloth.mirrors:
		say_at(Vector2(2.0 * _cloth.global_position.x - at.x, at.y), &"tied", 0.6)
	else:
		say_at(at, &"tied", 0.6)
