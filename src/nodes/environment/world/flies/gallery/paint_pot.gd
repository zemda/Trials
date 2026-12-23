class_name PaintPot
extends StoneLift
## The pot of somebody who paints. It hangs out of his way, he lets it down to whoever comes up his bridges and hauls it up with him.

signal starts
## he has hit it from below, or it came down on him
signal spilt

## px of the hand between two grips on the rope
const GRIP := 40.0
const REACHES := Vector2(0.5, -0.45)
## px beside it from which one still jumps for it
const NEAR := Vector2(48.0, 96.0)

@export var rise := 192.0
## px per s
@export var up_speed := 170.0
@export var down_speed := 170.0
## round its lowest place, who stands in here is waited for
@export var comes_for := Rect2(-40.0, -184.0, 240.0, 304.0)
@export var picture: Node2D
## from its handle up to the wheel
@export var rope: Sprite2D
## what runs on behind the wheel
@export var tail: Array[Sprite2D] = []
@export var arm: Node2D

var _goes_up := true
var _was_touched := false

@onready var _player: Player = GameManager.get_player()
@onready var _bottom := global_position.y
@onready var _length := rope.region_rect.size.y


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	reset()


func reset() -> void:
	_goes_up = true
	_was_touched = false
	super()
	height = rise
	halt()
	_place()
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if _is_wanted_up() != _goes_up:
		_goes_up = not _goes_up
		starts.emit()
	climb(rise if _goes_up else 0.0, up_speed if _goes_up else down_speed, delta, _player)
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


func _is_wanted_up() -> bool:
	if _player.is_dead or holds(_player):
		return true
	if not _player.is_on_floor():
		return _goes_up
	var body := _player.body_rect()
	return not comes_for.has_point(Vector2(body.get_center().x - global_position.x, body.end.y - _bottom))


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
