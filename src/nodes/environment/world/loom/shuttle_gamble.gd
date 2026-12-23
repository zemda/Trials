class_name ShuttleGamble
extends Gamble
## an empty shuttle that lies open beside the way: the next clack shoots it, two lamps show where to

## px from it to each lamp
const ASIDE := 30.0

@export var clock: WarpClock
## seconds it gives him at least, else it waits for the clack after
@export var shortest := 0.7

@onready var _back_lamp: Sprite2D = $BackLamp
@onready var _ahead_lamp: Sprite2D = $AheadLamp


func _ready() -> void:
	super()
	var forward := signf(ahead.x)
	var ground := mouth.y * TILE / 4.0
	($Hull as Sprite2D).position.y = ground
	_back_lamp.position = Vector2(-forward * ASIDE, ground)
	_ahead_lamp.position = Vector2(forward * ASIDE, ground)
	for lamp: Sprite2D in [_back_lamp, _ahead_lamp]:
		lamp.flip_h = forward < 0.0
		(lamp.get_child(0) as Sprite2D).flip_h = lamp.flip_h


func _play() -> void:
	var left := clock.seconds_to_clack()
	while left < shortest:
		left += clock.beat
	fuse = left
	_is_lucky = randf() < chance
	super()


func _point(lean: float) -> void:
	_glow(_back_lamp, -lean)
	_glow(_ahead_lamp, lean)


func _glow(lamp: Sprite2D, share: float) -> void:
	(lamp.get_child(0) as Sprite2D).self_modulate.a = clampf(share * 4.0, 0.0, 1.0)
