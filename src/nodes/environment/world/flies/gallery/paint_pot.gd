class_name PaintPot
extends StoneLift
## The pot of somebody who paints. He lifts it out of his way and lets it down again, whoever stands on it or under it.

signal starts
## he has hit it from below, or it came down on him
signal spilt

## px of the hand between two grips on the rope
const GRIP := 26.0
const REACHES := Vector2(0.5, -0.45)
## px beside it from which one still jumps for it
const NEAR := Vector2(48.0, 96.0)

@export var rise := 192.0
## px per s
@export var up_speed := 100.0
@export var down_speed := 130.0
## s it hangs down there, and up there
@export var hangs := 2.2
@export var stays := 1.8
## s, for somebody who is ready for it
@export var soon := 0.5
@export var picture: Node2D
## from its handle up to the wheel
@export var rope: Sprite2D
## what runs on behind the wheel
@export var tail: Array[Sprite2D] = []
@export var arm: Node2D

var _goes_up := false
var _waits := 0.0
var _was_touched := false

@onready var _player: Player = GameManager.get_player()
@onready var _bottom := global_position.y
@onready var _length := rope.region_rect.size.y


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	reset()


func reset() -> void:
	_goes_up = false
	_waits = hangs
	_was_touched = false
	super()


func _physics_process(delta: float) -> void:
	if _waits > soon and (_is_wanted_low() if _goes_up else _is_wanted_high()):
		_waits = soon
	if _waits > 0.0:
		halt()
		_place()
		_waits -= delta
		if _waits <= 0.0:
			_goes_up = not _goes_up
			starts.emit()
	else:
		var to := rise if _goes_up else 0.0
		climb(to, up_speed if _goes_up else down_speed, delta, _player)
		if height == to:
			_waits = stays if _goes_up else hangs
	var is_touched := _belly().intersects(_player.body_rect())
	if is_touched and not _was_touched:
		spilt.emit()
	_was_touched = is_touched


func is_under(who: Player) -> bool:
	var body := who.body_rect()
	return body.position.y > _bottom + size.y and _beside(body) < NEAR.x


## on the bridge from which one gets on
func is_at_its_side(who: Player) -> bool:
	var body := who.body_rect()
	return body.position.x > global_position.x + size.x - 8.0 and _beside(body) < NEAR.y \
			and body.end.y > _bottom - 8.0 and body.position.y < _bottom + size.y


func _is_wanted_high() -> bool:
	return holds(_player) or _player.is_on_floor() and is_under(_player)


func _is_wanted_low() -> bool:
	return _player.is_on_floor() and is_at_its_side(_player)


func _beside(body: Rect2) -> float:
	return absf(body.get_center().x - global_position.x - size.x * 0.5) - size.x * 0.5


func _belly() -> Rect2:
	return Rect2(global_position + Vector2(8.0, size.y - 4.0), Vector2(size.x - 16.0, 8.0))


func _place() -> void:
	super()
	picture.position.y = height - _shown
	var length := _length - _shown
	rope.region_rect = Rect2(0.0, -length, rope.region_rect.size.x, length)
	for part in tail:
		part.region_rect.position.y = -_shown
	var grip := fposmod(_shown / GRIP, 1.0)
	arm.rotation = lerpf(REACHES.x, REACHES.y, minf(grip / 0.75, (1.0 - grip) / 0.25))
